import logging
import xml.etree.ElementTree as ET
from pathlib import Path

log = logging.getLogger("import")

FOLDERS = ["AI3", "AI2", "AI"]
PATTERN = "*.personality"


def _text(element, tag):
    tag = tag.lower()
    for child in element:
        if child.tag.lower() == tag:
            return (child.text or "").strip()
    return ""


def read(root, strings):
    result = {}
    seen = set()
    for folder in FOLDERS:
        directory = Path(root, folder)
        if not directory.is_dir():
            continue
        for path in sorted(directory.glob(PATTERN), key=lambda item: item.name.lower()):
            if path.stem.lower() in seen:
                continue
            seen.add(path.stem.lower())
            try:
                element = ET.fromstring(path.read_text(encoding="utf-8", errors="replace"))
            except ET.ParseError as error:
                log.warning("personality %s skipped: %s", path.name, error)
                continue
            civ = _text(element, "forcedciv")
            if not civ:
                continue
            name = strings.get(_text(element, "nameID")) or path.stem.capitalize()
            result.setdefault(civ.lower(), []).append({
                "name": name,
                "file": f"{folder}/{path.name}",
                "tooltip": strings.get(_text(element, "tooltipID"), ""),
                "icon": _text(element, "icon").replace("\\\\", "/").replace("\\", "/"),
                "chatset": _text(element, "chatset"),
            })
    return dict(sorted(result.items()))
