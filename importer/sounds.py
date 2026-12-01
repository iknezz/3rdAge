import argparse
import json
import sys

import units
from bar import ArchiveSet
from locate import find_install

SOUNDSET_SOURCES = ["Sound/soundsets.xml.xmb", "Sound/soundsetsx.xml.xmb", "Sound/soundsetsy.xml.xmb"]
UNIT_SOUND_FILE = "Sound/{name}_snds.xml.xmb"
SOUND_ROOT = "Sound/"
IMPACT_EFFECTS = {
    "gun": "art/effects/impacts/gun.impacteffect.xmb",
    "melee": "art/effects/impacts/melee.impacteffect.xmb",
}
IMPACT_MATERIALS = ["flesh", "terraingrass"]
GENERIC_SETS = ["GenericFootsteps", "BulletZing"]
INTERFACE_SETS = ["UI_HCShipArrives", "UI_HCShipReady", "FindNugget", "NuggetFound", "AgeAdvance", "Win", "Lose",
                  "TradeMonopolyLost", "UI_StrategyWarning"]
HOOF_SETS = ["HorseHoof1", "HorseHoof2", "HorseHoof3", "HorseHoof4"]
ANY = "*"
TARGET_TYPES = {"default": None, "enemy": "Attack"}


def number(value, fallback):
    try:
        return float(value)
    except (TypeError, ValueError):
        return fallback


class SoundCatalog:
    def __init__(self, sources):
        self.sources = sources
        self.sets = {}
        self.found_in = []
        for relative in SOUNDSET_SOURCES:
            root, label = sources.xml(relative)
            if root is None:
                continue
            self.found_in.append(label)
            for element in root.iter("soundset"):
                name = element.get("name", "").strip()
                if not name:
                    continue
                self.sets[name.lower()] = {
                    "name": name,
                    "volume": number(element.get("volume"), 1.0),
                    "maxnum": int(number(element.get("maxnum"), 4)),
                    "sounds": [(sound.get("filename", "").strip(), number(sound.get("volume"), 1.0))
                               for sound in element.findall("sound") if sound.get("filename", "").strip()],
                }

    def get(self, name):
        return self.sets.get((name or "").lower())

    def unit_types(self, unit_name):
        root, label = self.sources.xml(UNIT_SOUND_FILE.format(name=unit_name))
        if root is None:
            return {}, None
        result = {}
        for protounit in root.iter("protounit"):
            if protounit.get("name", "").lower() != unit_name.lower():
                continue
            for soundtype in protounit.findall("soundtype"):
                kind = soundtype.get("name", "").strip()
                for civ, target, set_name in resolve(soundtype, ANY, None):
                    key = TARGET_TYPES.get(target) or kind
                    result.setdefault(key, {})[civ] = set_name
        return result, label

    def convention_types(self, unit_name, civs):
        result = {}
        unit = unit_name.lower()
        stems = [unit] + (VILLAGER_STEMS if unit in VILLAGER_UNITS else [])
        for civ in civs:
            prefix = CIV_SOUND_PREFIX.get(civ, civ)
            for gender, letter, suffix in (("male", "m", ""), ("female", "f", FEMALE_SUFFIX)):
                for kind in VOICE_TYPES:
                    for stem in stems:
                        found = self.get(f"{prefix}{stem}{gender}{kind.lower()}") or self.get(f"{prefix}{stem}{letter}_{kind.lower()}")
                        if found:
                            result.setdefault(kind + suffix, {})[civ] = found["name"]
                            break
        return result

    def impact_sets(self):
        result = {}
        for effect, relative in IMPACT_EFFECTS.items():
            root, _ = self.sources.xml(relative)
            if root is None:
                continue
            materials = {}
            for material in root:
                sets = [units.text(item) for item in material.findall("soundset") if units.text(item)]
                if sets:
                    materials[material.tag.lower()] = sets
            result[effect] = materials
        return result


VOICE_TYPES = ["Select", "Acknowledge", "Attack", "Build", "Farm", "GatherCoin", "GatherFruit", "GatherMeat", "GatherWood"]
FEMALE_SUFFIX = "@female"
CIV_SOUND_PREFIX = {"germans": "german", "russians": "russian", "ottomans": "ottoman", "xpiroquois": "iroquois", "xpsioux": "sioux",
                    "xpaztec": "aztec", "indians": "indian"}
VILLAGER_UNITS = {"settler", "settlernative", "ypsettlerasian", "ypsettlerjapanese", "ypsettlerindian"}
VILLAGER_STEMS = ["settler", "villager"]


def resolve(element, civ, target):
    found = []
    for child in element:
        if child.tag == "soundset" and child.get("name"):
            found.append((civ, target, child.get("name").strip()))
        elif child.tag == "civlogic":
            for choice in child.findall("choice"):
                found += resolve(choice, choice.get("name", "").strip().lower() or ANY, target)
        elif child.tag == "targetlogic":
            for choice in child.findall("choice"):
                found += resolve(choice, civ, choice.get("name", "").strip().lower() or None)
    return found


def anim_sets(manifest):
    names = set()
    for anim in manifest.get("anims", {}).values():
        for variant in anim.get("variants", []):
            for tag in variant.get("tags", []):
                if tag.get("type") == "SpecificSoundSet" and tag.get("set"):
                    names.add(tag["set"])
    return names


def wanted_sets(manifests, impacts):
    names = set(GENERIC_SETS) | set(HOOF_SETS) | set(INTERFACE_SETS)
    for manifest in manifests:
        names |= anim_sets(manifest)
        for choices in manifest.get("sounds", {}).values():
            names |= {name for name in choices.values() if name}
    for materials in impacts.values():
        for material in IMPACT_MATERIALS:
            names |= set(materials.get(material, []))
    return names


def sound_path(filename):
    return SOUND_ROOT + filename.replace("\\", "/")


def cache_name(filename):
    return "sounds/sfx/" + filename.replace("\\", "/").lower()


def cmd_show(root, args):
    with ArchiveSet(root) as archive_set:
        sources = units.Sources(root, archive_set)
        catalog = SoundCatalog(sources)
        print(f"{len(catalog.sets)} soundsets from {', '.join(catalog.found_in)}")
        for name in args.units:
            types, label = catalog.unit_types(name)
            print(json.dumps({"unit": name, "found_in": label, "types": types}, indent=1))
        print(json.dumps(catalog.impact_sets(), indent=1))
        for name in args.sets:
            print(json.dumps(catalog.get(name), indent=1))
    return 0


def build_parser():
    parser = argparse.ArgumentParser(prog="sounds.py", description="Inspect AoE3 soundsets and unit sound files.")
    parser.add_argument("--install")
    sub = parser.add_subparsers(dest="command", required=True)
    show = sub.add_parser("show")
    show.add_argument("units", nargs="*", default=["Explorer", "Musketeer"])
    show.add_argument("--sets", nargs="*", default=[])
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    root = find_install(args.install)
    if root is None:
        print("AoE3 install not found. Pass --install.", file=sys.stderr)
        return 1
    return cmd_show(root, args)


if __name__ == "__main__":
    sys.exit(main())
