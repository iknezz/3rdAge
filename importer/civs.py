import sys

import units

TECH_SOURCES = ["data/techtreey.xml", "data/techtreex.xml", "data/techtree.xml"]
DEFAULT_CIVS = ["British", "French", "Spanish", "Dutch", "Portuguese", "Germans", "Russians", "Ottomans"]
TECH_NAMES = {"Germans": "Age0German", "Russians": "Age0Russian", "Ottomans": "Age0Ottoman"}
SPECIAL_BUILDINGS = ["AbstractWall", "VictoryPointBuilding"]
WATER_BUILDINGS = ["Dock"]
SKIPPED_UNITS = ["Sheep", "xpSpy", "xpPetard"]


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
    for tech in tree:
        if tech.get("name", "") != tech_name(civ):
            continue
        found = []
        effects = tech.find("Effects")
        for effect in list(effects) if effects is not None else []:
            if effect.get("subtype") != "Enable":
                continue
            target = effect.find("Target")
            if target is not None and target.get("type") == "ProtoUnit" and (target.text or "").strip():
                found.append(target.text.strip())
        return found
    return []


def civ_content(catalog, civs):
    result = {}
    for civ in civs:
        buildings = []
        trainable = []
        for name in enabled_protos(catalog.sources, civ):
            element = catalog.units.get(name.lower())
            if element is None:
                continue
            types = unit_types(element)
            entry = {"name": element.get("name", name), "age": allowed_age(element)}
            if "Building" in types:
                if any(kind in types for kind in SPECIAL_BUILDINGS):
                    continue
                if entry["name"] in WATER_BUILDINGS:
                    entry["water"] = True
                buildings.append(entry)
            else:
                if "Ship" in types:
                    entry["naval"] = True
                trainable.append(entry)
        buildings.sort(key=lambda item: (item["age"], item["name"]))
        trainable.sort(key=lambda item: (item["age"], item["name"]))
        result[civ.lower()] = {"buildings": buildings, "units": trainable}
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
