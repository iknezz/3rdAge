import json
import logging
import sys

import units

log = logging.getLogger("import")

TECH_SOURCES = ["data/techtreey.xml.xmb", "data/techtreex.xml.xmb", "data/techtree.xml.xmb",
                "data/techtreey.xml", "data/techtreex.xml", "data/techtree.xml"]
CIV_SOURCES = units.CIV_SOURCES
AGE_TECHS = {"colonialize": 1, "fortressize": 2, "industrialize": 3, "imperialize": 4}
AGE_KEYS = {"age0": 0, "age1": 1, "age2": 2, "age3": 3, "age4": 4}
DROPPED_EFFECTS = {"textoutput"}
TECHS_FILE = "techs.json"
TECHS_FORMAT = 1


def find(element, tag):
    if element is None:
        return None
    tag = tag.lower()
    for child in element:
        if child.tag.lower() == tag:
            return child
    return None


def find_all(element, tag):
    if element is None:
        return []
    tag = tag.lower()
    return [child for child in element if child.tag.lower() == tag]


def attr(element, name, default=None):
    name = name.lower()
    for key, value in element.attrib.items():
        if key.lower() == name:
            return value
    return default


def number(value, default=0.0):
    try:
        return float(value)
    except (TypeError, ValueError):
        return default


class TechTree:
    def __init__(self, sources):
        root, self.label = sources.first_xml(TECH_SOURCES)
        self.techs = {}
        for tech in root:
            if tech.tag.lower() == "tech" and tech.get("name"):
                self.techs[tech.get("name").lower()] = tech

    def get(self, name):
        return self.techs.get((name or "").strip().lower())

    @staticmethod
    def effects(tech):
        return find_all(find(tech, "effects"), "effect")

    @staticmethod
    def prereqs(tech):
        return [units.text(entry) for entry in find_all(find(tech, "prereqs"), "techstatus")
                if (attr(entry, "status", "") or "").lower() == "active" and units.text(entry)]

    def linked(self, tech):
        names = list(self.prereqs(tech))
        for effect in self.effects(tech):
            if (attr(effect, "type", "") or "").lower() == "techstatus" and units.text(effect):
                names.append(units.text(effect))
        return names


START_RESOURCES = {"Food": "food", "Wood": "wood", "Gold": "gold"}


def proto_name(catalog, name):
    element = catalog.units.get((name or "").lower())
    return element.get("name", name) if element is not None else name


def civ_rules(sources):
    for relative in CIV_SOURCES:
        root, _ = sources.xml(relative)
        if root is None:
            continue
        result = {}
        for civ in root.iter():
            if civ.tag.lower() != "civ":
                continue
            name = units.text(find(civ, "name"))
            if not name:
                continue
            ages = {}
            for entry in find_all(civ, "agetech"):
                age = AGE_KEYS.get(units.text(find(entry, "age")).lower())
                tech = units.text(find(entry, "tech"))
                if age is not None and tech:
                    ages[age] = tech
            batches = []
            for entry in find_all(civ, "blocktrain"):
                count = int(number(units.text(find(entry, "count")), 1))
                building = units.text(find(entry, "building"))
                unit = units.text(find(entry, "unit"))
                if building and unit and count > 1:
                    batches.append({"building": building, "unit": unit, "count": count})
            result[name.lower()] = {
                "age_techs": [ages[age] for age in sorted(ages)],
                "blocktrain": batches,
                "starting_units": [units.text(entry) for entry in find_all(civ, "startingunit")],
                "town_starting_units": [units.text(entry) for entry in find_all(civ, "townstartingunit")],
                "building_efficiency": number(units.text(find(civ, "buildingefficiency")), 0.0),
                "resources": {kind: number(units.text(find(civ, tag)), 0.0) for kind, tag in START_RESOURCES.items() if find(civ, tag) is not None},
                "unit_regen": [{"type": units.text(find(entry, "unittype")), "rate": number(units.text(find(entry, "rate")), 0.0),
                                "idle": number(units.text(find(entry, "idletimeout")), 0.0)} for entry in find_all(civ, "unitregen")],
            }
        return result
    return {}


def building_techs(catalog, names):
    found = []
    for name in names:
        element = catalog.units.get(name.lower())
        if element is None:
            continue
        for child in element:
            if child.tag.lower() == "tech" and units.text(child):
                found.append(units.text(child))
    return found


