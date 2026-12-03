import sys

import techs
import units

TECH_SOURCES = techs.TECH_SOURCES
DEFAULT_CIVS = ["British", "French", "Spanish", "Dutch", "Portuguese", "Germans", "Russians", "Ottomans",
                "XPIroquois", "XPSioux", "XPAztec", "Japanese", "Chinese", "Indians"]
TECH_NAMES = {"Japanese": "YPAge0Japanese", "Chinese": "YPAge0Chinese", "Indians": "YPAge0Indians", "Germans": "Age0German", "Russians": "Age0Russian", "Ottomans": "Age0Ottoman"}
SPECIAL_BUILDINGS = ["AbstractWall", "VictoryPointBuilding"]
WALL_TYPE = "AbstractWall"
MAX_CHAIN = 40
CHAIN_DEPTH = 12
WALL_ENTRY = "WallStraight5"
WATER_BUILDINGS = ["Dock"]
DOCK_TYPE = "AbstractDock"
SKIPPED_UNITS = ["Sheep", "xpPetard"]


def tech_name(civ):
    return TECH_NAMES.get(civ, "Age0" + civ)


def unit_types(element):
    return [(child.text or "").strip() for child in element if child.tag.lower() == "unittype"]


def allowed_age(element):
    for child in element:
        if child.tag.lower() == "allowedage":
            try:
                return int(float((child.text or "0").strip()))
            except ValueError:
                return 0
    return 0


def enabled_protos(sources, civ):
    tree, _ = sources.first_xml(TECH_SOURCES)
    by_name = {tech.get("name", "").lower(): tech for tech in tree}
    found = []
    pending = [tech_name(civ).lower()]
    visited = set()
    while pending and len(visited) < MAX_CHAIN:
        name = pending.pop(0)
        tech = by_name.get(name)
        if tech is None or name in visited:
            continue
        visited.add(name)
        for effect in techs.find_all(techs.find(tech, "effects"), "effect"):
            kind = techs.attr(effect, "type")
            if kind == "TechStatus" and (techs.attr(effect, "status") or "").lower() == "active" and (effect.text or "").strip():
                if name == tech_name(civ).lower() or len(visited) < CHAIN_DEPTH:
                    pending.append(effect.text.strip().lower())
                continue
            if techs.attr(effect, "subtype") != "Enable":
                continue
            target = techs.find(effect, "target")
            if target is not None and techs.attr(target, "type") == "ProtoUnit" and (target.text or "").strip() and target.text.strip() not in found:
                found.append(target.text.strip())
    return found


def civ_content(catalog, civs):
    result = {}
    for civ in civs:
        buildings = []
        trainable = []
        walls = []
        for name in enabled_protos(catalog.sources, civ):
            element = catalog.units.get(name.lower())
            if element is None:
                continue
            types = unit_types(element)
            entry = {"name": element.get("name", name), "age": allowed_age(element)}
            if "Building" in types:
                if WALL_TYPE in types:
                    walls.append(entry["name"])
                    if entry["name"] != WALL_ENTRY:
                        continue
                    entry["wall"] = True
                elif any(kind in types for kind in SPECIAL_BUILDINGS):
                    continue
                if entry["name"] in WATER_BUILDINGS or DOCK_TYPE in types:
                    entry["water"] = True
                buildings.append(entry)
            else:
                if "Ship" in types:
                    entry["naval"] = True
                trainable.append(entry)
        buildings.sort(key=lambda item: (item["age"], item["name"]))
        trainable.sort(key=lambda item: (item["age"], item["name"]))
        result[civ.lower()] = {"buildings": buildings, "units": trainable, "walls": walls}
    return result


def main(argv):
    from bar import ArchiveSet
    from locate import find_install
    root = find_install(None)
    with ArchiveSet(root) as archives:
        catalog = units.Catalog(units.Sources(root, archives))
        content = civ_content(catalog, argv or DEFAULT_CIVS)
    for civ, entry in content.items():
        print(civ)
        print("  buildings:", ", ".join(f"{item['name']} ({item['age']})" for item in entry["buildings"]))
        print("  units:    ", ", ".join(f"{item['name']} ({item['age']})" for item in entry["units"]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
