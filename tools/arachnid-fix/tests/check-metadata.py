"""Static regression check for the metadata crash from Forge's MavenVersionAdapter.
This does not run Maven or Forge: the exact range syntax is verified against
Maven Artifact 3.8.5 VersionRange documentation.
"""
import sys, zipfile, tomllib, re, json
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    m = tomllib.loads(z.read("META-INF/mods.toml").decode())
    assert m["mods"][0]["version"] == "0.2.0"
    ds = m["dependencies"]["adventureplus_arachnid_fix"]
    assert len(ds) == 3
    dep = {d["modId"]: d["versionRange"] for d in ds}
    assert dep == {"forge":"[47,48)", "minecraft":"[1.20.1,1.20.2)", "arachnid":"[2.5.1]"}
    for spec in [m["loaderVersion"], *dep.values()]:
        match = re.fullmatch(r"[\[(]([^,]*),([^,]*)[\])]", spec)
        assert not (match and match[1] == match[2]), spec
    assert z.namelist().count("pack.mcmeta") == 1
    pack = json.loads(z.read("pack.mcmeta"))["pack"]
    assert pack["pack_format"] == 15
    assert isinstance(pack["description"], dict) and pack["description"]["text"]
    coremods = json.loads(z.read("META-INF/coremods.json"))
    assert all(v in z.namelist() for v in coremods.values())
    print("PASS: root pack.mcmeta, Minecraft 1.20.1 pack format and coremod resource paths")
    print("PASS: valid exact dependency notation, no equal range boundaries, expected mod version and ZIP integrity")
