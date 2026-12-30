"""Package the tested Windows candidate and a separate offline observer kit."""
from hashlib import sha256
from pathlib import Path
import argparse
import re
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
UI = DOCS / "ui"


def digest(path):
    with path.open("rb") as source:
        h = sha256()
        for block in iter(lambda: source.read(1024 * 1024), b""):
            h.update(block)
        return h.hexdigest()


def package(path, files):
    with ZipFile(path, "x", compression=ZIP_DEFLATED) as archive:
        for name, source in files.items():
            archive.write(source, name)
    with ZipFile(path) as archive:
        if set(archive.namelist()) != set(files) or archive.testzip() is not None:
            raise ValueError(f"Invalid archive: {path}")
    print(path.name, digest(path))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    folder = parser.parse_args().directory.resolve(strict=True)
    pck = folder / "PhoNhaMinh.pck"
    exe = folder / "PhoNhaMinh.exe"
    key = digest(pck).upper()
    survey = (UI / "closed_beta.js").read_text(encoding="utf-8")
    if f'const build = "{key}"' not in survey:
        parser.error("Survey and PCK differ. Verify this candidate and update the survey build ID.")
    observer = {f"ui/{name}": UI / name for name in
                ("closed_beta.html", "closed_beta.js", "journal_ab.html")}
    observer["HUONG-DAN.txt"] = UI / "D10_FACILITATOR.txt"
    journal = (UI / "journal_ab.html").read_text(encoding="utf-8")
    for image in re.findall(r"\.\./(screenshots/[\w/-]+\.png)", journal):
        observer[image] = DOCS / image
    player = {exe.name: exe, pck.name: pck, "DOC-TRUOC.txt": UI / "D10_README.txt"}
    for file in [*player.values(), *observer.values()]:
        if not file.is_file():
            parser.error(f"Missing file {file}")
    for file in (pck, exe):
        print(file.name, digest(file))
    package(folder / "PhoNhaMinh-D10-Windows.zip", player)
    package(folder / "PhoNhaMinh-D10-Observer.zip", observer)


if __name__ == "__main__":
    main()
