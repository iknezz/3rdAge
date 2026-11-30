import json
import logging
import re
import struct
import sys

import techs
import units

log = logging.getLogger("import")

LEVELS_SOURCE = "data/homecitylevels.xml.xmb"
NUGGETS_SOURCE = "data/nuggets.xml.xmb"
HOMECITY_FILE = "homecity.json"
NUGGETS_FILE = "nuggets.json"
TRADE_FILE = "traderoutes.json"
ROUTE_TYPES_SOURCE = "art/terrain/traderoutes.xml.xmb"
ROUTE_LEVELS_SOURCE = "data/traderoutes.xml.xmb"
TRADE_UNITS = ["TradingPost", "Travois", "Stagecoach", "TrainEngine", "TrainCoalcar", "TrainCar", "TrainCarWood", "TrainCarFood",
               "TrainCarCoin", "TrainCaboose"]
HOMECITY_FORMAT = 4
WAYPOINT_FLAGS = {"exit": "exit", "performancearea": "performance", "vendorentry": "vendor", "shipmentend": "shipment_end", "shipmentstart": "shipment_start"}
SHIP_SUBTYPES = {"freehomecityunit", "freehomecityunitshipped", "freehomecityunitresource", "freehomecityunitiftechobtainable"}
LAND_NUGGET_LIMIT = 99
TIER_ROWS = [(10, [1, 2]), (25, [3, 4]), (40, [5, 6]), (10 ** 6, [7])]
COLUMN_STEP = 0.7
COLUMN_COUNT = 11
HC_ART = "homecity/"
PROPS_SOURCES = ["data/homecityprops.xml.xmb", "data/asianhomecityprops.xml.xmb", "data/nativehomecityprops.xml.xmb"]
LIGHTSET_FOLDER = "art/lightsets/"
CAM_MAGIC = b"CM"
CAM_POSITION = 0x0A
CAM_FORWARD = 0x16
CAM_UP = 0x22
CAM_FOV = 0x66
HERO_SOURCE = "data/sst269.xml.xmb"
HERO_PREFIX = "Hero"
HERO_FLAG = "ExplorerUpgrade"
SCENE_PROP_TYPES = {"Object", "LightSet", "ReplaceVisual"}
WALKERS_SOURCE = "data/homecityprotounits.xml.xmb"
WALKER_SCRIPTS = {"citizen"}
WORD_BREAK = re.compile(r"(?<!^)(?=[A-Z])")
UNIT_SAFE = re.compile(r"[^A-Za-z0-9_]")


def text(element, tag, default=""):
    child = techs.find(element, tag)
    return units.text(child) if child is not None else default


def number(element, tag, default=0.0):
    return techs.number(text(element, tag, ""), default)


def resolve(strings, value):
    value = (value or "").strip()
    if value.startswith("$$") and value.endswith("$$"):
        return strings.get(value.strip("$"), "")
    return value


def homecity_files(sources):
    for relative in units.CIV_SOURCES:
        root, _ = sources.xml(relative)
        if root is None:
            continue
        result = {}
        for civ in root.iter():
            if civ.tag.lower() != "civ":
                continue
            name = units.text(techs.find(civ, "name"))
            filename = units.text(techs.find(civ, "homecityfilename"))
            if name and filename:
                result[name.lower()] = "data/" + filename.replace("\\", "/") + ".xmb"
        return result
    return {}


