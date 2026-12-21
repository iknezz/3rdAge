import argparse
import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
GAME = REPO / "game"
IMPORTER = REPO / "importer"
BUILD = REPO / "build"
GODOT = os.environ.get("GODOT_CONSOLE", r"D:\Godot\Godot_v4.7.2-stable_win64_console.exe")
PRESET = "Windows Desktop"
IMPORTER_NAME = "3rdAge Importer"
HELPER = IMPORTER / "out" / "granny" / "grn_helper.exe"
PALETTE = REPO / "World Generator" / "palette.json"
EXTRAS = ["legaldisclaimer.txt", "LICENSE"]
README = """3rdAge {version} - standalone Windows build
==========================================

3rdAge is a free fan game that plays Age of Empires III in first, third person and
RTS view. This package contains no Age of Empires III files: it reads them from your
own installed copy and converts them into a cache on your PC.

You need
--------
- Age of Empires III: Complete Collection (legacy edition), installed.
- Optional: Age of Empires III: Definitive Edition, installed, for its unit and
  building models (everything else still comes from the legacy edition).
- Windows 10 or 11, 64-bit.

Start
-----
1. Extract this folder anywhere.
2. Start 3rdAge.exe. The first time it shows the setup: the Age of Empires III
   install it found (and the Definitive Edition, if you have it), and the choice
   of Legacy or Definitive Edition unit and building models. Press "Build the
   asset cache". The importer opens in its own window and converts everything.
   The first run takes a few minutes; the menu opens by itself when it is done.
   Switch models later under Options > Game data. You can also run
   Importer\\{importer}.exe yourself (--models de for the DE models).
3. Play.

Windows may warn that the program is from an unknown publisher (the files are not
signed): choose "More info" and "Run anyway".

Updating
--------
Extract the new version over this folder. When the release notes say new data is
needed, run Importer\\{importer}.exe again (only the new parts are converted).

Where things are kept
---------------------
- Asset cache, settings and your Home City: %APPDATA%\\Godot\\app_userdata\\3rdAge
- Importer work files (safe to delete): %LOCALAPPDATA%\\3rdAge\\importer

Source code, controls and help: https://github.com/iknezz/3rdAge

Legal
-----
{legal}
"""


def version() -> str:
    match = re.search(r'config/version="([^"]+)"', (GAME / "project.godot").read_text(encoding="utf-8"))
    return match.group(1) if match else "dev"


def run(command, **kwargs):
    print(">", " ".join(str(part) for part in command), flush=True)
    subprocess.run([str(part) for part in command], check=True, **kwargs)


def export_game(target: Path) -> None:
    target.mkdir(parents=True, exist_ok=True)
    run([GODOT, "--headless", "--path", GAME, "--import"])
    run([GODOT, "--headless", "--path", GAME, "--export-release", PRESET, target / "3rdAge.exe"])


def build_helper() -> None:
    sys.path.insert(0, str(IMPORTER))
    from granny import build
    build.build(quiet=True)
    if not HELPER.is_file():
        raise SystemExit(f"the Granny helper was not built: {HELPER}")


def build_importer(work: Path) -> Path:
    dist = work / "dist"
    run([sys.executable, "-m", "PyInstaller", "--noconfirm", "--clean", "--onedir", "--console",
         "--name", IMPORTER_NAME, "--distpath", dist, "--workpath", work / "work", "--specpath", work,
         "--paths", IMPORTER, "--hidden-import", "granny.build",
         "--add-data", f"{HELPER};granny", "--add-data", f"{PALETTE};World Generator",
         IMPORTER / "main.py"])
    return dist / IMPORTER_NAME


def assemble(target: Path, importer: Path, number: str) -> None:
    shutil.copytree(importer, target / "Importer", dirs_exist_ok=True)
    for name in EXTRAS:
        shutil.copy2(REPO / name, target / name)
    legal = (REPO / "legaldisclaimer.txt").read_text(encoding="utf-8").strip()
    (target / "README.txt").write_text(README.format(version=number, importer=IMPORTER_NAME, legal=legal), encoding="utf-8")


def archive(target: Path, number: str) -> Path:
    zip_path = BUILD / f"3rdAge-v{number}-windows.zip"
    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as bundle:
        for path in sorted(target.rglob("*")):
            if path.is_file():
                bundle.write(path, Path(target.name) / path.relative_to(target))
    return zip_path


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(prog="package_release.py", description="Build the standalone Windows package of 3rdAge.")
    parser.add_argument("--skip-game", action="store_true")
    parser.add_argument("--skip-importer", action="store_true")
    args = parser.parse_args(argv)
    number = version()
    target = BUILD / "3rdAge"
    work = BUILD / "importer_build"
    if not args.skip_game:
        export_game(target)
    importer = work / "dist" / IMPORTER_NAME
    if not args.skip_importer:
        build_helper()
        importer = build_importer(work)
    assemble(target, importer, number)
    zip_path = archive(target, number)
    print(f"package: {zip_path} ({zip_path.stat().st_size / 1048576:.1f} MB)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
