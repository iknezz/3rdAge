import argparse
import json
import os
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import xmb
from bar import DEFAULT_EXTRACT_DIR, REPO, ArchiveSet, BarError
from locate import find_install

MANIFEST_FORMAT = 1
PROTO_SOURCES = ["data/protoy.xml.xmb", "data/protox.xml.xmb", "data/proto.xml.xmb"]
STRING_SOURCES = ["data/stringtabley.xml.xmb", "data/stringtablex.xml.xmb", "data/stringtable.xml.xmb"]
TACTICS_FOLDER = "data/tactics/"
ASSET_EXTENSIONS = {"GrannyModel": ".gr2", "GrannyAnim": ".gr2"}
BODY_COMPONENT = "ModelComp"
LOWPOLY_LOGIC = "LowPoly"
LOWPOLY_BRANCH = "lowpoly"
ANIMFILE_KNOWN = {"definebone", "attachment", "component", "anim", "submodel"}
COMPONENT_KNOWN = {"assetreference", "logic", "attach", "decal", "submodelref"}
BUILDING_FILTERS = {"Culture": ["westerneurope", "easterneurope", "mediterranean", "iroquois", "sioux", "aztec",
                                "japanese", "chinese", "indian"]}
DEFAULT_FILTERS = {"Culture": BUILDING_FILTERS["Culture"], "Tech": ["none"]}
UNIT_FALLBACK_FILTERS = {"Tech": ["none"]}
BUILDING_TYPE = "Building"
MAX_SYNCED_DEPTH = 2
CIV_SOURCES = ["data/civs.xml.xmb"]
ANIM_KNOWN = {"assetreference", "logic", "attach", "component"}


class UnitError(Exception):
    pass


class Sources:
    def __init__(self, root, archive_set):
        self.root = Path(root)
        self.archive_set = archive_set
        self.listings = {}

    def loose(self, relative):
        current = self.root
        for part in relative.split("/"):
            if not current.is_dir():
                return None
            if current not in self.listings:
                self.listings[current] = {child.name.lower(): child for child in current.iterdir()}
            current = self.listings[current].get(part.lower())
            if current is None:
                return None
        if current.is_file() and REPO not in current.resolve().parents:
            return current
        return None

    def find(self, relative):
        relative = relative.replace("\\", "/")
        loose = self.loose(relative)
        if loose is not None:
            return loose.read_bytes(), "loose:" + loose.relative_to(self.root).as_posix()
        entry = self.archive_set.get(relative)
        if entry is not None:
            return entry.read(), f"{entry.archive.label}:{entry.path}"
        return None

    def xml(self, relative):
        found = self.find(relative)
        if found is None:
            return None, None
        data, label = found
        if data[:2] == b"X1" or data[:4] == b"l33t":
            return xmb.decode(data).root, label
        return ET.fromstring(data), label

    def first_xml(self, candidates):
        for relative in candidates:
            root, label = self.xml(relative)
            if root is not None:
                return root, label
        raise UnitError(f"none of these exist: {candidates}")


def text(element):
    return (element.text or "").strip() if element is not None else ""


def number(value):
    try:
        return float(value)
    except (TypeError, ValueError):
        return None


def element_to_json(element):
    children = list(element)
    value = text(element)
    if not children and not element.attrib:
        return value
    result = {f"@{key}": item for key, item in element.attrib.items()}
    if value:
        result["#text"] = value
    grouped = {}
    for child in children:
        grouped.setdefault(child.tag, []).append(element_to_json(child))
    for tag, items in grouped.items():
        result[tag] = items[0] if len(items) == 1 else items
    return result


def asset_path(kind, file_text):
    path = "art/" + file_text.strip().replace("\\", "/")
    extension = ASSET_EXTENSIONS.get(kind)
    if extension and not path.lower().endswith(extension):
        path += extension
    return path


def include_path(file_text):
    path = "art/" + file_text.strip().replace("\\", "/")
    return path if path.lower().endswith(".xmb") else path + ".xmb"


