import json
import logging

import ddt
import xmb

log = logging.getLogger("importer")

PARTICLESET_FILES = [
    "art/effects/particlesets.xml",
    "art/effects/particlesets_xpack.xml",
    "art/effects/particlesets_ypack.xml",
]
SET_FILE_LIST = "art/effects/particlesetfilelist.xml"
OUTPUT = "effects/effects.json"
EXTRA_SETS = ["musketshot", "smallcannonmuzzle"]
EXTRA_IMPACTS = ["cannon", "mortar", "gun"]
FIRE_FILE = "art/effects/fire/fire.xml"


def _document(archive_set, art_path):
    for candidate in (art_path + ".xmb", art_path):
        entry = archive_set.get(candidate)
        if entry is None:
            continue
        data = entry.read()
        try:
            return xmb.decode(data).root
        except xmb.XmbError:
            try:
                return xmb.ET.fromstring(data.decode("utf-8", errors="replace").lstrip("﻿"))
            except xmb.ET.ParseError:
                return None
    return None


def _art_path(name, suffix):
    path = name.strip().replace("\\\\", "/").replace("\\", "/")
    if not path.lower().startswith("art/"):
        path = "art/" + path
    if suffix and not path.lower().endswith(suffix):
        path += suffix
    return path


def _number(node, path, default=0.0):
    found = node.find(path) if node is not None else None
    if found is None or found.text is None:
        return default
    try:
        return float(found.text.strip().rstrip("f"))
    except ValueError:
        return default


def _stages(node, path, value_tag, var_tag=None):
    result = []
    for stage in node.findall(path):
        result.append({
            "value": _number(stage, value_tag),
            "var": _number(stage, var_tag) if var_tag else 0.0,
            "hold": _number(stage, "hold"),
            "fade": _number(stage, "fade"),
        })
    return result


def _color_stages(node):
    return [{"color": int(_number(stage, "color")), "hold": _number(stage, "hold"), "fade": _number(stage, "fade")}
            for stage in node.findall("colorstages/stage")]


def parse_particle(root):
    return {
        "loop": _number(root, "emitter/loop") > 0,
        "tied": _number(root, "emitter/tiedtoemitter") > 0,
        "max_particles": int(_number(root, "emitter/maxparticles", 1)),
        "life": _number(root, "emitter/particlelife", 1.0),
        "life_var": _number(root, "emitter/particlelifevar"),
        "rate": _number(root, "emitter/emissionrate"),
        "emission_time": _number(root, "emitter/emissiontime"),
        "dormancy": _number(root, "emitter/initialdormancy"),
        "velocity": _number(root, "emitter/initialvelocity"),
        "velocity_var": _number(root, "emitter/initialvelocityvar"),
        "acceleration": _number(root, "emitter/acceleration"),
        "appearance": int(_number(root, "emitter/appearancetype")),
        "shape": int(_number(root, "shape/shapetype", -1)),
        "radius": [_number(root, "shape/outerxradius"), _number(root, "shape/outeryradius"), _number(root, "shape/outerzradius")],
        "inner": [_number(root, "shape/innerxradius"), _number(root, "shape/inneryradius"), _number(root, "shape/innerzradius")],
        "center_height": _number(root, "shape/centerheight"),
        "off_axis": _number(root, "shape/offaxis"),
        "off_axis_spread": _number(root, "shape/offaxisspread"),
        "off_plane_spread": _number(root, "shape/offplanespread"),
        "additive": _number(root, "appearance/materialtype") > 0,
        "orient_by_motion": _number(root, "appearance/orientbymotion") > 0,
        "frames": int(_number(root, "appearance/numframes")),
        "frame_size": [int(_number(root, "appearance/framewidth")), int(_number(root, "appearance/frameheight"))],
        "frame_rate": _number(root, "appearance/framespersecond"),
        "emissive": int(_number(root, "appearance/emissive", 16777215)),
        "files": [stage.findtext("file", "").strip() for stage in root.findall("appearanceweights/stage") if stage.findtext("file")],
        "opacity": _number(root, "opacity/opacity", 1.0),
        "opacity_stages": _stages(root, "opacitystages/stage", "opacity", "opacityvar"),
        "scale": _number(root, "scale/scale", 1.0),
        "scale_var": _number(root, "scale/scalevar"),
        "scale_axes": [_number(root, "scale/xscale", 1.0), _number(root, "scale/yscale", 1.0), _number(root, "scale/zscale", 1.0)],
        "scale_stages": _stages(root, "scalestages/stage", "scale", "scalevar"),
        "speed_stages": _stages(root, "speedstages/stage", "scale"),
        "color": int(_number(root, "color/color")),
        "color_stages": _color_stages(root),
        "gravity": _number(root, "forces/internalgravity"),
        "spin": [_number(root, "forces/minangularvelocity"), _number(root, "forces/maxangularvelocity")],
        "random_orientation": _number(root, "forces/randomorientation") > 0,
        "wind": _number(root, "forces/externalwindinfluence"),
    }