def read_homecity(sources, relative, strings):
    root, label = sources.xml(relative)
    if root is None:
        return None
    cards = []
    for card in techs.find_all(techs.find(root, "cards"), "card"):
        prereq = text(card, "prereqtech")
        cards.append({
            "tech": text(card, "name"),
            "max_count": int(number(card, "maxcount", 1)),
            "level": int(number(card, "level", 0)),
            "prereq": "" if prereq in ("", "-1") else prereq,
            "age": int(number(card, "age", 0)),
            "unit_count": int(number(card, "displayunitcount", 0)),
            "infinite_in_last_age": text(card, "infiniteinlastage") == "1",
            "revolt": techs.find(card, "revoltcard") is not None,
        })
    buildings = []
    for building in techs.find_all(root, "building"):
        obtainable = techs.find(building, "obtainabletechs")
        placed = []
        for tech in techs.find_all(obtainable, "tech") if obtainable is not None else []:
            placed.append({"tech": units.text(tech), "x": techs.number(tech.get("x", "0"), 0.0), "y": techs.number(tech.get("y", "0"), 0.0)})
        if not placed:
            continue
        active = techs.find(building, "activetechs")
        buildings.append({
            "name": text(building, "name"),
            "title": strings.get(text(building, "displaynamestringid"), text(building, "name")),
            "rollover": strings.get(text(building, "rolloverstringid"), ""),
            "portrait": "art/" + text(building, "portrait").replace("\\", "/").lower(),
            "unlock_level": int(number(building, "unlocklevel", 0)),
            "cards": placed,
            "starting": [units.text(tech) for tech in techs.find_all(active, "tech")] if active is not None else [],
        })
    place_unplaced(cards, buildings)
    decks = []
    for deck in techs.find_all(techs.find(root, "decks"), "deck"):
        decks.append({
            "name": resolve(strings, text(deck, "name")),
            "default": techs.find(deck, "default") is not None,
            "cards": [units.text(card) for card in techs.find_all(techs.find(deck, "cards"), "card")],
        })
    return {
        "source": label,
        "city_name": resolve(strings, text(root, "name")),
        "hero_name": resolve(strings, text(root, "heroname")),
        "cards": cards,
        "decks": decks,
        "buildings": buildings,
    }


def tier_rows(level):
    for limit, rows in TIER_ROWS:
        if level < limit:
            return rows
    return TIER_ROWS[-1][1]


def free_column(taken, row, start):
    columns = [start] + [index * COLUMN_STEP for index in range(COLUMN_COUNT)]
    for column in columns:
        if all(abs(column - x) >= COLUMN_STEP - 0.05 for x, y in taken if y == row):
            return column
    return None


def place_unplaced(cards, buildings):
    if not buildings:
        return
    where = {}
    for building in buildings:
        for spot in building["cards"]:
            where[spot["tech"].lower()] = (building, spot)
    mercenary = next((building for building in buildings if "mercenar" in building["rollover"].lower()), buildings[-1])
    for card in cards:
        if card["revolt"] or card["tech"].lower() in where:
            continue
        parent = where.get(card["prereq"].lower()) if card["prereq"] else None
        building = parent[0] if parent else mercenary
        taken = [(spot["x"], spot["y"]) for spot in building["cards"]]
        rows = tier_rows(card["level"])
        if parent and parent[1]["y"] + 1 in rows:
            rows = [parent[1]["y"] + 1] + [row for row in rows if row != parent[1]["y"] + 1]
        start = parent[1]["x"] if parent else 0.0
        for row in rows:
            column = free_column(taken, row, start)
            if column is not None:
                spot = {"tech": card["tech"], "x": column, "y": float(row), "extra": True}
                building["cards"].append(spot)
                where[card["tech"].lower()] = (building, spot)
                log.info("homecity: %s placed in the %s at %.1f, %d", card["tech"], building["title"], column, row)
                break
        else:
            log.warning("homecity: no room for %s in the %s", card["tech"], building["title"])


def scene_unit(name):
    return UNIT_SAFE.sub("", name)


def slashes(path):
    return path.replace("\\", "/")


def read_cam(sources, relative):
    if not relative:
        return {}
    entry = sources.archive_set.get("art/" + HC_ART + slashes(relative))
    data = entry.read() if entry is not None else None
    if not data or data[:2] != CAM_MAGIC or len(data) < CAM_FOV + 4:
        return {}

    def vector(offset):
        return [round(value, 4) for value in struct.unpack_from("<3f", data, offset)]

    return {"at": vector(CAM_POSITION), "forward": vector(CAM_FORWARD), "up": vector(CAM_UP), "fov": round(struct.unpack_from("<f", data, CAM_FOV)[0], 4)}


