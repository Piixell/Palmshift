"""Build and test the public package entirely from a clean source checkout."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import urllib.request
import zipfile

os.chdir(Path(__file__).resolve().parent)
version = Path("VERSION").read_text().strip()
assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version)
if os.getenv("GITHUB_REF_TYPE") == "tag" and os.getenv("GITHUB_REF_NAME") != "v" + version:
    raise SystemExit("Tag and VERSION differ")
out = Path("build")
deps = out / "deps"
deps.mkdir(parents=True, exist_ok=True)
dist = Path("dist")
dist.mkdir(exist_ok=True)
vise = "https://raw.githubusercontent.com/letilav0/VISE/64e08a19a3322dfa526a4c59d3ff502d7c775131/"


def dependency(filename, url, digest):
    path = deps / filename
    if not path.exists():
        with urllib.request.urlopen(url, timeout=90) as response:
            data = response.read()
    else:
        data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"Checksum mismatch for {filename}")
    if not path.exists():
        path.write_bytes(data)
    return data


dependency("luau.zip", "https://github.com/luau-lang/luau/releases/download/0.750/luau-windows.zip",
           "9b89613725cf6c665020f0bdb3feee5c9dbc7884aec78db92a38b7bc3419dba4")
with zipfile.ZipFile(deps / "luau.zip") as archive:
    for binary in ("luau.exe", "luau-compile.exe"):
        (deps / binary).write_bytes(archive.read(binary))
profile = json.loads(dependency("natives.json", vise + "profiles/natives.1.0.2.1.json",
    "3b6db1b775748ce3fd73008fefb1fd9264aeb4512bc00c2547292ecc4c1f18df"))
draw = dependency("ui_kit_draw.luau", vise + "scripts/lib/ui_kit_draw.luau",
    "fceb6ca3306e584ee06b21368be97b320f5e9324bc1b071327c7d0bff0497edb").decode()
font = dependency("ui_kit_font.luau", vise + "scripts/lib/ui_kit_font.luau",
    "c1ad9ea04fb520b88f720c17ef379deb9e34e5a1d24312aa0790a2cb0d17819a").decode()

source = Path("src/app/Catalog.cs").read_text(encoding="utf8")
def field(name):
    return json.loads('['+re.search(r'\[\] '+name+r'\s*=\s*\{(.*?)\};',source,re.S)[1]+']')
cars=list(zip(*(field(n) for n in ('names','makes','classes','prices')),strict=True))
assert len(cars)==155 and all(c[3]>0 for c in cars)
scores=re.findall(r'\{\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+)\s*\}',source.split("scores =")[1])
def specs(x):
    return '   /   '.join({'m':v+' kg','g':v+' gears','t':v+' s'}[k] for k,v in re.findall(r'([mgt]):([0-9.]+)',x))
cars=[(*c,i,specs(d),*map(int,s)) for c,i,d,s in zip(cars,field('ids'),field('details'),scores,strict=True)]
data='local cars={\n'+''.join('{'+json.dumps(row,ensure_ascii=False)[1:-1]+'},\n' for row in cars)+'}\n'

hashes={v['name']:v['hash'] for v in profile['natives']}
def module(name):
    return (Path("src/scripts") / (name + ".luau")).read_text(encoding="utf8")


app = module("app")
for part in ("market", "locale", "bank", "delivery", "views"):
    marker = "-- " + part.upper()
    assert app.count(marker) == 1
    app = app.replace(marker, module(part))
names=set(re.findall(r'call\("([A-Z]+::[A-Z_]+)"',app))-{'ENTITY::_GET_ENTITY_ATTACHED_TO_PED_'}
names.discard("VISE::_CREATE_VEHICLE")
names.update('ENTITY::_GET_ENTITY_ATTACHED_TO_PED_'+s+'_HAND' for s in ('LEFT','RIGHT'))
lookup='local nativeIds={\n'+''.join('["'+k+'"]="'+hashes[k]+'",\n' for k in sorted(names))+'}\n'
print(len(names),'native names verified',sorted(set(c[2] for c in cars)))
packs={f.stem[:2]:json.loads(f.read_text(encoding="utf-8-sig")) for f in sorted(Path("locales").glob("*.json"))}
assert len(packs)==5 and all(set(t)==set(packs["en"]) for t in packs.values())
def quote(s):
    return json.dumps(s.replace("←","<").replace("→",">").replace("↑","^").replace("★","+").replace("·","/").replace("–","-").replace("•","/").replace("…","..."),ensure_ascii=False)
strings="local translations={"+",".join(k+"={"+",".join('['+quote(a)+']='+quote(b) for a,b in t.items())+"}" for k,t in packs.items())+"}\n"
config='local systemLanguage="en"\nlocal legacy={}\nlocal priorCars=nil\nlocal legacyFavorites=""\n'
script=config+strings+lookup+data+app.replace('N.call(name,sig','N.call(nativeIds[name] or name,sig')
script=script.replace('@VERSION@',version)
(out/'palmshift_rt.luau').write_text(script,encoding='utf8')
# The test harness provides native calls. Use the actual VISE text and sprite code.
draw = draw.replace('require("ui_kit_font")', '(function()\n' + font + '\nend)()')
test = Path("tests/test.luau").read_text(encoding="utf8")
test = test.replace("-- KIT", "local kit=(function()\n" + draw + "\nend)()")
test = test.replace("-- APP", script.replace('require("ui_kit_draw")', "kit"))
(out / "run.luau").write_text(test, encoding="utf8")
subprocess.run([deps / "luau-compile.exe", "--null", out / "palmshift_rt.luau"], check=True)
subprocess.run([deps / "luau.exe", out / "run.luau"], check=True)

# Generate the icon and seven texture sheets from the tracked source assets.
csc = Path(os.environ["SystemRoot"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
subprocess.run([csc, "/nologo", "/r:System.Drawing.dll", r"/out:build\Icon.exe", r"tools\Icon.cs"], check=True)
subprocess.run([out / "Icon.exe", out / "palmshift_rt.png"], check=True)
subprocess.run(["powershell.exe", "-NoProfile", "-File", "tools/photos.ps1"], check=True)

installer = Path("installer/Install.ps1").read_text().replace("@VERSION@", version)
package = dist / f"Palmshift-{version}-win64.zip"
with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED) as z:
    for name in ("README.md", "LICENSE", "LICENSE-MIT", "NOTICE", "NOTICE.md", "photos.csv", "VERSION",
                 "docs/bank.md", "docs/renderer.md", "docs/upgrade.md", "docs/localization.md",
                 f"docs/releases/{version}.md"):
        z.write(name)
    z.writestr("Install.ps1", installer)
    for name in ("Install.cmd", "Restore.cmd"):
        z.write(Path("installer") / name, name)
    for name in ("palmshift_rt.luau", "palmshift_rt.png", *(f"palmshift_photos/cars{i}.png" for i in range(7))):
        z.write(out / name, "bin/scripts/" + name)
    for folder in ("src", "tests", "locales", "tools", "installer"):
        for path in sorted(Path(folder).rglob("*")):
            if path.suffix in {".cs", ".luau", ".ps1", ".cmd", ".json"}:
                z.write(path, "source/" + path.as_posix())
    for name in ("package.py", "build.cmd", "VERSION"):
        z.write(name, "source/" + name)
with zipfile.ZipFile(package) as z:
    assert z.testzip() is None
    assert not any(n.endswith((".dll", ".exe", ".asi")) for n in z.namelist())
print(f"Verified {package}: {hashlib.sha256(package.read_bytes()).hexdigest()}")

subprocess.run(["powershell.exe", "-NoProfile", "-File", "tests/installer.ps1", "-Archive", package.resolve()], check=True)