def particleset_files(archive_set):
    files = list(PARTICLESET_FILES)
    root = _document(archive_set, SET_FILE_LIST)
    if root is not None:
        for node in root.iter("psetsfile"):
            name = node.get("filename") or ""
            if name:
                path = _art_path(name, "")
                if path.lower() not in [known.lower() for known in files]:
                    files.append(path)
    return files


def read_particlesets(archive_set):
    sets = {}
    for path in particleset_files(archive_set):
        root = _document(archive_set, path)
        if root is None:
            continue
        for node in root.findall("particleset"):
            name = (node.get("name") or "").strip()
            if not name:
                continue
            sets[name.lower()] = {"name": name, "particles": [
                {"file": _art_path(particle.get("filename", ""), ".particle"), "bone": particle.get("bone", "")}
                for particle in node.findall("particle") if particle.get("filename")]}
    return sets


def parse_impact(root):
    result = {}
    for surface in root:
        entry = {
            "weight": float(surface.get("weight", "1") or 1),
            "sets": [node.text.strip() for node in surface.findall("particleset") if node.text and node.text.strip()],
            "secondary": [node.text.strip() for node in surface.findall("secondaryparticleset") if node.text and node.text.strip()],
            "sounds": [node.text.strip() for node in surface.findall("soundset") if node.text and node.text.strip()],
        }
        result.setdefault(surface.tag.lower(), []).append(entry)
    return result


def _walk_anims(scope, sets, files):
    if not isinstance(scope, dict):
        return
    for definition in (scope.get("anims") or {}).values():
        if not isinstance(definition, dict):
            continue
        for variant in definition.get("variants", []):
            for tag in variant.get("tags", []):
                if str(tag.get("type", "")).lower() == "particles" and tag.get("particlename"):
                    sets.add(str(tag["particlename"]))
    for attachment in (scope.get("attachments") or {}).values():
        _walk_attachment(attachment, files)


def _walk_attachment(attachment, files):
    if not isinstance(attachment, dict):
        return
    for component in (attachment.get("components") or {}).values():
        for variant in component.get("variants", []):
            for asset in variant.get("assets", []):
                if str(asset.get("type", "")).lower() == "particlesystem":
                    files.update(str(name) for name in asset.get("files", []))
    for nested in attachment.get("attachments", {}).values():
        _walk_attachment(nested, files)


def wanted(manifests):
    sets, files, impacts = set(EXTRA_SETS), set(), set(EXTRA_IMPACTS)
    for manifest in manifests:
        _walk_anims(manifest, sets, files)
        for scope in manifest.get("submodels", {}).values():
            _walk_anims(scope, sets, files)
        data = (manifest.get("tactics") or {}).get("data") or {}
        actions = data.get("action", [])
        for action in actions if isinstance(actions, list) else [actions]:
            if isinstance(action, dict) and action.get("impacteffect"):
                impacts.add(str(action["impacteffect"]).replace("\\", "/").split("/")[-1].lower())
    return sets, files, impacts


