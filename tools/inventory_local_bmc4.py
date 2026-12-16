"""Inventory every local CurseForge BMC4 instance using the same recursive scanner."""
import json
from pathlib import Path
from audit_expansion import inventory

if __name__ == '__main__':
    root = Path.home() / 'curseforge/minecraft/Instances'
    summary = []
    for index, game in enumerate(sorted(root.glob('Better MC*BMC4*'))):
        if not (game / 'mods').is_dir():
            continue
        result = inventory(game)
        output = Path(f'dist/bmc4-inventory-{index}.json')
        output.parent.mkdir(exist_ok=True)
        output.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
        # Full metadata is local; compact manifest records exact membership and hashes in Git.
        compact = dict(instance=game.name, topLevel=result['topLevel'], nested=result['nested'],
            jars=[dict(path=r['path'], hashes=r['hashes'], mods=r['mods'], mixins=r['mixins'], errors=r['errors']) for r in result['records']])
        target = Path(f'audit/2.3.0/evidence/bmc4-{index}.json')
        target.write_text(json.dumps(compact, ensure_ascii=False, indent=2), encoding='utf-8')
        summary.append({k:compact[k] for k in ('instance', 'topLevel', 'nested')})
        print(summary[-1], flush=True)
    Path('audit/2.3.0/evidence/bmc4-summary.json').write_text(json.dumps(summary, indent=2), encoding='utf-8')
