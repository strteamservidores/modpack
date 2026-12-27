"""Build with a full JDK 17 (or JDK 21 with --release 17 support).
The compile-only stub is not shipped in the mod; Forge supplies the real annotation.
"""
import pathlib, subprocess, zipfile
root=pathlib.Path(__file__).resolve().parent
out=root/'build'/'classes'; out.mkdir(parents=True,exist_ok=True)
files=[*root.glob('src/**/*.java'),*root.glob('stubs/**/*.java')]
subprocess.check_call(['javac','--release','17','-d',str(out),*map(str,files)])
jar=root/'build'/'AdventurePlus-Arachnid-Fix-0.2.0-experimental.jar'
with zipfile.ZipFile(jar,'w',zipfile.ZIP_DEFLATED) as z:
 z.writestr('META-INF/MANIFEST.MF','Manifest-Version: 1.0\r\n\r\n')
 for p in (out/'adventureplus').rglob('*.class'):z.write(p,p.relative_to(out))
 for p in (root/'resources').rglob('*'):
  if p.is_file():z.write(p,p.relative_to(root/'resources'))
print(jar)