class EffectImporter:
    def __init__(self, importer, archive_set):
        self.importer = importer
        self.archive_set = archive_set
        self.particlesets = read_particlesets(archive_set)
        self.particles = {}
        self.used_sets = {}
        self.textures = {}

    def texture(self, name):
        key = name.lower()
        if key in self.textures:
            return self.textures[key]
        path = _art_path(name, "")
        entry = self.archive_set.get(path + ".ddt") or self.archive_set.get(path + ".DDT")
        result = None
        if entry is not None:
            try:
                result = self.importer.texture(entry)["png"]
            except ddt.DdtError as error:
                log.warning("effect texture %s skipped: %s", path, error)
        else:
            log.debug("effect texture missing: %s", path)
        self.textures[key] = result
        return result

    def particle(self, art_path):
        key = art_path.lower()
        if key in self.particles:
            return key if self.particles[key] else None
        root = _document(self.archive_set, art_path)
        if root is None or root.tag.lower() != "particlefile":
            self.particles[key] = None
            log.debug("particle missing: %s", art_path)
            return None
        data = parse_particle(root)
        data["textures"] = [png for png in (self.texture(name) for name in data.pop("files")) if png]
        self.particles[key] = data if data["textures"] else None
        return key if data["textures"] else None

    def particleset(self, name):
        key = name.strip().lower()
        if key in self.used_sets:
            return key
        found = self.particlesets.get(key)
        if found is None:
            path = _art_path(name, "")
            if path.lower().endswith(".xml"):
                root = _document(self.archive_set, path)
                files = [node.findtext("file", "").strip() for node in root.iter("assetreference")] if root is not None else []
                inner = [self.particleset(file) for file in files if file]
                inner = [item for item in inner if item]
                if inner:
                    self.used_sets[key] = {"name": name, "particles": [p for item in inner for p in self.used_sets[item]["particles"]]}
                    return key
                return None
            single = self.particle(_art_path(name, ".particle"))
            if single:
                self.used_sets[key] = {"name": name, "particles": [{"particle": single, "bone": ""}]}
                return key
            return None
        particles = []
        for item in found["particles"]:
            converted = self.particle(item["file"])
            if converted:
                particles.append({"particle": converted, "bone": item["bone"]})
        if not particles:
            return None
        self.used_sets[key] = {"name": found["name"], "particles": particles}
        return key

    def fires(self):
        root = _document(self.archive_set, FIRE_FILE)
        keys = []
        if root is None:
            return keys
        for attachment in root.findall("attachment"):
            for reference in attachment.iter("assetreference"):
                if (reference.get("type") or "").lower() != "particlesystem":
                    continue
                file = reference.findtext("file", "").strip()
                single = self.particle(_art_path(file, "")) if file else None
                if single:
                    key = "fire:" + single
                    self.used_sets[key] = {"name": file, "particles": [{"particle": single, "bone": ""}]}
                    keys.append(key)
        return keys

    def impact(self, name):
        root = _document(self.archive_set, f"art/effects/impacts/{name}.impacteffect")
        if root is None:
            return None
        parsed = parse_impact(root)
        for entries in parsed.values():
            for entry in entries:
                entry["sets"] = [found for found in (self.particleset(item) for item in entry["sets"]) if found]
                entry["secondary"] = [found for found in (self.particleset(item) for item in entry["secondary"]) if found]
        return parsed


def import_effects(importer, archive_set, cache, manifests):
    sets, files, impacts = wanted(manifests)
    effects = EffectImporter(importer, archive_set)
    fires = effects.fires()
    resolved_impacts = {}
    for name in sorted(impacts):
        parsed = effects.impact(name)
        if parsed:
            resolved_impacts[name] = parsed
    for name in sorted(sets, key=str.lower):
        if not effects.particleset(name):
            log.debug("particle set not found: %s", name)
    attachments = {}
    for file in sorted(files, key=str.lower):
        key = effects.particleset(file) if not file.lower().endswith(".particle") else None
        if key is None and file.lower().endswith(".particle"):
            single = effects.particle(_art_path(file, ""))
            if single:
                key = "file:" + single
                effects.used_sets[key] = {"name": file, "particles": [{"particle": single, "bone": ""}]}
        if key:
            attachments[file.lower()] = key
    data = {
        "particles": {key: value for key, value in sorted(effects.particles.items()) if value},
        "sets": dict(sorted(effects.used_sets.items())),
        "impacts": resolved_impacts,
        "attachments": attachments,
        "fires": fires,
    }
    target = cache.path(OUTPUT)
    target.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(data, indent=1)
    target.write_text(text, encoding="utf-8")
    cache.record([OUTPUT], cache.fingerprint("effects", [["effects", str(len(text))]]), [], {"particles": len(data["particles"])})
    log.info("effects  %d particles, %d sets, %d impact effects, %d textures", len(data["particles"]), len(data["sets"]),
             len(resolved_impacts), len([t for t in effects.textures.values() if t]))
    sounds = sorted({sound for surfaces in resolved_impacts.values() for entries in surfaces.values()
                     for entry in entries for sound in entry["sounds"]}, key=str.lower)
    return {"file": OUTPUT, "particles": len(data["particles"]), "sets": len(data["sets"]), "impacts": sorted(resolved_impacts),
            "sounds": sounds}