def parse_asset(element):
    kind = element.get("type")
    tags = []
    for tag in element.findall("tag"):
        entry = {"type": tag.get("type"), "time": number(text(tag))}
        entry.update({key: value for key, value in tag.attrib.items() if key != "type"})
        tags.append(entry)
    weight = number(text(element.find("weight"))) if element.find("weight") is not None else None
    return {"type": kind, "files": [asset_path(kind, text(f)) for f in element.findall("file")],
            "weight": weight, "tags": tags}


def parse_attach(element):
    entry = {"attachment": element.get("a"), "from_bone": element.get("frombone"),
             "to_bone": element.get("tobone"), "sync_anims": element.get("syncanims") == "1"}
    entry.update({key: value for key, value in element.attrib.items()
                  if key not in ("a", "frombone", "tobone", "syncanims")})
    return entry


def unhandled(element, known):
    return sorted({child.tag for child in element if child.tag not in known})


def parse_branches(element, when):
    assets = [parse_asset(child) for child in element.findall("assetreference")]
    attaches = [parse_attach(child) for child in element.findall("attach")]
    refs = [child.get("ref") for child in element.findall("submodelref") if child.get("ref")]
    logics = element.findall("logic")
    if not logics:
        return [{"when": when, "assets": assets, "attach": attaches, "submodels": refs}]
    variants = []
    for logic in logics:
        kind = logic.get("type")
        for index, branch in enumerate(logic):
            key = branch.tag if branch.tag != "data" else f"data{index}"
            for variant in parse_branches(branch, {**when, kind: key}):
                variant["assets"] = assets + variant["assets"]
                variant["attach"] = attaches + variant["attach"]
                variant["submodels"] = refs + variant["submodels"]
                variants.append(variant)
    return variants


def parse_component(element):
    component = {"variants": parse_branches(element, {})}
    decal = element.find("decal")
    if decal is not None:
        component["decal"] = element_to_json(decal)
    extra = unhandled(element, COMPONENT_KNOWN)
    if extra:
        component["unhandled"] = extra
    return component


def parse_anim(element):
    variants = []
    for branch in parse_branches(element, {}):
        for asset in branch["assets"]:
            variants.append({"when": branch["when"], "type": asset["type"], "weight": asset["weight"],
                             "layers": asset["files"], "tags": asset["tags"], "attach": branch["attach"]})
    anim = {
        "variants": variants,
        "components": [text(child) for child in element.findall("component")],
        "attach": [parse_attach(child) for child in element.findall("attach")],
    }
    extra = unhandled(element, ANIM_KNOWN)
    if extra:
        anim["unhandled"] = extra
    return anim


def parse_animfile(sources, path, stack=()):
    if path.lower() in stack:
        raise UnitError(f"include cycle: {' -> '.join(stack + (path,))}")
    root, label = sources.xml(path)
    if root is None:
        raise UnitError(f"anim file not found: {path}")
    document = {"source": path, "found_in": label, "defined_bones": [], "submodels": {}}
    parse_scope(sources, root, document, stack + (path.lower(),))
    for child in root:
        if child.tag == "definebone":
            document["defined_bones"].append(text(child))
        elif child.tag == "submodel":
            name = text(child)
            if name in document["submodels"]:
                document["warnings"].append(f"submodel {name!r} defined twice; the first is kept")
            else:
                document["submodels"][name] = parse_scope(sources, child, {}, stack + (path.lower(),))
    extra = unhandled(root, ANIMFILE_KNOWN)
    if extra:
        document["unhandled"] = extra
    return document


def parse_scope(sources, element, scope, stack):
    scope.update({"attachments": {}, "components": {}, "anims": {}, "warnings": []})
    for child in element:
        name = text(child) if child.tag in ("attachment", "component", "anim") else None
        if child.tag == "attachment":
            scope["attachments"][name] = parse_attachment(sources, child, stack)
        elif child.tag == "component":
            if name in scope["components"]:
                scope["warnings"].append(f"component {name!r} defined twice; the first is kept")
            else:
                scope["components"][name] = parse_component(child)
        elif child.tag == "anim":
            if name in scope["anims"]:
                scope["warnings"].append(f"anim {name!r} defined twice; the first is kept")
            else:
                scope["anims"][name] = parse_anim(child)
    return scope