def read_lightset(sources, name):
    if not name:
        return {}
    root, _ = sources.xml(LIGHTSET_FOLDER + name.lower() + ".lgt.xmb")
    if root is None:
        return {}
    return {child.tag.lower(): units.text(child) for child in root if len(child) == 0 and units.text(child)}


def read_props(sources, strings):
    props = {}
    for relative in PROPS_SOURCES:
        root, _ = sources.xml(relative)
        if root is None:
            continue
        for prop in root.iter("prop"):
            name = text(prop, "name")
            if not name:
                continue
            position = techs.find(prop, "position")
            icon = text(prop, "icon")
            props[name] = {
                "name": name,
                "type": text(prop, "type"),
                "title": strings.get(text(prop, "displaynamestringid"), "") or text(prop, "displayname") or name,
                "description": strings.get(text(prop, "descriptionstringid"), "") or text(prop, "description"),
                "level": int(number(prop, "levelprereq", 0)),
                "visual": text(prop, "visual"),
                "bone": text(position, "bone") if position is not None else "",
                "building": text(position, "building") if position is not None else "",
                "icon": "art/" + slashes(icon).lower() if icon else "",
                "variation": int(number(prop, "variationid", -1)),
                "lightset": text(prop, "lightset"),
            }
    return props


def read_scene(sources, civ, root, strings, all_props, synthetic):
    def visual_unit(suffix, relative):
        if not relative:
            return ""
        name = scene_unit("HC_%s_%s" % (civ, suffix))
        synthetic[name] = "homecity\\" + relative
        return name

    scene = {
        "city": visual_unit("city", text(root, "visual")),
        "water": visual_unit("water", text(root, "watervisual")),
        "background": visual_unit("background", text(root, "backgroundvisual")),
        "camera": read_cam(sources, text(root, "camera")),
        "lightset_name": text(root, "lightset"),
        "lightset": read_lightset(sources, text(root, "lightset")),
        "buildings": [],
        "props": [],
        "pathdata": ("art/homecity/" + text(root, "pathdata").replace("\\", "/")) if text(root, "pathdata") else "",
        "waypoints": [],
    }
    waypoints = techs.find(root, "waypoints")
    for waypoint in techs.find_all(waypoints, "waypoint") if waypoints is not None else []:
        entry = {"bone": text(waypoint, "bone")}
        for tag, key in WAYPOINT_FLAGS.items():
            if text(waypoint, tag) == "1":
                entry[key] = True
        if entry["bone"]:
            scene["waypoints"].append(entry)
    for building in techs.find_all(root, "building"):
        visual = techs.find(building, "visual")
        name = text(building, "name")
        scene["buildings"].append({
            "name": name,
            "title": strings.get(text(building, "displaynamestringid"), name),
            "rollover": strings.get(text(building, "rolloverstringid"), ""),
            "unit": visual_unit(name, text(visual, "file")) if visual is not None else "",
            "bone": text(visual, "bone") if visual is not None else "",
            "camera": read_cam(sources, text(building, "camera")),
            "customization": techs.find(building, "customizationbuilding") is not None,
        })
    obtainable = techs.find(root, "obtainableprops")
    for prop in techs.find_all(obtainable, "prop") if obtainable is not None else []:
        entry = all_props.get(units.text(prop))
        if entry is None or entry["type"] not in SCENE_PROP_TYPES:
            continue
        chosen = dict(entry)
        chosen["active"] = prop.get("active") == "1"
        if entry["visual"]:
            chosen["unit"] = scene_unit("HCProp_" + entry["name"])
            synthetic[chosen["unit"]] = entry["visual"]
        if entry["lightset"]:
            chosen["lightset_values"] = read_lightset(sources, entry["lightset"])
        scene["props"].append(chosen)
    return scene


def spaced(name):
    return WORD_BREAK.sub(" ", name).strip()


