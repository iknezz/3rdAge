import json
import logging
import re
import sys

import units

log = logging.getLogger("import")

TECH_SOURCES = ["data/techtreey.xml.xmb", "data/techtreex.xml.xmb", "data/techtree.xml.xmb",
                "data/techtreey.xml", "data/techtreex.xml", "data/techtree.xml"]
CIV_SOURCES = units.CIV_SOURCES
AGE_TECHS = {"colonialize": 1, "fortressize": 2, "industrialize": 3, "imperialize": 4}
AGE_KEYS = {"age0": 0, "age1": 1, "age2": 2, "age3": 3, "age4": 4}
DROPPED_EFFECTS = {"textoutput"}
LINKING_EFFECTS = {"techstatus", "setonbuildingdeathtech"}
TECHS_FILE = "techs.json"
TECHS_FORMAT = 2
COMMAND_SOURCES = ["data/protounitcommands.xml.xmb", "data/protounitcommands.xml"]
ABILITY_SOURCES = ["data/abilities/abilities.xml.xmb", "data/abilities/abilities.xml"]
POWER_SOURCES = ["data/abilities/powers.xml.xmb", "data/abilities/powers.xml"]
TACTIC_COMMAND = re.compile(r'unitSetTactic\("([^"]+)"\)')
WONDER_PREFIX = "ypwonder"
WONDER_CULTURES = {"c": "chinese", "i": "indian", "j": "japanese"}
POWER_TEXT = {"displaynameid", "rolloverid", "icon", "minimapeventtime", "effect", "placement", "soundset", "startsoundset"}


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
            if (attr(effect, "type", "") or "").lower() in LINKING_EFFECTS and units.text(effect):
                names.append(units.text(effect))
            if attr(effect, "tech", ""):
                names.append(attr(effect, "tech", ""))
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
            armies = []
            for entry in find_all(civ, "multipleblocktrain"):
                members = [units.text(unit) for unit in find_all(find(entry, "units"), "unit")]
                counts = [int(number(units.text(count), 1)) for count in find_all(find(entry, "unitcounts"), "count")]
                building = units.text(find(entry, "building"))
                army = units.text(find(entry, "multipleblockunit"))
                if building and army and members:
                    armies.append({"building": building, "army": army,
                                   "units": [[member, counts[index] if index < len(counts) else 1] for index, member in enumerate(members)]})
            result[name.lower()] = {
                "name": name,
                "main": units.text(find(civ, "main")) == "1",
                "display_id": units.text(find(civ, "displaynameid")),
                "portrait": units.text(find(civ, "portrait")),
                "culture": units.text(find(civ, "culture")),
                "armies": armies,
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


def subcivs(catalog):
    found = set()
    for element in catalog.units.values():
        sub = find(element, "subciv")
        if sub is not None and units.text(sub):
            found.add(units.text(sub).lower())
    return found


def native_civs(catalog, rules, civ_section, strings, icon):
    tribes = subcivs(catalog)
    natives = {}
    for key, rule in rules.items():
        if rule["main"] or key in civ_section or key not in tribes or not rule["age_techs"]:
            continue
        natives[rule["name"]] = {"age_tech": rule["age_techs"][0], "display_name": strings.get(rule["display_id"]) or rule["name"],
                                 "culture": rule["culture"], "portrait": icon(rule["portrait"])}
    return natives


def army_units(catalog):
    names = []
    for rule in civ_rules(catalog.sources).values():
        for army in rule.get("armies", []):
            for name in [army["army"]] + [member for member, _ in army["units"]]:
                if name and name not in names:
                    names.append(name)
    return names


def alliance_units(catalog):
    tree = TechTree(catalog.sources)
    tribes = subcivs(catalog)
    found = []
    for key, rule in civ_rules(catalog.sources).items():
        if rule["main"] or key not in tribes or not rule["age_techs"]:
            continue
        tech = tree.get(rule["age_techs"][0])
        for effect in tree.effects(tech) if tech is not None else []:
            target = find(effect, "target")
            if (attr(effect, "subtype", "") or "").lower() == "enable" and target is not None and (attr(target, "type", "") or "").lower() == "protounit":
                name = units.text(target)
                if name and name not in found:
                    found.append(name)
    return found


def wonder_techs(civ_section, chosen):
    names = [tech.get("name") for tech in chosen.values() if tech.get("name").lower().startswith(WONDER_PREFIX)]
    found = {}
    for entry in civ_section.values():
        for item in entry.get("buildings", []):
            building = item["name"]
            lowered = building.lower()
            if not (lowered.startswith("ypw") and len(lowered) > 5 and lowered[-1].isdigit() and lowered[3] in WONDER_CULTURES):
                continue
            prefix = WONDER_PREFIX + WONDER_CULTURES[lowered[3]]
            stem = lowered[4:-1]
            best = None
            for name in names:
                key = name.lower()
                if not key.startswith(prefix) or key[-1] != lowered[-1]:
                    continue
                middle = key[len(prefix):-1]
                if middle and (stem.startswith(middle) or middle.startswith(stem)) and (best is None or len(middle) > len(best[0])):
                    best = (middle, name)
            if best:
                found[building] = best[1]
    return found


def art_path(path):
    path = (path or "").strip().replace("/", "\\")
    return path[4:] if path.lower().startswith("art\\") else path


def referenced_commands(catalog, civ_section):
    referenced = set()
    for entry in civ_section.values():
        for item in entry.get("buildings", []) + entry.get("units", []):
            element = catalog.units.get(item["name"].lower())
            if element is None:
                continue
            for command in find_all(element, "command"):
                if units.text(command):
                    referenced.add(units.text(command))
            tactics_name = units.text(find(element, "tactics"))
            if not tactics_name:
                continue
            root, _ = catalog.sources.xml(units.TACTICS_FOLDER + tactics_name + ".xmb")
            for tactic in find_all(root, "tactic"):
                command = units.text(find(tactic, "protounitcommand"))
                if command:
                    referenced.add(command)
    return referenced


def tactic_commands(catalog, civ_section, strings, icon):
    referenced = referenced_commands(catalog, civ_section)
    try:
        root, _ = catalog.sources.first_xml(COMMAND_SOURCES)
    except units.UnitError:
        return {}
    by_command = {}
    for command in root:
        key = units.text(find(command, "name"))
        match = TACTIC_COMMAND.search(units.text(find(command, "command")) or "")
        if not key or key in by_command or key not in referenced or not match:
            continue
        by_command[key] = {"tactic": match.group(1), "icon": icon(art_path(units.text(find(command, "icon")))),
                           "active_icon": icon(art_path(units.text(find(command, "activeicon")))),
                           "rollover": strings.get(units.text(find(command, "rollovertextid"))) or ""}
    return by_command


def abilities(catalog):
    try:
        root, _ = catalog.sources.first_xml(ABILITY_SOURCES)
    except units.UnitError:
        return {}
    found = {}
    for owner in root:
        for ability in find_all(owner, "ability"):
            name = (ability.text or "").strip()
            if name:
                found.setdefault(owner.tag.lower(), []).append({"power": name, "rof": number(units.text(find(ability, "rof"))),
                                                                "cast_on_self": units.text(find(ability, "castonself")).lower() == "true"})
    return found


def powers(catalog, strings, icon):
    try:
        root, _ = catalog.sources.first_xml(POWER_SOURCES)
    except units.UnitError:
        return {}
    found = {}
    for power in root:
        name = power.get("name")
        if not name:
            continue
        entry = {"type": power.get("type") or "", "display_name": strings.get(units.text(find(power, "displaynameid"))) or name,
                 "rollover": strings.get(units.text(find(power, "rolloverid"))) or "", "icon": icon(art_path(units.text(find(power, "icon")))),
                 "effects": []}
        for child in power:
            tag = child.tag.lower()
            if tag == "effect":
                target = find(child, "target")
                entry["effects"].append({"type": attr(child, "type", "") or "", "amount": number(attr(child, "amount")),
                                         "relativity": attr(child, "relativity", "") or "",
                                         "target": units.text(target) if target is not None else ""})
            elif tag not in POWER_TEXT and units.text(child):
                entry[tag] = units.text(child)
        found[name] = entry
    return found


def build(catalog, civ_section, icon, extra_roots=(), extra_techs=None):
    rules = civ_rules(catalog.sources)
    strings = catalog.strings()
    natives = native_civs(catalog, rules, civ_section, strings, icon)
    roots = list(extra_roots) + [entry["age_tech"] for entry in natives.values()]
    tree, chosen = collect(catalog, civ_section, rules, roots)
    exported = {}
    for key in sorted(chosen):
        tech = chosen[key]
        exported[tech.get("name")] = export_tech(tree, tech, strings, icon)
    for entry in (extra_techs(tree, strings) if extra_techs else []):
        exported.setdefault(entry["name"], entry)
    civs = {}
    for civ in civ_section:
        rule = rules.get(civ, {})
        civs[civ] = {key: rule.get(key) for key in ("age_techs", "blocktrain", "starting_units", "town_starting_units", "building_efficiency", "resources", "unit_regen")
                     if rule.get(key) is not None}
        civs[civ]["armies"] = [{"building": proto_name(catalog, army["building"]), "army": proto_name(catalog, army["army"]),
                                "units": [[proto_name(catalog, member), count] for member, count in army["units"]]} for army in rule.get("armies", [])]
        for key in ("starting_units", "town_starting_units"):
            if key in civs[civ]:
                civs[civ][key] = [proto_name(catalog, name) for name in civs[civ][key]]
    commands = tactic_commands(catalog, civ_section, strings, icon)
    log.info("techs    %d techs from %s for %d civs, %d native civs, %d commands", len(exported), tree.label, len(civs), len(natives), len(commands))
    return {"format": TECHS_FORMAT, "source": tree.label, "techs": exported, "civs": civs, "natives": natives,
            "wonders": wonder_techs(civ_section, chosen), "commands": commands,
            "abilities": abilities(catalog), "powers": powers(catalog, strings, icon)}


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
