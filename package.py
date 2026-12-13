"""Build and package only the public runtime and documentation."""
from pathlib import Path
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


def main():
    subprocess.run(["cmd.exe", "/d", "/c", "build.cmd"], cwd=ROOT, check=True)
    release = ROOT / "dist" / "Palmshift-1.4.0-rc.1-win64.zip"
    release.parent.mkdir(exist_ok=True)
    temp = release.with_suffix(".tmp")
    with zipfile.ZipFile(temp, "w", zipfile.ZIP_DEFLATED) as archive:
        for name in FILES:
            archive.write(ROOT / name, name.removeprefix("build/"))
    with zipfile.ZipFile(temp) as archive:
        if archive.testzip() is not None:
            raise ValueError("Invalid archive")
    temp.replace(release)
    print(hashlib.sha256(release.read_bytes()).hexdigest(), release.name)


if __name__ == "__main__":
    main()
