"""Collect public official API evidence; does not install/download mods.

CF_API_KEY is optional and never written to evidence. Missing access is recorded.
Run after audit_expansion.py. Python standard library only.
"""
import concurrent.futures
import datetime
import json
import os
from pathlib import Path
import urllib.parse
import urllib.request
import urllib.error

OUT = Path('audit/2.3.0/evidence')
MR = 'https://api.modrinth.com/v2/'


def fetch(url, cf=False):
    headers = {'User-Agent': 'AdventurePlus-Audit/2.3.0 (strteamservidores/modpack)'}
    if cf and os.environ.get('CF_API_KEY'):
        headers['x-api-key'] = os.environ['CF_API_KEY']
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=35) as response:
            return {'url': url, 'status': response.status, 'data': json.load(response)}
    except (OSError, ValueError) as exc:
        return {'url': url, 'error': str(exc)}


def candidate(query):
    search = fetch(MR + 'search?' + urllib.parse.urlencode({'query': query, 'limit': 5}))
    hits = search.get('data', {}).get('hits', [])
    results = []
    # Retain ambiguity instead of silently selecting a similarly named project.
    for hit in hits[:3]:
        pid = hit['project_id']
        project = fetch(MR + 'project/' + pid)
        versions = fetch(MR + 'project/' + pid + '/version?' + urllib.parse.urlencode({
            'game_versions': '["1.20.1"]', 'loaders': '["forge"]'}))
        stable = [v for v in versions.get('data', []) if v.get('version_type') == 'release']
        stable.sort(key=lambda v:v['date_published'], reverse=True)
        results.append({'hit': hit, 'project': project, 'forge1201': versions,
                        'candidate': stable[0] if stable else None})
    return {'query': query, 'search': search, 'projects': results}


def locked(mod):
    inv = json.loads((OUT / 'inventory.json').read_text(encoding='utf-8'))
    matches = [r for r in inv['records'] if r['depth'] == 0 and r['path'] == mod['filename']]
    local = matches[0] if len(matches) == 1 else None
    result = {'lock': mod, 'local': ({'path': local['path'], 'hashes': local['hashes'], 'mods': local['mods']} if local else None)}
    if local:
        result['modrinthHashLookup'] = fetch(MR + 'version_file/' + local['hashes']['sha512'] + '?algorithm=sha512')
    if mod.get('modrinthVersion'):
        result['modrinthPinned'] = fetch(MR + 'version/' + mod['modrinthVersion'])
    elif mod['slug'] in ('world-host', 'create-repair'):
        result['modrinthPinned'] = fetch(MR + 'version/' + mod['url'].rsplit('/', 1)[-1])
    if mod.get('projectID'):
        result['curseforgeProject'] = fetch(f'https://api.curseforge.com/v1/mods/{mod["projectID"]}', True)
        result['curseforgeFile'] = fetch(f'https://api.curseforge.com/v1/mods/{mod["projectID"]}/files/{mod["fileID"]}', True)
    version = result.get('modrinthPinned', result.get('modrinthHashLookup', {})).get('data')
    if version:
        result['modrinthProject'] = fetch(MR + 'project/' + version['project_id'])
    return result


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    queries = ['Skin Restorer', 'Naturalist', 'BetterF3', 'ChatAnimation', 'Simply Swords', 'VeinMiner', 'Cape Provider', 'The Aether']
    lock = json.loads(Path('installer/mods-lock.json').read_text(encoding='utf-8-sig'))
    jobs = [('candidate-' + q.lower().replace(' ', '-'), candidate, q) for q in queries]
    jobs += [('lock-' + m['slug'], locked, m) for m in lock]
    jobs += [('github-releases', fetch, 'https://api.github.com/repos/strteamservidores/modpack/releases')]
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        futures = {pool.submit(fn, arg):name for name,fn,arg in jobs}
        for future in concurrent.futures.as_completed(futures):
            name = futures[future]
            try:
                data = future.result()
            except Exception as exc:
                data = {'error': str(exc)}
            (OUT / (name + '.json')).write_text(json.dumps({'collectedAt': datetime.datetime.now(datetime.timezone.utc).isoformat(), 'result': data}, ensure_ascii=False, indent=2), encoding='utf-8')
            print(name, flush=True)