def describe_effect(effect):
    subtype = effect.get("subtype", "")
    amount = effect.get("amount", 0.0)
    relativity = effect.get("relativity", "").lower()
    if subtype.lower() == "resource":
        return "+%d %s when a match starts" % (round(amount), effect.get("resource", ""))
    if subtype.lower() == "actionenable":
        return "%s learns %s" % (spaced(effect.get("target", "").replace("Abstract", "")) or "Explorer", spaced(effect.get("action", "")).lower())
    if subtype.lower() == "cost":
        return "%s cost %s %d" % (spaced(effect.get("target", "")), effect.get("resource", ""), round(amount))
    if relativity in ("basepercent", "percent"):
        change = "x%g" % amount
    else:
        change = "%+g" % amount
    target = spaced(effect.get("target", "").replace("Abstract", "")) or "Explorer"
    return "%s %s %s" % (target, spaced(subtype).lower(), change)


def read_walkers(sources, synthetic):
    root, _ = sources.xml(WALKERS_SOURCE)
    if root is None:
        return {}, []
    groups = {}
    walkers = []
    for child in root:
        tag = child.tag.lower()
        if tag == "protounitculturegroup":
            groups[text(child, "name")] = [units.text(culture).lower() for culture in techs.find_all(child, "culture")]
        elif tag == "protounit" and text(child, "script").lower() in WALKER_SCRIPTS and text(child, "visual"):
            name = scene_unit("HCWalker_%s_%s" % (text(child, "culturegroup"), text(child, "name")))
            synthetic[name] = text(child, "visual")
            walkers.append({
                "name": text(child, "name"),
                "group": text(child, "culturegroup"),
                "unit": name,
                "min": int(number(child, "mincount", 1)),
                "max": int(number(child, "maxcount", 1)),
                "speed": number(child, "maxwalkvelocity", 2.0),
            })
    return groups, walkers


def explorer_upgrades(sources, strings, icon, tree):
    root, label = sources.xml(HERO_SOURCE)
    if root is None:
        return []
    found = [tech for tech in root.iter("tech") if (tech.get("name") or "").startswith(HERO_PREFIX)]
    names = {tech.get("name") for tech in found}
    result = []
    for tech in found:
        entry = techs.export_tech(tree, tech, strings, lambda path: icon(path.rstrip(".")) if path else None)
        entry["flags"] = list(entry["flags"]) + [HERO_FLAG]
        entry["display_name"] = spaced(tech.get("name")[len(HERO_PREFIX):])
        entry["rollover"] = "; ".join(describe_effect(effect) for effect in entry["effects"])
        entry["prereqs"] = [name for name in entry["prereqs"] if name in names]
        entry["level"] = int(number(tech, "homecitylevel", 0))
        entry["status"] = "obtainable"
        result.append(entry)
    log.info("homecity %d explorer upgrades from %s", len(result), label)
    return result


def read_levels(sources):
    root, label = sources.xml(LEVELS_SOURCE)
    if root is None:
        return {}
    levels = [{"xp": number(level, "xp"), "max_deck": int(number(level, "maxdecksize", 20))} for level in techs.find_all(root, "level")]
    return {"source": label, "max_level": int(number(root, "maxlevel", len(levels))), "xp_bonus": number(root, "xpbonus", 1.0), "levels": levels}


