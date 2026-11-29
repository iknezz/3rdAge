import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
FROZEN = bool(getattr(sys, "frozen", False))
BUNDLED = Path(getattr(sys, "_MEIPASS", HERE)) / "granny" / "grn_helper.exe"
SOURCE = HERE / "grn_helper.c"
OUT_DIR = HERE.parent / "out" / "granny"
EXE = OUT_DIR / "grn_helper.exe"
VSWHERE = Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")) / "Microsoft Visual Studio" / "Installer" / "vswhere.exe"
FALLBACK_ROOTS = [
    Path(r"C:\Program Files (x86)\Microsoft Visual Studio"),
    Path(r"C:\Program Files\Microsoft Visual Studio"),
]


def find_vcvars32():
    if VSWHERE.is_file():
        result = subprocess.run(
            [str(VSWHERE), "-latest", "-products", "*", "-requires",
             "Microsoft.VisualStudio.Component.VC.Tools.x86.x64", "-property", "installationPath"],
            capture_output=True, text=True,
        )
        for line in result.stdout.splitlines():
            candidate = Path(line.strip()) / "VC" / "Auxiliary" / "Build" / "vcvars32.bat"
            if candidate.is_file():
                return candidate
    for root in FALLBACK_ROOTS:
        for candidate in sorted(root.glob("*/*/VC/Auxiliary/Build/vcvars32.bat"), reverse=True):
            return candidate
    return None


def is_current():
    return EXE.is_file() and EXE.stat().st_mtime >= SOURCE.stat().st_mtime


def build(force=False, quiet=False):
    if FROZEN:
        if BUNDLED.is_file():
            return BUNDLED
        raise RuntimeError(f"the bundled Granny helper is missing: {BUNDLED}")
    if not force and is_current():
        return EXE
    vcvars = find_vcvars32()
    if vcvars is None:
        raise RuntimeError(
            "No Visual Studio C++ build tools found. Install 'Build Tools for Visual Studio' with the "
            "'Desktop development with C++' workload, or provide importer/out/granny/grn_helper.exe."
        )
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    command = (
        f'call "{vcvars}" >nul && cl /nologo /O2 /W3 /MT /EHa /D_CRT_SECURE_NO_WARNINGS '
        f'"{SOURCE}" /Fo"{OUT_DIR}\\\\" /Fe"{EXE}" /link /MACHINE:X86'
    )
    result = subprocess.run(f'cmd /d /s /c "{command}"', capture_output=True, text=True)
    if result.returncode != 0 or not EXE.is_file():
        raise RuntimeError(f"helper build failed:\n{result.stdout}\n{result.stderr}")
    if not quiet:
        print(result.stdout.strip() or f"built {EXE}")
    return EXE


def main(argv):
    try:
        path = build(force="--force" in argv)
    except RuntimeError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    print(path)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