def reachable(tree, roots):
    seen = {}
    pending = list(roots)
    while pending:
        name = pending.pop()
        tech = tree.get(name)
        if tech is None or tech.get("name").lower() in seen:
            continue
        seen[tech.get("name").lower()] = tech
        pending.extend(tree.linked(tech))
    return seen


def export_effect(effect, strings):
    kind = attr(effect, "type", "") or ""
    if kind.lower() in DROPPED_EFFECTS:
        return None
    result = {"type": kind}
    for key, value in effect.attrib.items():
        if key.lower() != "type":
            result[key.lower()] = value
    if "amount" in result:
        result["amount"] = number(result["amount"])
    target = find(effect, "target")
    if target is not None:
        result["target_type"] = attr(target, "type", "") or ""
        result["target"] = units.text(target)
    elif units.text(effect):
        result["target"] = units.text(effect)
    if kind.lower() == "setname":
        result["name"] = strings.get(result.get("newname", "")) or ""
    return result


def export_tech(tree, tech, strings, icon):
    prereqs = tree.prereqs(tech)
    age = max([AGE_TECHS.get(name.lower(), 0) for name in prereqs] or [0])
    cost = {}
    for entry in find_all(tech, "cost"):
        resource = attr(entry, "resourcetype", "")
        if resource:
            cost[resource] = number(units.text(entry))
    effects = [result for result in (export_effect(effect, strings) for effect in tree.effects(tech)) if result]
    return {
        "name": tech.get("name"),
        "display_name": strings.get(units.text(find(tech, "displaynameid"))) or tech.get("name"),
        "rollover": strings.get(units.text(find(tech, "rollovertextid"))) or "",
        "status": (units.text(find(tech, "status")) or "unobtainable").lower(),
        "flags": [units.text(flag) for flag in find_all(tech, "flag")],
        "points": number(units.text(find(tech, "researchpoints"))),
        "cost": cost,
        "prereqs": [name for name in prereqs if name.lower() not in AGE_TECHS],
        "age_prereqs": [name for name in prereqs if name.lower() in AGE_TECHS],
        "age": age,
        "icon": icon(units.text(find(tech, "icon"))),
        "effects": effects,
    }


def collect(catalog, civ_section, rules, extra_roots=()):
    tree = TechTree(catalog.sources)
    roots = list(AGE_TECHS) + list(extra_roots)
    building_names = set()
    for civ, entry in civ_section.items():
        roots.extend(rules.get(civ, {}).get("age_techs", []))
        for item in entry.get("buildings", []):
            building_names.add(item["name"])
    roots.extend(building_techs(catalog, sorted(building_names)))
    return tree, reachable(tree, roots)


def build(catalog, civ_section, icon, extra_roots=()):
    rules = civ_rules(catalog.sources)
    tree, chosen = collect(catalog, civ_section, rules, extra_roots)
    strings = catalog.strings()
    exported = {}
    for key in sorted(chosen):
        tech = chosen[key]
        exported[tech.get("name")] = export_tech(tree, tech, strings, icon)
    civs = {}
    for civ in civ_section:
        rule = rules.get(civ, {})
        civs[civ] = {key: rule.get(key) for key in ("age_techs", "blocktrain", "starting_units", "town_starting_units", "building_efficiency", "resources", "unit_regen")
                     if rule.get(key) is not None}
        for key in ("starting_units", "town_starting_units"):
            if key in civs[civ]:
                civs[civ][key] = [proto_name(catalog, name) for name in civs[civ][key]]
    log.info("techs    %d techs from %s for %d civs", len(exported), tree.label, len(civs))
    return {"format": TECHS_FORMAT, "source": tree.label, "techs": exported, "civs": civs}


def main(argv):
    import civs
    from bar import ArchiveSet
    from locate import find_install
    root = find_install(None)
    with ArchiveSet(root) as archives:
        catalog = units.Catalog(units.Sources(root, archives))
        section = civs.civ_content(catalog, argv or civs.DEFAULT_CIVS)
        result = build(catalog, section, lambda path: path or None)
    for civ, entry in result["civs"].items():
        print(civ, json.dumps(entry))
    print(len(result["techs"]), "techs")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
