"""Publish the authorized Lite patch as a NEW prerelease, never latest/stable.

Uses existing GitHub credentials without logging or storing secrets. Does not push
Git refs, change source files, overwrite releases or update an existing tag.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import urllib.error
import urllib.parse
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
REPO = 'strteamservidores/modpack'
API = 'https://api.github.com/repos/' + REPO

def sha(path):
    with path.open('rb') as handle:
        return hashlib.file_digest(handle, 'sha256').hexdigest()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--publish', action='store_true')
    args = parser.parse_args()
    version = json.loads((ROOT / 'experimental/exploration-lite/manifest.json').read_text(encoding='utf-8'))['version']
    tag = 'v' + version
    branch = subprocess.check_output(['git', 'branch', '--show-current'], cwd=ROOT, text=True).strip()
    assert branch == 'feature/adventureplus-2.3.0-expansion', branch
    commit = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip()
    release_dir = ROOT / 'dist/exploration-lite-release' / version
    package = release_dir / 'AdventurePlus.zip'
    checksum = package.with_suffix('.zip.sha256')
    digest = sha(package)
    assert checksum.read_text().split()[0] == digest
    with zipfile.ZipFile(package) as archive:
        manifest = json.loads(archive.read('manifest.json'))
        assert manifest['prerelease'] is True and 'v' + manifest['version'] == tag
        assert [n for n in archive.namelist() if n.endswith('.jar')] == [manifest['fix']['filename']]
        assert hashlib.sha256(archive.read(manifest['fix']['filename'])).hexdigest() == manifest['fix']['sha256']
    env = dict(os.environ, GIT_TERMINAL_PROMPT='0', GCM_INTERACTIVE='never')
    result = subprocess.run(['git', 'credential', 'fill'], input='protocol=https\nhost=github.com\n\n',
                            capture_output=True, text=True, env=env, cwd=ROOT)
    credential = dict(line.split('=', 1) for line in result.stdout.splitlines() if '=' in line)
    token = os.environ.get('GH_TOKEN') or os.environ.get('GITHUB_TOKEN') or credential.get('password')
    if not token:
        raise RuntimeError('No existing GitHub credential available; no publication attempted.')

    def request(url, method='GET', body=None, raw=None, content_type='application/json'):
        headers = {'User-Agent': 'AdventurePlus-Lite-Release', 'Accept': 'application/vnd.github+json',
                   'Authorization': 'Bearer ' + token, 'X-GitHub-Api-Version': '2022-11-28'}
        data = raw
        if body is not None:
            data = json.dumps(body).encode()
        if data is not None:
            headers['Content-Type'] = content_type
        req = urllib.request.Request(url, headers=headers, data=data, method=method)
        with urllib.request.urlopen(req, timeout=45) as response:
            return json.load(response)

    try:
        request(API + '/releases/tags/' + tag)
    except urllib.error.HTTPError as error:
        if error.code != 404:
            raise
    else:
        raise RuntimeError('Tag/release already exists; refusing reuse or overwrite.')
    try:
        request(API + '/git/ref/tags/' + tag)
    except urllib.error.HTTPError as error:
        if error.code != 404:
            raise
    else:
        raise RuntimeError('Git tag already exists; refusing reuse.')
    remote_branch = request(API + '/git/ref/heads/' + urllib.parse.quote(branch, safe='/'))
    assert remote_branch['object']['sha'] == commit, 'Push the feature branch before publishing.'
    main_before = request(API + '/git/ref/heads/main')['object']['sha']
    stable_before = request(API + '/releases/latest')['tag_name']
    print(json.dumps({'tag': tag, 'commit': commit, 'sha256': digest, 'bytes': package.stat().st_size,
                      'prerelease': True, 'latestBefore': stable_before, 'thirdPartyJarsBundled': False}))
    if not args.publish:
        print('DRY RUN: no release or tag created.')
        return
    notes = (ROOT / 'experimental/exploration-lite/RELEASE-NOTES.md').read_text(encoding='utf-8')
    release = request(API + '/releases', 'POST', {
        'tag_name': tag, 'target_commitish': commit, 'name': 'Adventure+ ' + version + ' — Exploração Lite',
        'body': notes, 'draft': True, 'prerelease': True, 'make_latest': 'false'})
    upload = release['upload_url'].split('{', 1)[0]
    assets = []
    for path, mime in [(package, 'application/zip'), (checksum, 'text/plain')]:
        asset = request(upload + '?name=' + urllib.parse.quote(path.name), 'POST', raw=path.read_bytes(), content_type=mime)
        assert asset['size'] == path.stat().st_size and asset['state'] == 'uploaded'
        if asset.get('digest'):
            assert asset['digest'] == 'sha256:' + sha(path), 'Remote digest mismatch; draft not published.'
        assets.append({'name': asset['name'], 'size': asset['size'], 'digest': asset.get('digest')})
    published = request(API + '/releases/' + str(release['id']), 'PATCH',
                        {'draft': False, 'prerelease': True, 'make_latest': 'false'})
    assert published['prerelease'] is True and published['draft'] is False
    assert request(API + '/git/ref/heads/main')['object']['sha'] == main_before
    assert request(API + '/releases/latest')['tag_name'] == stable_before
    with urllib.request.urlopen(published['assets_url'], timeout=30) as response:
        public_assets = json.load(response)
    url = next(a['browser_download_url'] for a in public_assets if a['name'] == 'AdventurePlus.zip')
    with urllib.request.urlopen(url, timeout=45) as response:
        actual = hashlib.sha256(response.read()).hexdigest()
    assert actual == digest, 'Published download hash differs.'
    receipt = {'url': published['html_url'], 'tag': tag, 'commit': commit, 'sha256': digest,
               'assets': assets, 'publicDownloadVerified': True, 'latestUnchanged': stable_before,
               'mainUnchanged': main_before}
    (release_dir / 'publication-receipt.json').write_text(json.dumps(receipt, indent=2), encoding='utf-8')
    print(json.dumps(receipt, indent=2))

if __name__ == '__main__':
    main()