def read_nuggets(sources, strings):
    root, label = sources.xml(NUGGETS_SOURCE)
    if root is None:
        return {}
    result = []
    for nugget in root.iter():
        if nugget.tag.lower() != "nugget":
            continue
        guardians = []
        for guardian in techs.find_all(nugget, "guardianunit"):
            guardians.append({"unit": text(guardian, "unit"), "idle": text(guardian, "idleanim"), "exit": text(guardian, "exitanim"),
                              "bone": text(guardian, "attachdummy")})
        for guardian in techs.find_all(nugget, "guardian"):
            if units.text(guardian):
                guardians.append({"unit": units.text(guardian), "idle": "", "exit": "", "bone": ""})
        converts = []
        for convert in techs.find_all(nugget, "convertunit"):
            converts.append({"unit": text(convert, "unit"), "idle": text(convert, "idleanim"), "exit": text(convert, "exitanim"),
                             "bone": text(convert, "attachdummy")})
        result.append({
            "name": text(nugget, "name"),
            "type": text(nugget, "type").lower(),
            "nugget_unit": text(nugget, "nuggetunit"),
            "rollover": strings.get(text(nugget, "rolloverstringid"), ""),
            "applied": strings.get(text(nugget, "applystringid"), ""),
            "resource": text(nugget, "resource"),
            "amount": number(nugget, "amount"),
            "unit_type": text(nugget, "unittype"),
            "tech": text(nugget, "tech"),
            "target": text(nugget, "targettype"),
            "map_types": [units.text(entry) for entry in techs.find_all(nugget, "maptype")],
            "guardians": guardians,
            "converts": converts,
            "difficulty": int(number(nugget, "difficulty", 1)),
            "water": text(nugget, "waternugget").lower() == "true",
        })
    return {"source": label, "nuggets": result}


def read_trade_routes(sources):
    routes = {}
    root, _ = sources.xml(ROUTE_TYPES_SOURCE)
    for route in (root.iter() if root is not None else []):
        if route.tag.lower() != "route":
            continue
        name = (route.text or "").strip().lower()
        if not name:
            continue
        straight = techs.find(route, "straight")
        decal = techs.find(straight, "decal") if straight is not None else None
        texture = units.text(decal) if decal is not None else (straight.text or "").strip() if straight is not None else ""
        end = techs.find(route, "end")
        end_decal = techs.find(end, "decal") if end is not None else None
        end_texture = units.text(end_decal) if end_decal is not None else (end.text or "").strip() if end is not None else ""
        end_model = (end.text or "").strip().replace("\\", "/") if end is not None else ""
        end_model = "art/" + end_model + ".gr2" if end_model and sources.find("art/" + end_model + ".gr2") is not None else ""
        routes[name] = {
            "texture": "art/" + texture.replace("\\", "/") + ".ddt" if texture else "",
            "end_texture": "art/" + end_texture.replace("\\", "/") + ".ddt" if end_texture else "",
            "end_model": end_model,
            "block": techs.number(route.get("blocksize", "16"), 16.0),
            "nautical": (route.get("nautical", "false") or "").lower() == "true",
            "units": [units.text(unit) for unit in techs.find_all(techs.find(route, "units"), "unit")],
            "spacing": [techs.number(unit.get("distance", "0"), 0.0) for unit in techs.find_all(techs.find(route, "units"), "unit")],
        }
    levels = []
    root, _ = sources.xml(ROUTE_LEVELS_SOURCE)
    for level in techs.find_all(root, "level") if root is not None else []:
        upgrades = {}
        for upgrade in techs.find_all(level, "upgrade"):
            upgrades[text(upgrade, "from").lower()] = text(upgrade, "to").lower()
        levels.append({"upgrades": upgrades, "transport": techs.find(level, "transport") is not None})
    length_scale = number(root, "traderoutelengthscale", 360.0) if root is not None else 360.0
    return {"routes": routes, "levels": levels, "length_scale": length_scale}


def trade_units(catalog):
    found = list(TRADE_UNITS)
    for building in ("tradingpost", "saloon"):
        element = catalog.units.get(building)
        for child in (element if element is not None else []):
            name = units.text(child)
            if child.tag.lower() == "train" and name and not name.lower().startswith("yp") and name not in found:
                found.append(name)
    return found


SALOON_TECHS = ["SaloonTechOutlawPistol", "SaloonTechOutlawRider", "SaloonTechOutlawRifleman", "SaloonTechPirate"]


def trade_techs(catalog):
    found = list(SALOON_TECHS)
    post = catalog.units.get("tradingpost")
    for child in (post if post is not None else []):
        if child.tag.lower() == "tech" and units.text(child) and units.text(child) not in found:
            found.append(units.text(child))
    for element in catalog.units.values():
        sub = techs.find(element, "subciv")
        if sub is not None and units.text(sub):
            name = "Native" + units.text(sub)
            if name not in found:
                found.append(name)
    return found


