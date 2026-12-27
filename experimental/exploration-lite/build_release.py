"""Build a small private-to-public patch package; never bundle third-party JARs."""
from pathlib import Path
import hashlib
import json
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
OUT = ROOT / 'dist/exploration-lite-release'
OUT.mkdir(exist_ok=True)
def sha(path):
    with path.open('rb') as handle:
        return hashlib.file_digest(handle, 'sha256').hexdigest()

manifest = json.loads((HERE / 'manifest.json').read_text(encoding='utf-8'))
fix = ROOT / 'tools/arachnid-fix/build' / manifest['fix']['filename']
assert fix.is_file(), 'Build tools/arachnid-fix/build.py first.'
manifest['fix']['sha256'] = sha(fix)
for entry in manifest['target']:
    if entry['filename'] == fix.name:
        entry['sha256'] = sha(fix)
assert len(manifest['base']) == 397 and len(manifest['target']) == 387
assert len(manifest['remove']) == 15
assert manifest['arachnid']['bundled'] is False
assert all(entry['bundled'] is False for entry in manifest['downloads'])
(HERE / 'manifest.json').write_text(json.dumps(manifest, indent=2) + chr(10), encoding='utf-8')
files = ['Preparar-Lite.ps1', 'Preparar-Lite.bat', 'LEIA-ME.md', 'CHANGELOG.md',
         'VALIDACAO.md', 'manifest.json', 'arachnid.toml', 'adventureplus-arachnid-fix.properties']
package = OUT / 'AdventurePlus.zip'
with zipfile.ZipFile(package, 'w', zipfile.ZIP_DEFLATED) as archive:
    for name in files:
        archive.write(HERE / name, name)
    archive.write(fix, fix.name)
    archive.write(ROOT / 'tools/arachnid-fix/LICENSE', 'FIX-LICENSE.txt')
    assert [name for name in archive.namelist() if name.endswith('.jar')] == [fix.name]
(OUT / 'AdventurePlus.zip.sha256').write_text(sha(package) + '  AdventurePlus.zip' + chr(10), encoding='ascii')
print(package, sha(package))