def parse_attachment(sources, element, stack):
    include = element.find("include")
    if include is not None:
        included = parse_animfile(sources, include_path(text(include)), stack)
        return {"include": included["source"], "components": included["components"], "anims": included["anims"],
                "attachments": included["attachments"]}
    components = {text(child): parse_component(child) for child in element.findall("component")}
    anims = {text(child): parse_anim(child) for child in element.findall("anim")}
    return {"components": components, "anims": anims}


class Catalog:
    def __init__(self, sources):
        self.sources = sources
        self.proto, self.proto_label = sources.first_xml(PROTO_SOURCES)
        self.units = {unit.get("name", "").lower(): unit for unit in self.proto.iter("unit")}
        self._strings = None

    def strings(self):
        if self._strings is None:
            root, _ = self.sources.first_xml(STRING_SOURCES)
            self._strings = {}
            for language in root.iter("language"):
                if (language.get("name") or "English").lower() != "english":
                    continue
                for string in language.iter("string"):
                    self._strings.setdefault(string.get("_locid"), text(string))
        return self._strings

    def unit(self, name):
        unit = self.units.get(name.lower())
        if unit is None:
            raise UnitError(f"no unit named {name!r} in {self.proto_label}")
        return unit


def body_models(component, lod):
    variants = []
    for variant in component["variants"]:
        if lod == "normal" and variant["when"].get(LOWPOLY_LOGIC) == LOWPOLY_BRANCH:
            continue
        models = [file for asset in variant["assets"] if asset["type"] == "GrannyModel" for file in asset["files"]]
        if models:
            variants.append({"when": variant["when"], "models": models, "attach": variant["attach"]})
    return variants


def attachment_models(attachment):
    files = []
    for component in attachment.get("components", {}).values():
        for variant in component["variants"]:
            for asset in variant["assets"]:
                if asset["type"] == "GrannyModel":
                    files += asset["files"]
    for nested in attachment.get("attachments", {}).values():
        files += attachment_models(nested)
    return files


def anim_files(anims):
    return [layer for anim in anims.values() for variant in anim["variants"]
            if variant["type"] == "GrannyAnim" for layer in variant["layers"]]


def passes(when, filters):
    return all(when.get(key) is None or when[key] in allowed for key, allowed in filters.items())


def body_component(scope):
    components = scope["components"]
    if BODY_COMPONENT in components:
        return BODY_COMPONENT
    idle = scope["anims"].get("Idle")
    if idle:
        for name in idle["components"]:
            if name in components:
                return name
    return next(iter(components), None)


def plan_scope(scope, lod):
    component_name = body_component(scope)
    if component_name is None:
        return None
    component = scope["components"][component_name]
    body = body_models(component, lod)
    used = {a["attachment"] for v in body for a in v["attach"]}
    used |= {a["attachment"] for anim in scope["anims"].values() for a in anim["attach"]}
    used |= {a["attachment"] for anim in scope["anims"].values() for v in anim["variants"] for a in v["attach"]}
    attachments = {key: att for key, att in scope["attachments"].items() if key in used}
    return {"body_component": component_name, "body": body, "decal": component.get("decal"),
            "attachments": attachments, "anims": scope["anims"], "anim_models": death_models(scope, component_name, lod),
            "synced": sorted(synced_names(scope, body) & set(attachments)), "warnings": scope["warnings"]}


def death_models(scope, component_name, lod):
    result = {}
    for anim_name, anim in scope["anims"].items():
        if not anim_name.lower().startswith("death"):
            continue
        for name in anim["components"]:
            if name == component_name or name not in scope["components"]:
                continue
            variants = body_models(scope["components"][name], lod)
            if variants:
                result.setdefault(anim_name, []).extend(variants)
    return result


def synced_names(scope, body):
    names = {a["attachment"] for v in body for a in v["attach"] if a.get("sync_anims")}
    for anim in scope["anims"].values():
        names |= {a["attachment"] for a in anim["attach"] if a.get("sync_anims")}
        names |= {a["attachment"] for v in anim["variants"] for a in v["attach"] if a.get("sync_anims")}
    return names


