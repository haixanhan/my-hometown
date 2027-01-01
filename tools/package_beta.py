"""Package and sign a tested Windows Closed Beta export on the publisher PC."""
import argparse
import re
import subprocess
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]


def package(folder):
    menu = (ROOT / "scripts/main_menu.gd").read_text(encoding="utf-8")
    number = int(re.search(r'BẢN THỬ · D(\d+)', menu)[1])
    version = f"D{number}"
    name = f"PhoNhaMinh-{version}-Windows.zip"
    guide = (ROOT / "docs/ui/D10_README.txt").read_text(encoding="utf-8")
    guide = guide.replace("D10", version).replace("  /  30.12.2026", "")
    path = folder / name
    with ZipFile(path, "x", ZIP_DEFLATED) as z:
        for file in ("PhoNhaMinh.exe", "PhoNhaMinh.pck"):
            z.write(folder / file, file)
        z.writestr("DOC-TRUOC.txt", guide)
    with ZipFile(path) as z:
        if z.testzip() is not None:
            raise ValueError("ZIP validation failed")
    subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "RemoteSigned",
                    "-File", str(ROOT / "launcher/build.ps1"),
                    "-CatalogOnly", "-Zip", str(path), "-Sequence", str(number),
                    "-Version", version, "-Tag", version.lower() + "-beta"], check=True)
    (folder / "channel.json").write_bytes((ROOT / "build/GocChoi/channel.json").read_bytes())
    print(path, path.stat().st_size)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    package(parser.parse_args().folder.resolve(strict=True))
