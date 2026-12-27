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
assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-(?:dev|beta)\.[0-9]+(?:\.[0-9]+)?)?", version)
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
bikes=json.loads(Path("src/app/Motorcycles.json").read_text(encoding="utf8"))
assert len(bikes)==9 and all(len(b)==10 and b[2]=="moto" and b[3]>0 for b in bikes)
def joaat(key):
    h=0
    for b in key.encode("ascii"):
        h=((h+b)*1025)&0xffffffff
        h ^= h>>6
    h=(h*9)&0xffffffff
    return ((h^(h>>11))*32769)&0xffffffff
assert [joaat("vehiclespec_"+v[4]+"_base_spec_item") for v in bikes]==[
    0x00a63ca2,0xbb488490,0xed00efba,0xa0abd19c,0xfb64cd11,0x0569912b,0x228f88c8,0xf44e8ee3,0x4aa25307]
import csv
with open("photos.csv",encoding="utf-8-sig") as file:
    photos={row["id"]:row for row in csv.DictReader(file)}
assert len(photos)==164
for bike in bikes:
    source=photos[bike[4]]
    assert source["filename"]==bike[4]+".jpg"
    assert hashlib.sha256((Path("assets/photos")/source["filename"]).read_bytes()).hexdigest()==source["photo_sha256"]
cars.extend(bikes)
keys=[joaat("vehiclespec_"+v[4]+"_base_spec_item") for v in cars]
assert len(set(keys))==len(cars)
# ViceGarage src/lots.h and src/property_rules.cpp. Bay labels are one-based.
spots=[joaat("slotid_vehicle_"+str(i)) for i in range(118)]
assert spots[:3]==[0x2255fa35,0x1142580e,0xa772847c] and len(set(spots))==118 and spots[-1]==0x186c37c3
(out/"GarageSlots.h").write_text("constexpr unsigned slots[]={"+",".join(hex(k)+"u" for k in spots)+"};\n")
(out/"InventoryItems.h").write_text("constexpr unsigned items[]={"+",".join(hex(k)+"u" for k in keys)+"};\n")
assert len({c[4] for c in cars})==len(cars)
data='local baySlots={'+','.join(hex(k) for k in spots)+'}\nlocal cars={\n'+''.join('{'+json.dumps(row,ensure_ascii=False)[1:-1]+'},\n' for row in cars)+'}\n'

if os.getenv("VISE_BIN"):
    host = Path(os.environ["VISE_BIN"])
    profile = json.loads((host/"profiles/natives.1.0.2.1.json").read_bytes())
    assert profile["build"] == "1.0.2.1"
    draw = (host/"scripts/lib/ui_kit_draw.luau").read_text(encoding="utf8")
    font = (host/"scripts/lib/ui_kit_font.luau").read_text(encoding="utf8")
    print("Testing installed profile and UI kit", host)
hashes={v['name']:v['hash'] for v in profile['natives']}
def module(name):
    return (Path("src/scripts") / (name + ".luau")).read_text(encoding="utf8")


app = module("app")
for part in ("inventory", "market", "registration", "locale", "bank", "local_garage", "delivery", "ownership", "views"):
    marker = "-- " + part.upper()
    assert app.count(marker) == 1
    app = app.replace(marker, module(part))
names=set(re.findall(r'call\("([A-Z]+::[A-Z_]+)"',app))-{'ENTITY::_GET_ENTITY_ATTACHED_TO_PED_'}
names.update(re.findall(r'(?:probeValue\(|pcall\(call,)"([A-Z]+::[A-Z_]+)"',app))
names.update(re.findall(r'pcall\(N.call,"([A-Z]+::[A-Z_]+)"',app))
names.difference_update({'VISE::_CREATE_VEHICLE','VISE::_ADD_CASH','VISE::_CREATE_VEHICLE_TRACKED','VISE::_CREATE_RESULT','VISE::_CREATE_RELEASE'})
names.update('ENTITY::_GET_ENTITY_ATTACHED_TO_PED_'+s+'_HAND' for s in ('LEFT','RIGHT'))
lookup='local nativeIds={\n'+''.join('["'+k+'"]="'+hashes[k]+'",\n' for k in sorted(names))+'}\n'
inventory = module("inventory")
allowed = {"PLAYER::PLAYER_PED_ID","INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED","INVENTORY::_INVENTORY_GET_INVENTORY_IS_VALID","INVENTORY::INVENTORY_GET_GUID_FROM_ITEMID","INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD","INVENTORY::_INVENTORY_GET_ITEM_DATA_WITH_GUID"}
assert set(re.findall(r'n.call\("([^"]+)"',inventory)) == allowed
assert set(names) <= hashes.keys()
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

assert "Palmshift.Inventory4.command" not in script and "_INVENTORY_COMMIT_ITEM_CHANGE" not in script
# Generate the icon and seven texture sheets from the tracked source assets.
csc = Path(os.environ["SystemRoot"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
subprocess.run([csc, "/nologo", "/r:System.Drawing.dll", r"/out:build\Icon.exe", r"tools\Icon.cs"], check=True)
subprocess.run([out / "Icon.exe", out / "palmshift_rt.png"], check=True)
subprocess.run(["powershell.exe", "-NoProfile", "-File", "tools/photos.ps1"], check=True)

subprocess.run(["cmd.exe", "/c", "tools\\BuildRegistration.cmd"],check=True)
plugin=out/"PalmshiftInventory.asi"
plugin_hash=hashlib.sha256(plugin.read_bytes()).hexdigest().upper()
installer = Path("installer/Install.ps1").read_text().replace("@VERSION@", version).replace("@PLUGIN_HASH@", plugin_hash)
package = dist / f"Palmshift-{version}-win64.zip"
with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED) as z:
    for name in ("README.md", "LICENSE", "LICENSE-MIT", "NOTICE", "NOTICE.md", "photos.csv", "VERSION",
                 "docs/bank.md", "docs/renderer.md", "docs/upgrade.md", "docs/localization.md",
                 f"docs/releases/{version}.md"):
        z.write(name)
    z.writestr("Install.ps1", installer)
    z.write(plugin,"bin/plugins/PalmshiftInventory.asi")
    for name in ("Install.cmd", "Restore.cmd"):
        z.write(Path("installer") / name, name)
    for name in ("palmshift_rt.luau", "palmshift_rt.png", "palmshift_photos/bikes_gtabase.png", *(f"palmshift_photos/cars{i}.png" for i in range(7))):
        z.write(out / name, "bin/scripts/" + name)
    for folder in ("src", "tests", "locales", "tools", "installer"):
        for path in sorted(Path(folder).rglob("*")):
            if path.suffix in {".cpp",".h",".txt",".cs", ".luau", ".ps1", ".cmd", ".json"}:
                z.write(path, "source/" + path.as_posix())
    for name in ("package.py", "build.cmd", "VERSION"):
        z.write(name, "source/" + name)
with zipfile.ZipFile(package) as z:
    assert z.testzip() is None
    assert [n for n in z.namelist() if n.endswith((".dll", ".exe", ".asi"))]==["bin/plugins/PalmshiftInventory.asi"]
print(f"Verified {package}: {hashlib.sha256(package.read_bytes()).hexdigest()}")

subprocess.run(["powershell.exe", "-NoProfile", "-File", "tests/installer.ps1", "-Archive", package.resolve()], check=True)
