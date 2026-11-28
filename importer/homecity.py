import json
import logging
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
HOMECITY_FORMAT = 2
SHIP_SUBTYPES = {"freehomecityunit", "freehomecityunitshipped", "freehomecityunitresource"}
LAND_NUGGET_LIMIT = 99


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


def shipped_units(tree, card_names):
    found = []
    for name in card_names:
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


def build(catalog, civ_section):
    strings = catalog.strings()
    files = homecity_files(catalog.sources)
    civs = {}
    for civ in civ_section:
        relative = files.get(civ)
        entry = read_homecity(catalog.sources, relative, strings) if relative else None
        if entry is None:
            log.warning("home city of %s not found (%s)", civ, relative)
            continue
        civs[civ] = entry
    section = {"format": HOMECITY_FORMAT, "levels": read_levels(catalog.sources), "civs": civs}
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
