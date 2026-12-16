"""Snapshot baseline and exercise installer-cache rollback offline, never live state.

Snapshot is a copy, not a clean installation or a gameplay test. Requires closed game.
Usage: python tools/prepare_expansion_baseline.py <MinecraftFriends root> <output>
"""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import zipfile

EXPECTED = '5B18474AEF5D7D113E88C96C3B4BFACA337C7AAC1D159B25CF9CDE1CAD016DE0'


def sha(path):
    with path.open('rb') as handle:
        return hashlib.file_digest(handle, 'sha256').hexdigest().upper()


def tree(root):
    return {p.relative_to(root).as_posix(): sha(p) for p in sorted(root.rglob('*')) if p.is_file()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    source, output = args.source.resolve(), args.output.resolve()
    if output.exists() or source == output or source in output.parents:
        parser.error('output must be new and outside source')
    cache = source / 'OnlineInstaller'
    state = json.loads((cache / 'current.json').read_text(encoding='utf-8-sig'))
    archive = cache / ('v2.2.1-' + EXPECTED + '.zip')
    if sha(archive) != EXPECTED or state != dict(tag='v2.2.1', hash=EXPECTED):
        raise ValueError('baseline identity mismatch')
    with zipfile.ZipFile(archive) as zipped:
        version = json.loads(zipped.read('version.json'))
        if version != dict(version='2.2.1', engine='1.8', channel='stable'):
            raise ValueError('version identity mismatch')
        for entry in zipped.infolist():
            destination = (output / 'installer-2.2.1' / entry.filename).resolve()
            if not destination.is_relative_to(output / 'installer-2.2.1'):
                raise ValueError('unsafe archive path')
    output.mkdir(parents=True)
    rollback = output / 'rollback'
    rollback.mkdir()
    shutil.copy2(archive, rollback / 'AdventurePlus.zip')
    shutil.copy2(cache / 'current.json', rollback / 'baseline-current.json')
    if (cache / 'previous.json').exists():
        shutil.copy2(cache / 'previous.json', rollback / 'original-previous.json')
    with zipfile.ZipFile(archive) as zipped:
        zipped.extractall(output / 'installer-2.2.1')
    instance = source / 'FreesmData/instances/Minecraft-Friends-AdventurePlus-v1.4-Core-Import2'
    game = instance / 'minecraft'
    before = tree(game / 'saves')
    print('Copying baseline instance (mods/config/resources/world copies)...', flush=True)
    # Keep private logs, screenshots, accounts, caches and network state outside the snapshot.
    for name in ('mods', 'config', 'defaultconfigs', 'configureddefaults', 'resourcepacks', 'shaderpacks',
                 'moonlight-global-datapacks', 'saves'):
        if (game / name).is_dir():
            shutil.copytree(game / name, output / 'instance/minecraft' / name)
    for name in ('instance.cfg', 'mmc-pack.json'):
        shutil.copy2(instance / name, output / 'instance' / name)
    shutil.copy2(game / 'options.txt', output / 'instance/minecraft/options.txt')
    copied = tree(output / 'instance/minecraft/saves')
    after = tree(game / 'saves')
    if before != copied or before != after:
        raise ValueError('world snapshot mismatch or originals changed while copying')
    # Model the future current -> previous transition using the real pre-upgrade state.
    shutil.copy2(rollback / 'baseline-current.json', rollback / 'previous.json')
    (rollback / 'current.json').write_text(json.dumps(dict(tag='v2.3.0-test', hash='0'*64)), encoding='utf-8')
    shutil.copy2(rollback / 'previous.json', rollback / 'current.json')
    with zipfile.ZipFile(rollback / 'AdventurePlus.zip') as zipped:
        zipped.extractall(rollback / 'restored-installer')
    restored = tree(rollback / 'restored-installer')
    original = tree(output / 'installer-2.2.1')
    if restored != original or sha(rollback / 'current.json') != sha(rollback / 'baseline-current.json'):
        raise ValueError('offline rollback failed')
    evidence = dict(zipSha256=sha(rollback / 'AdventurePlus.zip'), version=version,
        worldFiles=len(before), worldsBefore=before, worldsCopy=copied, worldsAfter=after,
        offlineCacheRollback='passed', installerRestoredIdentical=restored == original,
        note='No game launched. No update, game-mod rollback or online bootstrap tested.')
    (output / 'snapshot-verification.json').write_text(json.dumps(evidence, indent=2), encoding='utf-8')
    print(json.dumps(dict(worldFiles=len(before), archiveVerified=True, worldsIdentical=True, offlineCacheRollback='passed')))


if __name__ == '__main__':
    main()
