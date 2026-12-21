import os
import re
import sys
from pathlib import Path

FROZEN = bool(getattr(sys, "frozen", False))
HOME = Path(sys.executable).resolve().parent if FROZEN else Path(__file__).resolve().parent.parent
BUNDLE = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent))
WORK = Path(os.environ.get("LOCALAPPDATA") or Path.home() / "AppData" / "Local") / "3rdAge" / "importer"

REGISTRY_PRODUCTS = {
    "base": "Age of Empires 3",
    "warchiefs": "Age of Empires 3 Expansion Pack",
    "asian_dynasties": "Age of Empires 3 Expansion Pack 2",
}

REGISTRY_ROOTS = [
    r"SOFTWARE\WOW6432Node\Microsoft\Microsoft Games",
    r"SOFTWARE\Microsoft\Microsoft Games",
]

STEAM_GAME_DIRS = [
    "steamapps/common/Age Of Empires 3/bin",
    "steamapps/common/Age Of Empires 3",
]

DE_STEAM_DIRS = ["steamapps/common/AoE3DE"]
DE_MARKERS = ["Game/Art/ArtUnits.bar", "Game/Art/ArtBuildings.bar"]
DE_GAME_FOLDER = "Game"

CONTENT_MARKERS = {
    "base": ["age3.exe", "DataP.bar", "data/Data.bar"],
    "warchiefs": ["age3x.exe", "DataPX.bar", "data/Data2.bar"],
    "asian_dynasties": ["age3y.exe", "DataPY.bar", "data/Data3.bar"],
}


def is_install(path):
    path = Path(path)
    has_exe = any((path / exe).is_file() for exe in ("age3.exe", "age3x.exe", "age3y.exe"))
    has_art = (path / "art").is_dir() and any((path / "art").glob("*.bar"))
    return has_exe and has_art


def _read_registry_value(hive, key, name):
    try:
        import winreg
    except ImportError:
        return None
    for view in (winreg.KEY_WOW64_32KEY, winreg.KEY_WOW64_64KEY):
        try:
            with winreg.OpenKey(hive, key, 0, winreg.KEY_READ | view) as handle:
                return winreg.QueryValueEx(handle, name)[0]
        except OSError:
            continue
    return None


def registry_info():
    try:
        import winreg
    except ImportError:
        return {}
    info = {}
    for product, product_key in REGISTRY_PRODUCTS.items():
        for root in REGISTRY_ROOTS:
            key = rf"{root}\{product_key}\1.0"
            setup_path = _read_registry_value(winreg.HKEY_LOCAL_MACHINE, key, "SetupPath")
            if setup_path:
                info[product] = {
                    "setup_path": setup_path,
                    "version": _read_registry_value(winreg.HKEY_LOCAL_MACHINE, key, "version"),
                    "lang_id": _read_registry_value(winreg.HKEY_LOCAL_MACHINE, key, "LangID"),
                }
                break
    return info


def registry_candidates():
    return [Path(entry["setup_path"]) for entry in registry_info().values()]


def steam_libraries():
    roots = []
    try:
        import winreg
        steam = _read_registry_value(winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam", "SteamPath")
        if steam:
            roots.append(Path(steam))
    except ImportError:
        pass
    roots += [Path(r"C:\Program Files (x86)\Steam"), Path(r"C:\Program Files\Steam")]
    libraries = []
    for root in roots:
        if root not in libraries:
            libraries.append(root)
        vdf = root / "steamapps" / "libraryfolders.vdf"
        if vdf.is_file():
            for match in re.finditer(r'"path"\s+"([^"]+)"', vdf.read_text(encoding="utf-8", errors="replace")):
                library = Path(match.group(1).replace("\\\\", "\\"))
                if library not in libraries:
                    libraries.append(library)
    return libraries


def steam_candidates():
    return [library / sub for library in steam_libraries() for sub in STEAM_GAME_DIRS]


def ancestor_candidates():
    return list(Path(sys.executable if FROZEN else __file__).resolve().parents)


def find_install(explicit=None):
    if explicit:
        path = Path(explicit)
        return path.resolve() if is_install(path) else None
    candidates = []
    if os.environ.get("AOE3_DIR"):
        candidates.append(Path(os.environ["AOE3_DIR"]))
    candidates += registry_candidates() + steam_candidates() + ancestor_candidates()
    for candidate in candidates:
        if is_install(candidate):
            return candidate.resolve()
    return None


def is_de_install(path):
    path = Path(path)
    return all((path / marker).is_file() for marker in DE_MARKERS)


def find_de_install(explicit=None):
    if explicit:
        path = Path(explicit)
        for candidate in (path, path.parent):
            if is_de_install(candidate):
                return candidate.resolve()
        return None
    candidates = []
    if os.environ.get("AOE3DE_DIR"):
        candidates.append(Path(os.environ["AOE3DE_DIR"]))
    candidates += [library / sub for library in steam_libraries() for sub in DE_STEAM_DIRS]
    for candidate in candidates:
        if is_de_install(candidate):
            return candidate.resolve()
    return None


def de_game_folder(root):
    return Path(root) / DE_GAME_FOLDER


def detect_content(root):
    root = Path(root)
    content = {}
    for product, markers in CONTENT_MARKERS.items():
        found = {marker: (root / marker).is_file() for marker in markers}
        content[product] = {"installed": all(found.values()), "markers": found}
    return content


def main(argv):
    root = find_install(argv[1] if len(argv) > 1 else None)
    if root is None:
        print("AoE3 install not found. Pass the folder that contains age3.exe.", file=sys.stderr)
        return 1
    print(root)
    for product, entry in detect_content(root).items():
        print(f"  {product}: {'yes' if entry['installed'] else 'no'}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