def attachment_anim_jobs(planned):
    jobs = {}
    for name in planned.get("synced", []):
        attachment = planned["attachments"].get(name)
        if attachment:
            add_synced_anims(attachment, jobs)
    return jobs


def add_synced_anims(attachment, jobs, depth=0):
    models = attachment_models(attachment)
    for anim in (attachment.get("anims") or {}).values():
        for variant in anim.get("variants", []):
            if variant.get("type") != "GrannyAnim":
                continue
            for layer in variant.get("layers", []):
                jobs.setdefault(layer, set()).update(models)
    if depth >= MAX_SYNCED_DEPTH:
        return
    nested = attachment.get("attachments") or {}
    for component in (attachment.get("components") or {}).values():
        for variant in component.get("variants", []):
            for spec in variant.get("attach", []):
                inner = nested.get(spec.get("attachment"))
                if spec.get("sync_anims") and inner:
                    add_synced_anims(inner, jobs, depth + 1)


def scope_jobs(planned):
    return ({f for v in planned["body"] for f in v["models"]}
            | {f for variants in planned.get("anim_models", {}).values() for v in variants for f in v["models"]},
            {f for att in planned["attachments"].values() for f in attachment_models(att)},
            set(anim_files(planned["anims"])))


def is_building(unit):
    return any(text(child) == BUILDING_TYPE for child in unit.findall("unittype"))


def plan_unit(catalog, name, lod="normal", filters=None):
    if filters is None and not is_building(catalog.unit(name)):
        try:
            return plan_unit(catalog, name, lod, DEFAULT_FILTERS)
        except UnitError as error:
            if "passes the filters" not in str(error):
                raise
            return plan_unit(catalog, name, lod, UNIT_FALLBACK_FILTERS)
    unit = catalog.unit(name)
    if filters is None:
        filters = BUILDING_FILTERS
    anim_file = text(unit.find("animfile"))
    if not anim_file:
        raise UnitError(f"unit {name!r} has no AnimFile in proto")
    document = parse_animfile(catalog.sources, include_path(anim_file))
    component_name = body_component(document)
    if component_name is None:
        raise UnitError(f"{document['source']} has no model component")
    top = document["components"][component_name]
    submodels = {}
    if any(variant["submodels"] for variant in top["variants"]):
        body = []
        for variant in top["variants"]:
            if not passes(variant["when"], filters):
                continue
            if lod == "normal" and variant["when"].get(LOWPOLY_LOGIC) == LOWPOLY_BRANCH:
                continue
            for ref in variant["submodels"]:
                scope = document["submodels"].get(ref)
                if scope is None:
                    document["warnings"].append(f"submodel {ref!r} is referenced but not defined")
                    continue
                if ref not in submodels:
                    submodels[ref] = plan_scope(scope, lod)
                body.append({"when": variant["when"], "submodel": ref, "models": [], "attach": variant["attach"]})
        if not body:
            raise UnitError(f"{document['source']}: no submodel of {component_name!r} passes the filters {filters}")
        top_planned = {"body": [], "attachments": {}, "anims": {}, "anim_models": {}, "decal": None}
        decal = next((submodels[v["submodel"]]["decal"] for v in reversed(body)
                      if submodels.get(v["submodel"]) and submodels[v["submodel"]].get("decal")), None)
    else:
        top_planned = plan_scope(document, lod)
        body = top_planned["body"]
        decal = top_planned.get("decal")
        if not body:
            raise UnitError(f"{document['source']}: no models in component {component_name!r}")
    body_files, attachment_set, anim_set = scope_jobs(top_planned)
    attached_anims = attachment_anim_jobs(top_planned)
    for planned in submodels.values():
        if planned:
            files, attached, clips = scope_jobs(planned)
            body_files |= files
            attachment_set |= attached
            anim_set |= clips
            for layer, models in attachment_anim_jobs(planned).items():
                attached_anims.setdefault(layer, set()).update(models)
    attachment_files = sorted(attachment_set)
    tactics_name = text(unit.find("tactics"))
    tactics = None
    if tactics_name:
        tactics_root, tactics_label = catalog.sources.xml(TACTICS_FOLDER + tactics_name + ".xmb")
        if tactics_root is not None:
            tactics = {"source": TACTICS_FOLDER + tactics_name, "found_in": tactics_label, "data": element_to_json(tactics_root)}
    display_id = text(unit.find("displaynameid"))
    manifest = {
        "format": MANIFEST_FORMAT,
        "unit": unit.get("name"),
        "proto_id": int(unit.get("id")) if unit.get("id", "").isdigit() else unit.get("id"),
        "display_name": catalog.strings().get(display_id),
        "proto_source": catalog.proto_label,
        "anim_file": document["source"],
        "anim_file_found_in": document["found_in"],
        "lod": lod,
        "defined_bones": document["defined_bones"],
        "body_component": component_name,
        "body": body,
        "decal": decal,
        "attachments": top_planned["attachments"],
        "anims": top_planned["anims"],
        "anim_models": top_planned.get("anim_models", {}),
        "submodels": submodels,
        "filters": filters,
        "proto": element_to_json(unit),
        "tactics": tactics,
        "warnings": document["warnings"],
    }
    jobs = {"body_models": sorted(body_files), "attachment_models": attachment_files, "anims": sorted(anim_set),
            "attachment_anims": {layer: sorted(models) for layer, models in sorted(attached_anims.items()) if layer not in anim_set}}
    return manifest, jobs