def card_linked_techs(tree, card_names):
    cards = {name.lower() for name in card_names}
    names = list(card_names)
    for name in card_names:
        tech = tree.get(name)
        if tech is not None:
            names.extend(tree.linked(tech))
    for tech in tree.techs.values():
        if any(needed.lower() in cards for needed in tree.prereqs(tech)):
            names.append(tech.get("name"))
    return names


def power_units(sources):
    root, _ = sources.first_xml(techs.POWER_SOURCES)
    found = []
    if root is None:
        return found
    for element in root.iter():
        if element.tag.lower() == "createunit" and (element.text or "").strip():
            name = element.text.strip()
            if name not in found:
                found.append(name)
    return found


def shipped_units(tree, card_names):
    found = []
    for name in card_linked_techs(tree, card_names):
        tech = tree.get(name)
        if tech is None:
            continue
        for effect in tree.effects(tech):
            if (techs.attr(effect, "subtype", "") or "").lower() not in SHIP_SUBTYPES:
                continue
            for key in ("unittype", "unittype2"):
                unit = techs.attr(effect, key, "")
                if unit and unit not in found:
                    found.append(unit)
    return found


def nugget_units(nuggets, map_types=None):
    found = []
    for nugget in nuggets.get("nuggets", []):
        if nugget["difficulty"] >= LAND_NUGGET_LIMIT or nugget["water"]:
            continue
        if map_types is not None and not set(nugget["map_types"]) & map_types:
            continue
        names = [nugget["nugget_unit"], nugget["unit_type"]] + [entry["unit"] for entry in nugget["guardians"] + nugget["converts"]]
        for name in names:
            if name and name not in found:
                found.append(name)
    return found


def build(catalog, civ_section, synthetic=None):
    strings = catalog.strings()
    files = homecity_files(catalog.sources)
    all_props = read_props(catalog.sources, strings)
    synthetic = {} if synthetic is None else synthetic
    civs = {}
    for civ in civ_section:
        relative = files.get(civ)
        entry = read_homecity(catalog.sources, relative, strings) if relative else None
        if entry is None:
            log.warning("home city of %s not found (%s)", civ, relative)
            continue
        root, _ = catalog.sources.xml(relative)
        entry["scene"] = read_scene(catalog.sources, civ, root, strings, all_props, synthetic)
        civs[civ] = entry
    groups, walkers = read_walkers(catalog.sources, synthetic)
    section = {"format": HOMECITY_FORMAT, "levels": read_levels(catalog.sources), "civs": civs, "walker_groups": groups, "walkers": walkers}
    nuggets = read_nuggets(catalog.sources, strings)
    log.info("homecity %d nations, %d cards, %d nuggets", len(civs), sum(len(entry["cards"]) for entry in civs.values()), len(nuggets.get("nuggets", [])))
    return section, nuggets


def card_names(section):
    names = []
    for entry in section.get("civs", {}).values():
        for card in entry.get("cards", []):
            if card["tech"] and card["tech"] not in names:
                names.append(card["tech"])
    return names


def main(argv):
    import civs as civ_module
    from bar import ArchiveSet
    from locate import find_install
    root = find_install(None)
    with ArchiveSet(root) as archives:
        catalog = units.Catalog(units.Sources(root, archives))
        section, nuggets = build(catalog, civ_module.civ_content(catalog, argv or civ_module.DEFAULT_CIVS))
        tree = techs.TechTree(catalog.sources)
        shipped = shipped_units(tree, card_names(section))
    for civ, entry in section["civs"].items():
        default = next((deck for deck in entry["decks"] if deck["default"]), {})
        print(civ, entry["city_name"], "/", entry["hero_name"], len(entry["cards"]), "cards, default deck", len(default.get("cards", [])))
    print("shipped units:", ", ".join(shipped))
    print("nugget units:", ", ".join(nugget_units(nuggets)))
    print(json.dumps(section["levels"]["levels"][:4]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
