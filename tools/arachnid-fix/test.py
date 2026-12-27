"""Run metadata, behavior and real-ASM tests with existing Prism runtime libraries."""
from pathlib import Path
import os
import subprocess
import sys

root = Path(__file__).resolve().parent
jar = Path(sys.argv[1]).resolve()
libs = Path.home() / 'AppData/Roaming/PrismLauncher/libraries'
runtime = [libs / 'org/openjdk/nashorn/nashorn-core/15.4/nashorn-core-15.4.jar']
runtime += [libs / f'org/ow2/asm/{n}/9.9.1/{n}-9.9.1.jar' for n in ['asm', 'asm-tree', 'asm-analysis', 'asm-util']]
# Nashorn also needs ASM commons; take one installed version explicitly.
runtime += [sorted((libs / 'org/ow2/asm/asm-commons').glob('*/*.jar'))[-1]]
assert all(p.is_file() for p in runtime)
classes = root / 'build/test-classes'
classes.mkdir(parents=True, exist_ok=True)
cp = os.pathsep.join(map(str, [classes, root / 'build/classes', *runtime]))
sources = [*root.glob('tests/*.java'), *root.glob('tests/stubs/**/*.java')]
def run(args):subprocess.run(args, check=True, cwd=root)
run(['javac','--release','17','-cp',cp,'-d',str(classes),*map(str,sources)])
run(['java','-cp',cp,'adventureplus.arachnidfix.HookTest'])
run(['java','-cp',cp,'TransformTest',str(root/'resources/coremods/arachnid_fix.js'),str(jar)])
run([sys.executable,str(root/'tests/check-metadata.py'),str(root/'build/AdventurePlus-Arachnid-Fix-0.2.0-experimental.jar')])
