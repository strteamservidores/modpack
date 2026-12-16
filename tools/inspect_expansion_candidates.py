"""Download API-selected candidate files to ignored private audit cache, inspect only."""
import json
from pathlib import Path
import urllib.request
from audit_expansion import hashes, inspect_jar
from query_expansion_apis import fetch, MR, OUT

SELECTED = {'skin-restorer': 'skinrestorer', 'naturalist': 'naturalist', 'betterf3': 'betterf3',
            'chatanimation': 'chatanimation', 'simply-swords': 'simply-swords'}


if __name__ == '__main__':
    cache = Path('dist/candidate-audit-only')
    cache.mkdir(parents=True, exist_ok=True)
    result = []
    for query, slug in SELECTED.items():
        evidence = json.loads((OUT / ('candidate-' + query + '.json')).read_text(encoding='utf-8'))['result']
        project = next(p for p in evidence['projects'] if p['hit']['slug'] == slug)
        selected = project['candidate']
        if slug == 'naturalist':
            # API marks 5.0pre2 as release; name still explicitly denotes a prerelease.
            selected = next(v for v in project['forge1201']['data'] if v['id'] == 'fapHaClR' and v['version_number'] == '4.0.3')
        if slug == 'simply-swords':
            # Newer 1.70.x requires Simply Tooltips, absent in baseline. Prefer existing libraries.
            selected = next(v for v in project['forge1201']['data'] if v['id'] == 'OFYmngee' and v['version_number'] == '1.56.0-1.20.1')
        file = next(f for f in selected['files'] if f['primary'])
        if not file['url'].startswith('https://cdn.modrinth.com/') or Path(file['filename']).name != file['filename']:
            raise ValueError('unsafe candidate URL or name')
        with urllib.request.urlopen(urllib.request.Request(file['url'], headers={'User-Agent': 'AdventurePlus-Audit/2.3.0'}), timeout=90) as response:
            blob = response.read(128 * 1024 * 1024)
        digests = hashes(blob)
        if len(blob) != file['size'] or any(digests[k] != v for k,v in file['hashes'].items()):
            raise ValueError('candidate API hash mismatch: ' + slug)
        (cache / file['filename']).write_bytes(blob)
        deps = {d['project_id']: fetch(MR + 'project/' + d['project_id']) for d in selected['dependencies'] if d.get('project_id')}
        result.append(dict(slug=slug, project=project['project'], selected=selected, hashes=digests,
                           apiHashesMatch=True, dependencies=deps, jar=inspect_jar(blob, file['filename'])))
        print(slug + ': inspected, hashes match; not installed', flush=True)
    (OUT / 'candidate-static-inspection.json').write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
