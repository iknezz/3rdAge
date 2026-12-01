import logging

import xmb

log = logging.getLogger("import")

LIGHTSET_FOLDER = "art/lightsets/"
LIGHTSET_SUFFIX = ".lgt.xmb"
LIGHTSETS_FILE = "lightsets.json"


def _value(text):
    parts = (text or "").split()
    if not parts:
        return ""
    try:
        numbers = [float(part) for part in parts]
    except ValueError:
        return " ".join(parts)
    return numbers[0] if len(numbers) == 1 else numbers


def read(archive_set):
    sets = {}
    for entry in archive_set.files.values():
        path = entry.path.replace("\\", "/")
        lowered = path.lower()
        if not lowered.startswith(LIGHTSET_FOLDER) or not lowered.endswith(LIGHTSET_SUFFIX):
            continue
        name = path.rsplit("/", 1)[-1][:-len(LIGHTSET_SUFFIX)]
        try:
            root = xmb.decode(entry.read()).root
        except (xmb.XmbError, OSError) as error:
            log.warning("lighting set %s unreadable: %s", path, error)
            continue
        values = {child.tag.lower(): _value(child.text) for child in root}
        values["name"] = name
        sets[name.lower()] = values
    log.info("lighting %d sets", len(sets))
    return {"source": LIGHTSET_FOLDER, "sets": dict(sorted(sets.items()))}
