"""Read-only inventory of a Forge instance, including recursively nested JARs.

Python 3.11+; never imports or executes code from inspected archives.
"""
import argparse
import collections
import hashlib
import io
import json
from pathlib import Path
import re
import tomllib
import zipfile


def hashes(data):
    return {name: hashlib.new(name, data).hexdigest() for name in ('sha1', 'sha256', 'sha512')}


def inspect_jar(data, owner, depth=0):
    record = dict(path=owner, depth=depth, size=len(data), hashes=hashes(data),
                  mods=[], metadata={}, mixins={}, mixinDeclarations=[], errors=[])
    results = [record]
    try:
        with zipfile.ZipFile(io.BytesIO(data)) as jar:
            names = set(jar.namelist())
            manifest = jar.read('META-INF/MANIFEST.MF').decode('utf-8', 'replace') if 'META-INF/MANIFEST.MF' in names else ''
            manifest = manifest.replace('\r\n ', '').replace('\n ', '')
            record['manifest'] = manifest
            record['mixinDeclarations'] = [x.strip() for match in re.finditer(r'^MixinConfigs:\s*([^\r\n]+)', manifest, re.M)
                                           for x in match.group(1).split(',')]
            for name in ('META-INF/mods.toml', 'META-INF/neoforge.mods.toml', 'fabric.mod.json', 'quilt.mod.json', 'META-INF/jarjar/metadata.json'):
                if name not in names:
                    continue
                raw = jar.read(name).decode('utf-8', 'replace')
                try:
                    meta = tomllib.loads(raw) if name.endswith('.toml') else json.loads(raw)
                    record['metadata'][name] = meta
                    if name.endswith('.toml'):
                        for mod in meta.get('mods', []):
                            version = mod.get('version')
                            if version == '${file.jarVersion}':
                                version = next((line.split(': ', 1)[1] for line in manifest.splitlines() if line.startswith('Implementation-Version: ')), version)
                            record['mods'].append(dict(id=mod.get('modId'), version=version,
                                loader=name, side='unknown (Forge metadata does not declare whole-mod side)',
                                dependencies=meta.get('dependencies', {}).get(mod.get('modId'), [])))
                    elif name == 'fabric.mod.json':
                        record['mixinDeclarations'].extend(x if isinstance(x, str) else x['config'] for x in meta.get('mixins', []))
                        record['mods'].append(dict(id=meta.get('id'), version=meta.get('version'),
                            loader=name, side=meta.get('environment', '*'), dependencies=meta.get('depends', {})))
                except (ValueError, TypeError) as exc:
                    record['errors'].append(f'{name}: {exc}')
                    record['metadata'][name] = {'unparsed': raw}
                    if name.endswith('.json') and 'Invalid control character' in str(exc):
                        # Some packaged descriptions contain literal tabs/newlines in JSON strings.
                        # Preserve strict failure above and label the tolerant fallback explicitly.
                        try:
                            meta = json.loads(raw, strict=False)
                            if name == 'fabric.mod.json':
                                record['mods'].append(dict(id=meta.get('id'), version=meta.get('version'), loader=name,
                                    side=meta.get('environment', '*'), dependencies=meta.get('depends', {}), tolerantParse=True))
                        except ValueError:
                            pass
            # Include actual files, not only declared configs. Duplicate file != proven runtime collision.
            for name in sorted(names):
                if name.endswith('.json') and ('mixin' in name.lower()):
                    blob = jar.read(name)
                    record['mixins'][name] = hashes(blob)['sha256']
                if name.endswith('.jar') and name.startswith(('META-INF/jars/', 'META-INF/jarjar/')):
                    if depth >= 8 or jar.getinfo(name).file_size > 256 * 1024 * 1024:
                        record['errors'].append(f'nested limit: {name}')
                    else:
                        results.extend(inspect_jar(jar.read(name), owner + '!/' + name, depth + 1))
    except (zipfile.BadZipFile, OSError, RuntimeError) as exc:
        record['errors'].append(str(exc))
    return results


def inventory(game):
    records = []
    for path in sorted((game / 'mods').glob('*.jar')):
        records.extend(inspect_jar(path.read_bytes(), path.name))
    ids, mixins, declarations = collections.defaultdict(list), collections.defaultdict(list), collections.defaultdict(list)
    for rec in records:
        for mod in rec['mods']:
            ids[mod['id']].append(dict(path=rec['path'], version=mod['version'], sha256=rec['hashes']['sha256']))
        for name, digest in rec['mixins'].items():
            mixins[name].append(dict(path=rec['path'], sha256=digest))
        for name in set(rec['mixinDeclarations']):
            declarations[name].append(dict(path=rec['path'], filePresent=name in rec['mixins']))
    return dict(topLevel=sum(r['depth'] == 0 for r in records), nested=sum(r['depth'] > 0 for r in records),
                records=records, duplicateIds={k:v for k,v in ids.items() if len({x['path'] for x in v}) > 1},
                duplicateMixinFiles={k:v for k,v in mixins.items() if len(v) > 1},
                repeatedMixinDeclarations={k:v for k,v in declarations.items() if len(v) > 1})


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('game', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    if not (args.game / 'mods').is_dir():
        parser.error('game/mods must exist')
    result = inventory(args.game)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
    print(json.dumps(dict(topLevel=result['topLevel'], nested=result['nested'], duplicateIds=len(result['duplicateIds']),
                          duplicateMixinFiles=len(result['duplicateMixinFiles'])), ensure_ascii=False))
