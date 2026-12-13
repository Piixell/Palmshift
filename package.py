"""Build and package only the public runtime and documentation."""
from pathlib import Path
import csv
import re
import hashlib
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parent
FILES = (
    "build/bin/plugins/palmshift.asi",
    "build/bin/plugins/Palmshift/Palmshift.exe",
    "build/bin/scripts/palmshift.luau",
    "build/bin/scripts/palmshift/icon.png",
    *("build/bin/plugins/Palmshift/locales/" + f.name for f in sorted((ROOT / "locales").glob("*.json"))),
    "src/plugin/LICENSE-VISE.txt",
    "photos.csv",
    "LICENSE",
    "NOTICE.md",
    "README.md",
    "docs/renderer.md",
    "docs/upgrade.md",
    "docs/bank.md",
    "docs/localization.md",
    "docs/screenshots/catalog.png",
    "docs/screenshots/italirsx.png",
    "docs/screenshots/garage.png",
)


def verified_photos():
    catalog = (ROOT / "src/app/Catalog.cs").read_text(encoding="utf-8")
    ids = re.findall(r'"([^"]+)"', catalog.split("ids =", 1)[1].split(";", 1)[0])
    with (ROOT / "photos.csv").open(encoding="utf-8", newline="") as stream:
        rows = list(csv.DictReader(stream))
    if sorted(ids) != sorted(row["id"] for row in rows) or len(set(ids)) != len(ids):
        raise ValueError("Photo index does not match the catalog")
    for row in rows:
        key, name = row["id"], row["filename"]
        if not re.fullmatch("[a-z0-9_]+", key) or name not in (key + ".jpg", key + ".png"):
            raise ValueError("Invalid photo name for " + key)
        path = "build/bin/palmshift/photos/" + name
        if hashlib.sha256((ROOT / path).read_bytes()).hexdigest() != row["photo_sha256"]:
            raise ValueError("Unexpected photo content for " + key)
        yield path


def main():
    subprocess.run(["cmd.exe", "/d", "/c", "build.cmd"], cwd=ROOT, check=True)
    release = ROOT / "dist" / "Palmshift-1.4.0-rc.1-win64.zip"
    release.parent.mkdir(exist_ok=True)
    temp = release.with_suffix(".tmp")
    with zipfile.ZipFile(temp, "w", zipfile.ZIP_DEFLATED) as archive:
        for name in (*FILES, *verified_photos()):
            archive.write(ROOT / name, name.removeprefix("build/"))
    with zipfile.ZipFile(temp) as archive:
        if archive.testzip() is not None:
            raise ValueError("Invalid archive")
    temp.replace(release)
    print(hashlib.sha256(release.read_bytes()).hexdigest(), release.name)


if __name__ == "__main__":
    main()
