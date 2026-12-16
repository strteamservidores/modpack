"""Build compact baseline evidence without exposing player logs or copying secrets."""
import collections
import hashlib
import json
from pathlib import Path
import re
import shutil
import zipfile
from audit_expansion import hashes

OUT = Path('audit/2.3.0/evidence')


def main():
    root = Path.home() / 'AppData/Local/MinecraftFriends'
    game = root / 'FreesmData/instances/Minecraft-Friends-AdventurePlus-v1.4-Core-Import2/minecraft'
    private = Path('dist/baseline-private-logs')
    private.mkdir(parents=True, exist_ok=True)
    logs = {}
    for name in ('latest.log', 'debug.log'):
        path = game / 'logs' / name
        if not path.is_file():
            logs[name] = {'missing': True}
            continue
        blob = path.read_bytes()
        (private / name).write_bytes(blob)
        lines = blob.decode('utf-8', 'replace').splitlines()
        errors = [line for line in lines if re.search(r'/(?:ERROR|FATAL)\]|\[(?:ERROR|FATAL)\]', line)]
        categories = collections.Counter((re.search(r'\[(?:[^\]]*/)?(?:ERROR|FATAL)\]\s+\[([^\]]+)\]', line).group(1)
            if re.search(r'\[(?:[^\]]*/)?(?:ERROR|FATAL)\]\s+\[([^\]]+)\]', line) else 'unknown') for line in errors)
        selected = [(i+1, line) for i,line in enumerate(lines) if re.search(r'(?:aether 1\.20\.1|flywheel 1\.|embeddium 0\.|Saving chunks for level.*aether|All dimensions are saved|Done \(|Stopping server)', line)]
        # Hash log lines for cross-checking without committing usernames, chat or network endpoints.
        logs[name] = dict(hashes=hashes(blob), bytes=len(blob), lineCount=len(lines), errorCount=len(errors),
            mixinWarnings=sum('mixin' in l.lower() and ('WARN' in l or 'ERROR' in l) for l in lines),
            errorCategories=dict(categories), selectedEvidence=[dict(line=i, text=l) for i,l in selected[:35]],
            capturedExistingLog=True, newGameTest=False)
    snapshot = Path('dist/expansion-baseline/snapshot-verification.json')
    verification = json.loads(snapshot.read_text(encoding='utf-8'))
    summary = {k:v for k,v in verification.items() if not k.startswith('worlds')}
    summary['worldManifestSha256'] = hashlib.sha256(json.dumps(verification['worldsBefore'], sort_keys=True).encode()).hexdigest()
    summary['originalAndCopyWorldHashesEqual'] = verification['worldsBefore'] == verification['worldsAfter'] == verification['worldsCopy']
    summary['logs'] = logs
    summary['performance'] = dict(ramMiB=None, fps=None, mspt=None, status='manual pending; fixed scenarios have not been run')
    summary['crashReportsPresentAtSnapshot'] = [p.name for p in (game / 'crash-reports').glob('*') if p.is_file()]
    summary['bootstrapSignature'] = 'unsigned; online latest; GitHub digest SHA256, immutable same-tag cache validation, local fallback'
    (OUT / 'baseline.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding='utf-8')
    inspected = json.loads((OUT / 'candidate-static-inspection.json').read_text(encoding='utf-8'))
    resources = {}
    for candidate in inspected:
        file = next(f for f in candidate['selected']['files'] if f['primary'])
        with zipfile.ZipFile(Path('dist/candidate-audit-only') / file['filename']) as jar:
            if candidate['slug'] == 'naturalist':
                lang = json.loads(jar.read('assets/naturalist/lang/en_us.json'))
                resources['naturalistEntities'] = {k:v for k,v in lang.items() if k.startswith('entity.naturalist.')}
                resources['naturalistSpawnResources'] = [n for n in jar.namelist() if 'biome_modifier' in n or 'spawn' in n and n.endswith('.json')]
            if candidate['slug'] == 'simply-swords':
                resources['simplySwordsLootTables'] = [n for n in jar.namelist() if 'loot_tables' in n]
    (OUT / 'candidate-resources.json').write_text(json.dumps(resources, ensure_ascii=False, indent=2), encoding='utf-8')
    lockpath = Path('installer/mods-lock.json')
    lock = json.loads(lockpath.read_text(encoding='utf-8-sig'))
    verification = []
    for mod in lock:
        evidence = json.loads((OUT / ('lock-' + mod['slug'] + '.json')).read_text(encoding='utf-8'))['result']
        local = evidence['local']
        if not local:
            raise ValueError('missing local baseline file: ' + mod['slug'])
        mod['sha256'] = local['hashes']['sha256']
        remote = evidence.get('modrinthPinned', evidence.get('modrinthHashLookup', {})).get('data', {})
        matches = [f for f in remote.get('files', []) if f['filename'] == mod['filename'] and f['hashes'].get('sha512') == local['hashes']['sha512']]
        if len(matches) == 1:
            mod['sha512'] = matches[0]['hashes']['sha512']
        verification.append(dict(slug=mod['slug'], sha256=mod['sha256'],
            modrinthSha512Verified=len(matches) == 1, curseforgeApiVerified=False if mod.get('projectID') else None,
            localOnly=not matches, note='Local inventory is not proof of CurseForge project/file identity; no gameplay validation implied.'))
    lockpath.write_text(json.dumps(lock, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    (OUT / 'lock-verification.json').write_text(json.dumps(verification, indent=2), encoding='utf-8')
    inventory = json.loads((OUT / 'inventory.json').read_text(encoding='utf-8'))
    original_instances = [json.loads(p.read_text(encoding='utf-8')) for p in sorted(OUT.glob('bmc4-?.json'))]
    origins = []
    for record in inventory['records']:
        if record['depth']:
            continue
        matches = []
        for instance in original_instances:
            found = next((r for r in instance['jars'] if r['path'] == record['path']), None)
            if found:
                matches.append(dict(instance=instance['instance'], sameHash=found['hashes']['sha256'] == record['hashes']['sha256']))
        origins.append(dict(filename=record['path'], observedInLocalBmc4=matches,
                            officialOriginVerified=False, label='local BMC4 observation' if matches else 'not found in local BMC4 inventories'))
    (OUT / 'local-origin-comparison.json').write_text(json.dumps(origins, ensure_ascii=False, indent=2), encoding='utf-8')
    cached = json.loads((Path.home() / 'curseforge/minecraft/Instances/Better MC [FORGE] BMC4 (2)/minecraftinstance.json').read_text(encoding='utf-8-sig'))
    aether = next(m for m in cached['installedAddons'] if m['fileNameOnDisk'] == 'aether-1.20.1-1.5.2-neoforge.jar')
    (OUT / 'aether-cached-curseforge.json').write_text(json.dumps(dict(projectId=aether['addonID'],
        fileId=aether['installedFile']['id'], filename=aether['installedFile']['fileName'],
        hashes=aether['installedFile']['hashes'], provenance='local CurseForge cache, NOT a new official API response'), indent=2), encoding='utf-8')
    preserved = []
    for mod in lock:
        file = Path('dist/expansion-baseline/instance/minecraft/mods') / mod['filename']
        preserved.append(dict(filename=mod['filename'], sha256=mod['sha256'],
                              snapshotHashMatches=file.is_file() and hashes(file.read_bytes())['sha256'] == mod['sha256']))
    packs = []
    for base in ('config', 'defaultconfigs'):
        for file in sorted((game / base / 'paxi/datapacks').glob('*')):
            if file.is_file() and ('AdventurePlus' in file.name or file.name in ('Scaring_The_Scarecrows_1.20.1.zip', 'Supplementaries Compat 1.0.zip',
                "Farmer's Delight Cutting Compat 1.0.zip", 'Quark_Corundumless_Corundum.zip', 'VB-MobVariantCompat1.4.1.zip')):
                packs.append(dict(path=file.relative_to(game).as_posix(), hashes=hashes(file.read_bytes())))
    r0 = [dict(path=r['path'], mods=r['mods'], hashes=r['hashes']) for r in inventory['records'] if r['depth'] == 0 and 'justenoughbreeding' in r['path'].lower()]
    (OUT / 'preservation.json').write_text(json.dumps(dict(criticalMods=preserved, r0=r0, stabilityDatapacks=packs,
        runtimeRegressionTested=False), ensure_ascii=False, indent=2), encoding='utf-8')
    print('Baseline summarized; SHA256 added for all 15 installed files; official SHA512:', sum(x['modrinthSha512Verified'] for x in verification))


if __name__ == '__main__':
    main()