def stub_manifest(catalog, name, reason):
    unit = catalog.unit(name)
    display_id = text(unit.find("displaynameid"))
    manifest = {
        "format": MANIFEST_FORMAT,
        "unit": unit.get("name"),
        "proto_id": int(unit.get("id")) if unit.get("id", "").isdigit() else unit.get("id"),
        "display_name": catalog.strings().get(display_id),
        "proto_source": catalog.proto_label,
        "anim_file": "",
        "anim_file_found_in": catalog.proto_label,
        "body": [],
        "decal": None,
        "attachments": {},
        "anims": {},
        "anim_models": {},
        "submodels": {},
        "proto": element_to_json(unit),
        "tactics": None,
        "warnings": [],
        "stub": reason,
    }
    return manifest, {"body_models": [], "attachment_models": [], "anims": []}


def civ_cultures(sources):
    for relative in CIV_SOURCES:
        root, _ = sources.xml(relative)
        if root is None:
            continue
        result = {}
        for civ in root.iter("civ"):
            name = text(civ.find("name")).lower()
            culture = text(civ.find("culture")).lower()
            if name and culture:
                result[name] = culture
        return result
    return {}


def cmd_plan(root, args):
    out = Path(args.out)
    with ArchiveSet(root) as archive_set:
        catalog = Catalog(Sources(root, archive_set))
        for name in args.units:
            manifest, jobs = plan_unit(catalog, name, args.lod)
            target = out / f"{manifest['unit']}.json"
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(json.dumps({"manifest": manifest, "jobs": jobs}, indent=1), encoding="utf-8")
            print(f"{manifest['unit']} ({manifest['display_name']}): {manifest['anim_file']}")
            print(f"  body variants {len(manifest['body'])}, selectors {sorted({k for v in manifest['body'] for k in v['when']})}")
            print(f"  models: {len(jobs['body_models'])} body + {len(jobs['attachment_models'])} attachment, "
                  f"{len(manifest['anims'])} anims using {len(jobs['anims'])} clip files")
            print(f"  attachments: {sorted(manifest['attachments'])}")
            for warning in manifest["warnings"]:
                print(f"  warning: {warning}")
            print(f"  -> {target}")
    return 0


def build_parser():
    parser = argparse.ArgumentParser(prog="units.py")
    parser.add_argument("--install")
    parser.add_argument("units", nargs="+")
    parser.add_argument("--lod", choices=["normal", "all"], default="normal")
    parser.add_argument("--out", default=str(DEFAULT_EXTRACT_DIR / "units"))
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    root = find_install(args.install)
    if root is None:
        print("AoE3 install not found. Pass --install with the folder that contains age3.exe.", file=sys.stderr)
        return 1
    try:
        return cmd_plan(root, args)
    except (UnitError, BarError, xmb.XmbError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
