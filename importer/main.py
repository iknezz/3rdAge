import argparse
import contextlib
import hashlib
import json
import xml.etree.ElementTree as ET
from types import SimpleNamespace
import logging
import os
import posixpath
import shutil
import sys
import time
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

import campaigns
import civs
import ddt
import effects
import fnmatch
import gr2
import locate
import homecity
import lightsets
import personalities
import randommap
import scenario
import triggers
import sounds
import techs
import units
import xmb
from bar import OUT_DIR, ArchiveSet, BarError
from inventory import read_pe
from locate import de_game_folder, detect_content, find_de_install, find_install, registry_info

IMPORTER_VERSION = "0.1.1"
CACHE_LAYOUT = 1
MATERIAL_VERSION = 4
WHEEL_VERSION = 1
SKIN_VERSION = 1
GENERATOR_PALETTE = (locate.BUNDLE if locate.FROZEN else Path(__file__).resolve().parent.parent) / "World Generator" / "palette.json"
UNITS_VERSION = 3
CLIP_VERSION = 2
DE_MODEL_VERSION = 3
DE_TEXTURE_VERSION = 1
DE_ALIGN_VERSION = 1
MODEL_SOURCES = ("legacy", "de")
DE_ARCHIVE_STEMS = ("art", "arttextures")
DE_ARCHIVE_PREFIXES = ("artunits", "artbuildings", "arthomecity", "artobjects")
NO_ANIMATION = "animation index out of range"
OPTIONAL_MODEL_WORD = "deathmodel"
GODOT_PROJECT_NAME = "3rdAge"
CACHE_FOLDER = "aoe3_cache"
DEFAULT_UNITS = ["Explorer", "Musketeer", "Settler", "TownCenter", "Manor", "Barracks", "TreeNewEngland", "BerryBush", "MineGold"]
DEFAULT_TEXTURES = ["art/terrain/new_england/ground*.ddt", "art/terrain/carolinas/grass*.ddt", "art/terrain/new_england/shoreline*_ne.ddt",
                    "art/terrain/new_england/cliff_side_ne.ddt", "art/terrain/new_england/cliff_top_ne.ddt", "art/terrain/new_england/cliff_diffuse_ne.ddt",
                    "art/terrain/new_england/river1_ne.ddt", "art/terrain/new_england/underwater*_ne.ddt", "art/terrain/water/lake1/lake1000?.ddt",
                    "art/terrain/trade_route/*_straight_a.ddt", "art/terrain/trade_route/*_straight_end_a.ddt",
                    "art/terrain/trade_route/snow_end_a.ddt", "art/terrain/trade_route/train_end_a.ddt", "art/terrain/trade_route/temp_end_a.ddt"]
DEFAULT_PROPS = ["art/terrain/new_england/cliff_rock_?_ne.gr2", "art/terrain/new_england/underbrush_rock_?_ne.gr2",
                 "art/terrain/new_england/underbrush_bush_?_ne.gr2", "art/terrain/new_england/lake_rocks?_ne.gr2",
                 "art/terrain/trade_route/train_straight_a.gr2", "art/terrain/trade_route/train_end_a.gr2",
                 "art/terrain/cliffs/straight.gr2", "art/terrain/cliffs/bottom_diagonal.gr2", "art/terrain/cliffs/top_diagonal.gr2",
                 "art/terrain/great_plains/grass?_gp.gr2", "art/terrain/carolinas/grass_small?_car.gr2", "art/terrain/california/grass?_cal.gr2",
                 "art/terrain/bayou/grass?_bay.gr2", "art/terrain/andes/underbrush_grass?_and.gr2", "art/terrain/nwterritory/underbrush_grass?_nwt.gr2",
                 "art/terrain/pampas/plant_grass_?_pam.gr2", "art/homecity/*/*pathable*.gr2",
                 "art/effects/projectiles/arrow.gr2"]
DEFAULT_MAPS = ["Campaign/**/*.age3scn", "Campaign/**/*.age3Xscn", "Campaign/**/*.age3Yscn"]
DEFAULT_MAP_OBJECTS = ["Fish*", "Tree*", "ypTree*", "ypUnderbrush*", "ypMine*", "ypBerryBush*", "Mine", "MineGold", "MineCopper", "MineTin", "MineSilver", "BerryBush", "Underbrush*", "*Rocks*",
                       "*Plants*", "PlantsBay", "PropGrass*", "CliffFoliage*", "DuneGrass", "ShorelinePlant*", "ShorelineRock*",
                       "RuinWall*", "FenceRock", "Rubble", "Skulls", "Graves", "BigProp*", "PropDeadTree", "Openbrush*",
                       "Nugget*", "Native*", "Socket*", "PropsNative*", "SM*"]
EDITOR_ONLY_FLAG = "onlyineditor"
DEFAULT_UI = ["art/ui/pregame/*.ddt", "art/ui/core_ui/*.ddt", "art/ui/ingame/*.ddt", "art/ui/ingame/ingame/*.ddt",
              "art/ui/load_screen/*.ddt", "art/ui/resource/*.ddt", "art/ui/banners/*.ddt", "art/ui/command/trade_*.ddt", "art/ui/command/ransom_explorer*.ddt",
              "art/ui/home_city/*.ddt"]
DEFAULT_FONTS = ["fonts/*.ttf"]
EXECUTABLES = ["age3.exe", "age3x.exe", "age3y.exe"]
MUSIC_FOLDERS = {
    "gameplay": ["Sound/music/standard", "Sound/XPack/Music/Strategy", "Sound/ypack/Music/strategy"],
    "battle": ["Sound/music/battle"],
    "interface": ["Sound/music/interface", "Sound/XPack/Music/Interface", "Sound/ypack/Music/interface"],
}
LOG_FILE = OUT_DIR / "import.log"
RANDOM_MAP_DIR = OUT_DIR / "randommaps"
CACHE_DIRS = ["textures", "models", "anims", "units", "sounds", "maps", "fonts"]

log = logging.getLogger("import")


def default_cache_dir():
    if os.environ.get("AOE3_CACHE"):
        return Path(os.environ["AOE3_CACHE"])
    if sys.platform == "win32":
        base = Path(os.environ.get("APPDATA") or Path.home() / "AppData" / "Roaming") / "Godot"
    elif sys.platform == "darwin":
        base = Path.home() / "Library" / "Application Support" / "Godot"
    else:
        base = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share") / "godot"
    return base / "app_userdata" / GODOT_PROJECT_NAME / CACHE_FOLDER


def sha1_bytes(data):
    return hashlib.sha1(data).hexdigest()


def sha1_file(path):
    digest = hashlib.sha1()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def cache_path(art_path, folder, suffix):
    relative = art_path.replace("\\", "/")
    if relative.lower().startswith("art/"):
        relative = relative[4:]
    stem = relative.rsplit(".", 1)[0] if "." in relative.rsplit("/", 1)[-1] else relative
    return f"{folder}/{stem.lower()}{suffix}"


class Cache:
    def __init__(self, directory, previous):
        self.dir = Path(directory)
        self.previous = previous.get("files", {}) if previous.get("importer_version") == IMPORTER_VERSION else {}
        self.files = {}
        self.stats = Counter()
        self.missing = set()

    def path(self, relative):
        return self.dir.joinpath(*relative.split("/"))

    @staticmethod
    def fingerprint(kind, inputs, options=None):
        payload = json.dumps([IMPORTER_VERSION, kind, inputs, options or {}], sort_keys=True)
        return sha1_bytes(payload.encode("utf-8"))

    def reusable(self, relatives, fingerprint):
        for relative in relatives:
            previous = self.previous.get(relative)
            path = self.path(relative)
            if not previous or previous.get("fingerprint") != fingerprint or not path.is_file():
                return None
            if sha1_file(path) != previous.get("sha1"):
                return None
        return self.previous[relatives[0]].get("meta", {})

    def record(self, relatives, fingerprint, sources, meta):
        for index, relative in enumerate(relatives):
            path = self.path(relative)
            entry = {"sha1": sha1_file(path), "bytes": path.stat().st_size, "fingerprint": fingerprint,
                     "sources": sources}
            if index == 0:
                entry["meta"] = meta
            else:
                entry["part_of"] = relatives[0]
            self.files[relative] = entry

    def keep(self, relatives):
        for relative in relatives:
            self.files[relative] = self.previous[relative]


def de_archives(de_root):
    art = de_game_folder(de_root) / "Art"
    return [str(path) for path in sorted(art.glob("*.bar"))
            if path.stem.lower() in DE_ARCHIVE_STEMS or path.stem.lower().startswith(DE_ARCHIVE_PREFIXES)]


class Importer:
    def __init__(self, root, archive_set, cache, lod, fps, previous, de_set=None):
        self.root = root
        self.archive_set = archive_set
        self.de_set = de_set
        self.de_rejected = Counter()
        self.animated = {}
        self.attachments = set()
        self.cache = cache
        self.lod = lod
        self.fps = fps
        self.models = {}
        self.textures = {}
        self.clips = {}
        self.loaded_models = {}
        self.sounds = {}
        self.known_tracks = dict(previous.get("track_names", {})) if previous.get("importer_version") == IMPORTER_VERSION else {}
        self.track_names = {}

    def source(self, art_path):
        entry = self.archive_set.get(art_path)
        if entry is None:
            if art_path not in self.cache.missing:
                log.warning("missing in archives: %s", art_path)
                self.cache.missing.add(art_path)
            return None, None
        data = entry.read()
        return entry, [f"{entry.archive.label}:{entry.path}", sha1_bytes(data)]

    def texture(self, entry):
        if entry.key in self.textures:
            return self.textures[entry.key]
        relative = cache_path(entry.path, "textures", ".png")
        data = entry.read()
        source = [f"{entry.archive.label}:{entry.path}", sha1_bytes(data)]
        fingerprint = Cache.fingerprint("texture", [source])
        meta = self.cache.reusable([relative], fingerprint)
        if meta is not None:
            self.cache.keep([relative])
            self.cache.stats["texture skipped"] += 1
        else:
            info, image = ddt.decode(data)
            target = self.cache.path(relative)
            target.parent.mkdir(parents=True, exist_ok=True)
            image.save(target, "PNG", compress_level=6)
            meta = {"source": entry.path, **info.summary(), "png_mode": image.mode}
            self.cache.record([relative], fingerprint, [source], meta)
            self.cache.stats["texture converted"] += 1
            log.info("texture  %s (%dx%d %s, alpha %s)", relative, info.width, info.height, info.kind, info.alpha_type)
        self.textures[entry.key] = {"png": relative, **meta}
        return self.textures[entry.key]

    def sound(self, filename):
        art_path = sounds.sound_path(filename)
        if art_path.lower() in self.sounds:
            return self.sounds[art_path.lower()]
        entry, source = self.source(art_path)
        if entry is None:
            self.sounds[art_path.lower()] = None
            return None
        relative = sounds.cache_name(filename)
        fingerprint = Cache.fingerprint("sound", [source])
        meta = self.cache.reusable([relative], fingerprint)
        if meta is not None:
            self.cache.keep([relative])
            self.cache.stats["sound skipped"] += 1
        else:
            target = self.cache.path(relative)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(entry.read())
            self.cache.record([relative], fingerprint, [source], {"source": entry.path})
            self.cache.stats["sound copied"] += 1
            log.debug("sound    %s", relative)
        self.sounds[art_path.lower()] = relative
        return relative

    def de_source(self, entry):
        return [f"de:{entry.archive.label}:{entry.path}", sha1_bytes(entry.archive.read(entry, entry.size))]

    def de_entry(self, art_path):
        if self.de_set is None or not art_path.replace("\\", "/").lower().startswith(gr2.DE_PREFIXES):
            return None
        entry = self.de_set.get(art_path)
        if entry is None or not gr2.is_de_model(entry):
            return None
        return entry

    def de_texture(self, entry, cutout):
        key = (entry.key, cutout)
        if key in self.textures:
            return self.textures[key]
        relative = cache_path(entry.path, "textures/de", "_cutout.png" if cutout else ".png")
        details = gr2.details_entry(self.de_set, entry)
        sources = [self.de_source(entry)] + ([self.de_source(details)] if details is not None else [])
        fingerprint = Cache.fingerprint("de texture", sources, {"size": gr2.DE_TEXTURE_SIZE, "cutout": cutout, "version": DE_TEXTURE_VERSION})
        meta = self.cache.reusable([relative], fingerprint)
        if meta is not None:
            self.cache.keep([relative])
            self.cache.stats["DE texture skipped"] += 1
        else:
            image, alpha = gr2.bake_de_texture(self.de_set, entry, gr2.DE_TEXTURE_SIZE, cutout)
            target = self.cache.path(relative)
            target.parent.mkdir(parents=True, exist_ok=True)
            image.save(target, "PNG", compress_level=6)
            meta = {"source": entry.path, "width": image.width, "height": image.height, "alpha": alpha, "png_mode": image.mode,
                    "cutout": cutout, "details": details.path if details is not None else None}
            self.cache.record([relative], fingerprint, sources, meta)
            self.cache.stats["DE texture converted"] += 1
            log.info("texture  %s (DE %dx%d, alpha %s)", relative, image.width, image.height, alpha)
        self.textures[key] = {"png": relative, **meta}
        return self.textures[key]

    def note_animated(self, jobs):
        def names(anim_path):
            anim_entry, anim_source = self.source(anim_path)
            if anim_entry is None:
                return set()
            try:
                return set(self.tracks_of(anim_entry, anim_source))
            except gr2.GrannyError:
                return set()

        body = set().union(*(names(anim_path) for anim_path in jobs["anims"])) if jobs["anims"] else set()
        for art_path in jobs["body_models"]:
            self.animated.setdefault(art_path, set()).update(body)
        for anim_path, models in jobs.get("attachment_anims", {}).items():
            tracks = names(anim_path)
            for art_path in models:
                self.animated.setdefault(art_path, set()).update(tracks)

    def held(self, art_path):
        return art_path in self.attachments and art_path.replace("\\", "/").lower().startswith(gr2.DE_HELD_PREFIX)

    def de_model(self, art_path, de_entry, legacy):
        try:
            model = gr2.read_model(gr2.dump_de(de_entry, [bone.name for bone in legacy.bones]))
        except Exception as error:
            return None, f"unreadable: {type(error).__name__} {error}"
        turn = gr2.upright_turn(legacy, model)
        if turn != "none":
            gr2.turn_model(model, gr2.UPRIGHT_TURNS[turn])
        fits, reason = gr2.de_rig_fits(legacy, model, self.animated.get(art_path, set()))
        if not fits:
            return None, reason
        if self.held(art_path):
            move, note = gr2.align_attachment(legacy, model)
            if move is not None:
                gr2.move_mesh(model, move)
                self.cache.stats["DE attachment placed like legacy"] += 1
            reason += f", {note}" if note else ""
        _, cutouts = gr2.apply_de_materials(model, gr2.de_materials(self.de_set, art_path))
        for mesh in model.meshes:
            for primitive in mesh.primitives:
                if primitive.material and gr2.find_texture(self.de_set, primitive.material) is None:
                    return None, f"texture missing: {primitive.material}"
        return model, reason + (f", turned {turn}" if turn != "none" else "")

    def load_model(self, art_path):
        if art_path not in self.loaded_models:
            entry = self.archive_set.get(art_path)
            self.loaded_models[art_path] = (entry, gr2.read_model(gr2.dump(self.root, entry)))
        return self.loaded_models[art_path]

    def model(self, art_path):
        if art_path in self.models:
            return self.models[art_path]
        entry, source = self.source(art_path)
        if entry is None:
            self.models[art_path] = None
            return None
        relative = cache_path(art_path, "models", ".gltf")
        parts = [relative, relative[:-5] + ".bin"]
        options = {"materials": MATERIAL_VERSION, "skin": SKIN_VERSION, "units": UNITS_VERSION}
        if art_path.replace("\\", "/").lower().startswith(gr2.WHEEL_PREFIXES):
            options["wheels"] = WHEEL_VERSION
        inputs = [source]
        de_entry = self.de_entry(art_path)
        if de_entry is not None:
            material_entry = self.de_set.get(gr2.de_material_path(art_path))
            inputs += [self.de_source(de_entry), self.de_source(material_entry) if material_entry is not None else None]
            options.update({"de": DE_MODEL_VERSION, "de_textures": DE_TEXTURE_VERSION, "animated": sorted(self.animated.get(art_path, ()))})
            if self.held(art_path):
                options["de_align"] = DE_ALIGN_VERSION
        fingerprint = Cache.fingerprint("model", inputs, options)
        meta = self.cache.reusable(parts, fingerprint)
        if meta is not None:
            self.cache.keep(parts)
            for texture_source in meta.get("texture_sources", []):
                texture_entry = self.archive_set.get(texture_source)
                if texture_entry is not None:
                    self.texture(texture_entry)
            for texture_source, cutout in meta.get("de_textures", []):
                texture_entry = self.de_set.get(texture_source) if self.de_set is not None else None
                if texture_entry is not None:
                    self.de_texture(texture_entry, cutout)
            if meta.get("de_rejected"):
                self.de_rejected[meta["de_rejected"].split(":")[0]] += 1
            self.cache.stats["model skipped"] += 1
        else:
            _, model = self.load_model(art_path)
            legacy_bones = [bone.name for bone in model.bones]
            de_model, de_reason = self.de_model(art_path, de_entry, model) if de_entry is not None else (None, None)
            if de_model is not None:
                model = de_model
            elif de_reason:
                self.de_rejected[de_reason.split(":")[0]] += 1
            used = []
            de_used = []
            model_dir = posixpath.dirname(relative)
            cutouts = {primitive.material for mesh in model.meshes for primitive in mesh.primitives if primitive.cutout}

            def de_texture_for(artist_path):
                texture_entry = gr2.find_texture(self.de_set, artist_path)
                if texture_entry is None:
                    log.warning("DE texture not found for %s: %s", art_path, artist_path)
                    return None
                cutout = artist_path in cutouts
                texture = self.de_texture(texture_entry, cutout)
                de_used.append((texture_entry.path, cutout))
                return {"uri": posixpath.relpath(texture["png"], model_dir), "name": texture_entry.path,
                        "alpha": texture["alpha"], "png_path": str(self.cache.path(texture["png"])), "de": True}

            def texture_for(artist_path):
                texture_entry = gr2.find_texture(self.archive_set, artist_path)
                if texture_entry is None:
                    log.warning("texture not found for %s: %s", art_path, artist_path)
                    return None
                texture = self.texture(texture_entry)
                used.append(texture_entry.path)
                return {"uri": posixpath.relpath(texture["png"], model_dir), "name": texture_entry.path,
                        "alpha": texture["alpha"], "png_path": str(self.cache.path(texture["png"]))}

            gr2.write_gltf(model, [], self.cache.path(relative), de_texture_for if de_model is not None else texture_for,
                           source_path=art_path)
            meta = {
                "source": art_path,
                "rig": gr2.rig_id(model),
                "bones": [bone.name for bone in model.bones],
                "vertices": sum(len(mesh.positions) for mesh in model.meshes),
                "triangles": sum(len(p.indices) for mesh in model.meshes for p in mesh.primitives) // 3,
                "texture_sources": sorted(set(used)),
                "textures": sorted({self.textures[self.archive_set.get(t).key]["png"] for t in used}
                                   | {self.textures[(self.de_set.get(t).key, c)]["png"] for t, c in de_used}),
                "units_per_meter_declared": model.units_per_meter,
            }
            if de_entry is not None:
                meta["model_source"] = "de" if de_model is not None else "legacy"
                meta["sampler_bones"] = legacy_bones
                meta["de_textures"] = sorted({(t, c) for t, c in de_used})
                meta["de_rejected" if de_model is None else "de_fit"] = de_reason
            self.cache.record(parts, fingerprint, [source], meta)
            self.cache.stats["DE model" if de_model is not None else "model converted"] += 1
            log.info("model    %s (%s%d bones, %d triangles, rig %s)", relative, "DE, " if de_model is not None else "",
                     len(meta["bones"]), meta["triangles"], meta["rig"])
            if de_entry is not None and de_model is None:
                log.info("         legacy kept: DE %s", de_reason)
            elif de_model is not None and gr2.ALIGN_NOTE in de_reason:
                log.info("         DE %s", de_reason[de_reason.index(gr2.ALIGN_NOTE):])
        self.models[art_path] = {"gltf": relative, **meta}
        return self.models[art_path]

    def tracks_of(self, anim_entry, anim_source):
        names = self.track_names.get(anim_source[1]) or self.known_tracks.get(anim_source[1])
        if names is None:
            info = gr2.tracks(self.root, anim_entry)
            names = sorted({track for group in info["track_groups"] for track in group["tracks"]})
        self.track_names[anim_source[1]] = names
        return names

    def clip(self, anim_path, candidates):
        if anim_path in self.clips:
            return self.clips[anim_path]
        anim_entry, anim_source = self.source(anim_path)
        candidates = [path for path in candidates if self.models.get(path)]
        if anim_entry is None or not candidates:
            self.clips[anim_path] = None
            return None
        track_names = set(self.tracks_of(anim_entry, anim_source))
        sampler = min(candidates, key=lambda path: (-len(track_names & set(self.models[path].get("sampler_bones") or self.models[path]["bones"])), path))
        model_entry, model_source = self.source(sampler)
        relative = cache_path(anim_path, "anims", ".gltf")
        parts = [relative, relative[:-5] + ".bin"]
        fingerprint = Cache.fingerprint("anim", [anim_source, model_source], {"fps": self.fps, "skin": SKIN_VERSION, "units": UNITS_VERSION, "clip": CLIP_VERSION})
        meta = self.cache.reusable(parts, fingerprint)
        if meta is not None:
            self.cache.keep(parts)
            self.cache.stats["anim skipped"] += 1
        else:
            _, model = self.load_model(sampler)
            samples = gr2.sample(self.root, model_entry, anim_entry, self.fps)
            name = anim_path.rsplit("/", 1)[-1].rsplit(".", 1)[0]
            clip = gr2.layered_clip(name, [samples], model)
            gr2.write_gltf(model, [clip], self.cache.path(relative), None, include_meshes=False)
            bones = {bone.name for bone in model.bones}
            meta = {
                "source": anim_path,
                "sampled_with": sampler,
                "duration": samples["duration"],
                "fps": self.fps,
                "tracks": sorted(t for t in samples["tracks"] if t in bones),
                "tracks_lost": sorted(t for t in samples["tracks"] if t not in bones),
                "art_tool": (samples.get("anim_art_tool") or {}).get("FromArtToolName"),
            }
            self.cache.record(parts, fingerprint, [anim_source, model_source], meta)
            self.cache.stats["anim converted"] += 1
            log.info("anim     %s (%.2fs, %d tracks, sampled with %s)", relative, meta["duration"],
                     len(meta["tracks"]), sampler.rsplit("/", 1)[-1])
        self.clips[anim_path] = {"gltf": relative, **meta}
        return self.clips[anim_path]

    def plan(self, catalog, name):
        manifest, jobs = units.plan_unit(catalog, name, self.lod)
        log.info("unit     %s: %d body models, %d attachment models, %d clip files",
                 manifest["unit"], len(jobs["body_models"]), len(jobs["attachment_models"]), len(jobs["anims"]))
        attachment_set = set(jobs["attachment_models"])
        if self.de_set is not None:
            self.note_animated(jobs)
            self.attachments |= attachment_set
        for art_path in jobs["body_models"] + jobs["attachment_models"]:
            if OPTIONAL_MODEL_WORD in art_path.lower() or art_path in attachment_set:
                try:
                    self.model(art_path)
                except (gr2.GrannyError, ValueError) as error:
                    log.warning("unit %s: optional model %s skipped: %s", manifest["unit"], art_path, error)
                    self.models[art_path] = None
                continue
            self.model(art_path)
        return manifest, jobs

    def unit_textures(self, manifest):
        decal = manifest.get("decal") or {}
        proto = manifest.get("proto") or {}
        wanted = {
            "selection": decal.get("selectedtexture"),
            "shadow": decal.get("texture"),
            "icon": proto.get("icon"),
            "portrait": proto.get("portraiticon"),
        }
        result = {}
        for key, value in wanted.items():
            if isinstance(value, list):
                value = value[0] if value else None
            name = value.get("#text") if isinstance(value, dict) else value
            if not name or not isinstance(name, str):
                continue
            entry = self.archive_set.get("art/" + name.strip().replace("\\", "/") + ".ddt")
            if entry is None:
                log.warning("%s: %s texture not found: %s", manifest["unit"], key, name)
                continue
            result[key] = self.texture(entry)["png"]
        try:
            result["decal_size"] = [float(decal.get("width", 1.0)), float(decal.get("height", 1.0))]
        except (TypeError, ValueError):
            result["decal_size"] = [1.0, 1.0]
        return result

    def write_unit(self, manifest, jobs):
        manifest["ui"] = self.unit_textures(manifest)
        models = {path: {key: self.models[path][key] for key in ("gltf", "rig", "bones", "textures", "vertices", "triangles")}
                  for path in jobs["body_models"] + jobs["attachment_models"] if self.models.get(path)}
        clips = {}
        for anim_path in jobs["anims"] + list(jobs.get("attachment_anims", {})):
            converted = self.clips.get(anim_path)
            if converted:
                clips[anim_path] = {key: converted[key] for key in ("gltf", "duration", "tracks", "tracks_lost", "sampled_with")}
        manifest["models"] = models
        manifest["rigs"] = sorted({models[path]["rig"] for path in jobs["body_models"] if path in models})
        manifest["clips"] = clips
        manifest["missing"] = sorted(path for path in jobs["body_models"] + jobs["attachment_models"] + jobs["anims"]
                                     + list(jobs.get("attachment_anims", {})) if path in self.cache.missing)
        relative = f"units/{manifest['unit'].lower()}.json"
        target = self.cache.path(relative)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(json.dumps(manifest, indent=1), encoding="utf-8")
        self.cache.record([relative], Cache.fingerprint("unit", [manifest["unit"]]), [manifest["anim_file_found_in"]],
                          {"unit": manifest["unit"]})
        return relative


def import_sounds(importer, catalog, manifests, extra=()):
    impacts = catalog.impact_sets()
    used_impacts = {effect: {material: materials[material] for material in sounds.IMPACT_MATERIALS if material in materials}
                    for effect, materials in impacts.items()}
    soundsets = {}
    for name in sorted(sounds.wanted_sets(manifests, used_impacts) | set(extra), key=str.lower):
        found = catalog.get(name)
        if found is None:
            log.warning("soundset not found: %s", name)
            continue
        files = []
        for filename, volume in found["sounds"]:
            relative = importer.sound(filename)
            if relative:
                files.append({"path": relative, "volume": volume})
        soundsets[found["name"]] = {"volume": found["volume"], "maxnum": found["maxnum"], "files": files}
    log.info("sounds   %d soundsets, %d files", len(soundsets), sum(len(item["files"]) for item in soundsets.values()))
    return {"soundsets": soundsets, "impacts": used_impacts, "footsteps": sounds.GENERIC_SETS[0],
            "near_miss": sounds.GENERIC_SETS[1], "hoofsteps": sorted(name for name in soundsets if name.lower() in {hoof.lower() for hoof in sounds.HOOF_SETS}),
            "found_in": catalog.found_in}


def trained_buildings(catalog, name):
    unit = catalog.units.get(name.lower())
    found = []
    for child in (unit if unit is not None else []):
        if child.tag != "train":
            continue
        target = units.text(child)
        proto = catalog.units.get(target.lower()) if target else None
        if proto is not None and units.is_building(proto):
            found.append(proto.get("name", target))
    return found


def read_maps(root, patterns):
    found = {}
    root = Path(root)
    for pattern in patterns:
        for path in sorted(root.glob(pattern)):
            if not path.is_file():
                continue
            relative = path.relative_to(root).as_posix()
            key = path.stem.lower()
            if key in found:
                continue
            try:
                found[key] = scenario.read(path, relative)
            except (scenario.ScenarioError, OSError, ValueError) as error:
                log.warning("map %s skipped: %s", relative, error)
    log.info("maps     %d scenarios read", len(found))
    return found


def generate_random_maps(root, archive_set, catalog, args):
    try:
        strings = catalog.strings()
    except units.UnitError as error:
        log.warning("random maps: no string table (%s), using script names", error)
        strings = {}
    library = randommap.TerrainLibrary(catalog.sources, archive_set, catalog)
    generated = randommap.generate_all(root, library, strings, RANDOM_MAP_DIR, args.random_players, args.random_seed,
                                       args.random_maps or None)
    log.info("maps     %d random maps", len(generated))
    return generated


def generator_objects(catalog):
    if not GENERATOR_PALETTE.is_file():
        return []
    try:
        data = json.loads(GENERATOR_PALETTE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []
    return [str(entry.get("object")) for entry in data.get("objects", []) if entry.get("object") and str(entry["object"]).lower() in catalog.units]


def editor_only(element):
    return any(child.tag.lower() == "flag" and (child.text or "").strip().lower() == EDITOR_ONLY_FLAG for child in element)


def map_object_protos(maps, patterns, catalog=None):
    names = set()
    wanted = {}
    for item in maps.values():
        scripted = bool(getattr(item, "triggers", None))
        if scripted:
            names.update(name for name in triggers.protos_in(item.triggers) if catalog is None or name.lower() in catalog.units)
        for obj in item.objects:
            if obj["player"] != 0:
                if scripted and (catalog is None or obj["proto"].lower() in catalog.units):
                    names.add(obj["proto"])
                continue
            proto = obj["proto"]
            if any(fnmatch.fnmatchcase(proto, pattern) for pattern in patterns):
                names.add(proto)
            elif catalog is not None:
                if proto not in wanted:
                    element = catalog.units.get(proto.lower())
                    wanted[proto] = element is not None and not editor_only(element)
                if wanted[proto]:
                    names.add(proto)
    return sorted(names)


class LooseEntry:
    def __init__(self, file, relative):
        self.file = file
        self.path = relative
        self.key = "loose:" + relative.lower()
        self.archive = SimpleNamespace(label="loose")

    def read(self):
        return self.file.read_bytes()


def campaign_texture(importer, archive_set, sources):
    def convert(name):
        for folder in campaigns.LOAD_FOLDERS:
            relative = folder + name + ".ddt"
            entry = archive_set.get(relative)
            if entry is None:
                loose = sources.loose(relative)
                entry = LooseEntry(loose, relative) if loose is not None else None
            if entry is None:
                continue
            try:
                return importer.texture(entry)["png"]
            except ddt.DdtError as error:
                log.warning("campaign image %s skipped: %s", relative, error)
                return None
        return None
    return convert


def campaign_techs(maps):
    found = set()
    for item in maps.values():
        for trigger in getattr(item, "triggers", None) or []:
            for effect in trigger.get("effects", []):
                name = effect.get("params", {}).get(scenario.TECH_NAME_PARAM)
                if name:
                    found.add(str(name))
    return sorted(found)


def map_cliff(importer, archive_set, item, counts, cliffs):
    names = list(getattr(item, "cliff_types", None) or [])
    if not names and cliffs:
        def plain(texture):
            key = randommap.texture_key(texture)
            return key[len("terrain/"):] if key.startswith("terrain/") else key
        painted = Counter()
        folders = Counter()
        for texture, count in counts.items():
            painted[plain(texture)] += count
            folders[plain(texture).split("/")[0]] += count
        best = max(cliffs, key=lambda name: painted.get(plain(cliffs[name].get("side", "")), 0))
        if painted.get(plain(cliffs[best].get("side", "")), 0) > 0:
            names = [best]
        else:
            for folder, _ in folders.most_common():
                matching = [name for name in cliffs if plain(cliffs[name].get("piecetex", "")).split("/")[0] == folder]
                if matching:
                    names = [matching[0]]
                    break
    for name in names:
        piece = cliffs.get(name, {}).get("piecetex", "")
        if not piece:
            continue
        entry = archive_set.get("art/" + randommap.texture_key(piece) + ".ddt")
        if entry is None:
            continue
        try:
            return {"type": name, "texture": importer.texture(entry)["png"]}
        except ddt.DdtError as error:
            log.warning("cliff texture %s skipped: %s", piece, error)
    return None


def write_maps(importer, archive_set, cache, maps, unit_files, cliffs=None, strings=None):
    section = {}
    for key, item in sorted(maps.items()):
        palette = {}
        textures = []
        counts = Counter()
        for tile in range(item.width * item.height):
            name = item.texture_of(tile)
            if name:
                counts[name.lower()] += 1
            if not name or name.lower() in palette:
                continue
            entry = archive_set.get(scenario.texture_art_path(name))
            png = None
            if entry is not None:
                try:
                    png = importer.texture(entry)["png"]
                except ddt.DdtError as error:
                    log.warning("map texture %s skipped: %s", name, error)
            else:
                log.debug("map texture %s not in the archives", name)
            palette[name.lower()] = len(textures)
            textures.append(png)
        data_relative = f"maps/{key}.bin"
        json_relative = f"maps/{key}.json"
        payload = scenario.binary(item, palette)
        cache.path(data_relative).write_bytes(payload)
        group = getattr(item, "group", None) or (item.source.split("/")[1] if item.source.count("/") >= 2 else "")
        document = {
            "format": scenario.FORMAT,
            "id": key,
            "title": item.title or key,
            "group": group,
            "source": item.source,
            "width": item.width,
            "depth": item.height,
            "tile_size": item.tile_size,
            "base_height": item.base_height,
            "textures": textures,
            "water_types": item.water_types,
            "data": data_relative,
            "players": item.players(),
            "objects": item.objects,
        }
        if getattr(item, "starts", None):
            document["starts"] = item.starts
        if getattr(item, "description", ""):
            document["description"] = item.description
        if getattr(item, "map_types", None):
            document["map_types"] = list(item.map_types)
        if getattr(item, "trade_routes", None):
            document["trade_routes"] = item.trade_routes
        if getattr(item, "mercs", None):
            document["mercs"] = list(item.mercs)
        if getattr(item, "lighting", ""):
            document["lighting"] = item.lighting
        cliff = map_cliff(importer, archive_set, item, counts, cliffs or {})
        if cliff:
            document["cliff_type"] = cliff["type"]
            document["cliff_texture"] = cliff["texture"]
        if getattr(item, "triggers", None):
            objectives = triggers.resolve_text(item.triggers, getattr(item, "objectives", []), strings or {})
            document["triggers"] = item.triggers
            document["objectives"] = objectives
            document["player_names"] = {str(number): name for number, name in getattr(item, "player_names", {}).items()}
            document["teams"] = {str(number): team for number, team in getattr(item, "teams", {}).items()}
        if getattr(item, "camera_tracks", None):
            document["camera_tracks"] = item.camera_tracks
        if getattr(item, "camera_start", None):
            document["camera_start"] = item.camera_start
        if getattr(item, "player_ai", None):
            document["player_ai"] = {str(number): entry for number, entry in item.player_ai.items()}
        cache.path(json_relative).write_text(json.dumps(document, separators=(",", ":")), encoding="utf-8")
        source = [f"loose:{item.source}", sha1_bytes(payload)]
        cache.record([json_relative, data_relative], Cache.fingerprint("map", [source]), [source], {"map": key})
        cache.stats["map converted"] += 1
        placed = sum(1 for obj in item.objects if obj["proto"] in unit_files)
        section[key] = {"json": json_relative, "title": document["title"], "group": group, "size": [item.width, item.height],
                        "players": len(document["players"]), "objects": len(item.objects), "objects_converted": placed}
        log.info("map      %s %s (%dx%d, %d textures, %d objects, %d with models)", key, document["title"], item.width,
                 item.height, len(textures), len(item.objects), placed)
    return section


def import_ui(importer, archive_set, patterns):
    found = []
    for pattern in patterns:
        for entry in archive_set.glob(pattern):
            if not entry.path.lower().endswith(".ddt"):
                continue
            try:
                found.append(importer.texture(entry)["png"])
            except ddt.DdtError as error:
                log.warning("ui texture %s skipped: %s", entry.path, error)
    log.info("ui       %d textures", len(found))
    return sorted(set(found))


def write_json(cache, relative, section):
    target = cache.path(relative)
    target.write_text(json.dumps(section, indent=1), encoding="utf-8")
    cache.record([relative], Cache.fingerprint(relative, [section.get("source", relative)]), [relative], {})
    return relative


def scene_proto(name, anim_file):
    proto = ET.Element("Unit", {"name": name, "id": "0"})
    ET.SubElement(proto, "animfile").text = anim_file
    return proto


def import_techs(importer, archive_set, cache, catalog, civ_section, extra_roots=(), extra_techs=None):
    def icon(path):
        if not path:
            return None
        entry = archive_set.get("art/" + path.strip().replace("\\", "/") + ".ddt")
        if entry is None:
            log.warning("tech icon not found: %s", path)
            return None
        try:
            return importer.texture(entry)["png"]
        except ddt.DdtError as error:
            log.warning("tech icon %s skipped: %s", path, error)
            return None
    section = techs.build(catalog, civ_section, icon, extra_roots, (lambda tree, strings: extra_techs(tree, strings, icon)) if extra_techs else None)
    relative = techs.TECHS_FILE
    target = cache.path(relative)
    target.write_text(json.dumps(section, indent=1), encoding="utf-8")
    cache.record([relative], Cache.fingerprint("techs", [section["source"]]), [section["source"]], {"techs": len(section["techs"])})
    return relative


def import_fonts(archive_set, cache, patterns):
    fonts = {}
    for pattern in patterns:
        for entry in archive_set.glob(pattern):
            data = entry.read()
            name = entry.path.replace("\\", "/").rsplit("/", 1)[-1].lower()
            relative = f"fonts/{name}"
            source = [f"{entry.archive.label}:{entry.path}", sha1_bytes(data)]
            fingerprint = Cache.fingerprint("font", [source])
            if cache.reusable([relative], fingerprint) is not None:
                cache.keep([relative])
                cache.stats["font skipped"] += 1
            else:
                target = cache.path(relative)
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(data)
                cache.record([relative], fingerprint, [source], {"source": entry.path})
                cache.stats["font copied"] += 1
            fonts[name.rsplit(".", 1)[0]] = relative
    return fonts


def import_music(root, cache):
    sources = units.Sources(root, None)
    music = {}
    seen = {}
    for category, folders in MUSIC_FOLDERS.items():
        tracks = []
        for folder in folders:
            directory = sources.loose(folder)
            if directory is None:
                directory = Path(root).joinpath(*folder.split("/"))
            if not directory.is_dir():
                log.debug("music folder not present: %s", folder)
                continue
            for path in sorted(directory.iterdir(), key=lambda p: p.name.lower()):
                if not path.is_file() or path.suffix.lower() != ".mp3":
                    continue
                data = path.read_bytes()
                digest = sha1_bytes(data)
                relative = f"sounds/music/{category}/{path.stem.lower()}.mp3"
                if digest in seen:
                    if seen[digest] not in tracks:
                        tracks.append(seen[digest])
                    continue
                label = "loose:" + path.relative_to(root).as_posix()
                fingerprint = Cache.fingerprint("music", [[label, digest]])
                meta = cache.reusable([relative], fingerprint)
                if meta is not None:
                    cache.keep([relative])
                    cache.stats["music skipped"] += 1
                else:
                    target = cache.path(relative)
                    target.parent.mkdir(parents=True, exist_ok=True)
                    target.write_bytes(data)
                    meta = {"source": path.relative_to(root).as_posix(), "title": path.stem, "category": category}
                    cache.record([relative], fingerprint, [[label, digest]], meta)
                    cache.stats["music copied"] += 1
                    log.info("music    %s", relative)
                seen[digest] = relative
                tracks.append(relative)
        music[category] = tracks
    return music


def aoe3_info(root):
    registry = registry_info()
    products = {product: {"installed": entry["installed"],
                          "registry_version": (registry.get(product) or {}).get("version")}
                for product, entry in detect_content(root).items()}
    executables = {}
    for name in EXECUTABLES:
        path = Path(root) / name
        if path.is_file():
            executables[name] = read_pe(path).get("file_version")
    try:
        granny = gr2.run_helper(root, "version").strip()
    except gr2.GrannyError as error:
        granny = f"unavailable: {error}"
    return {"install": str(root), "products": products, "executables": executables, "granny": granny}


def setup_logging(verbose):
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    log.setLevel(logging.DEBUG)
    log.handlers.clear()
    file_handler = logging.FileHandler(LOG_FILE, mode="w", encoding="utf-8")
    file_handler.setFormatter(logging.Formatter("%(asctime)s %(levelname)-7s %(message)s"))
    log.addHandler(file_handler)
    console = logging.StreamHandler(sys.stdout)
    console.setLevel(logging.INFO if verbose else logging.WARNING)
    console.setFormatter(logging.Formatter("%(message)s"))
    log.addHandler(console)


def safe_to_clean(directory):
    directory = Path(directory).resolve()
    return directory.name == CACHE_FOLDER and len(directory.parts) > 3


def ask_install():
    if not locate.FROZEN or not sys.stdin or not sys.stdin.isatty():
        return None
    print("Age of Empires III was not found automatically.")
    while True:
        answer = input("Paste the folder of your Age of Empires III install (the one with age3.exe), or press Enter to quit: ").strip().strip('"')
        if not answer:
            return None
        found = find_install(answer)
        if found:
            return found
        print(f"No age3.exe in {answer}.")


def detect(args):
    root = find_install(args.install)
    de_root = find_de_install(args.de_install)
    print(json.dumps({"legacy": str(root) if root else None, "de": str(de_root) if de_root else None}))
    return 0


def model_choice(args, previous):
    options = previous.get("options") or {}
    models = args.models or options.get("models") or "legacy"
    if models != "de":
        return "legacy", None
    de_root = find_de_install(args.de_install or options.get("de_install"))
    if de_root is None:
        log.warning("Age of Empires III: Definitive Edition was not found: using the legacy models")
        return "legacy", None
    return "de", de_root


def run(args):
    root = find_install(args.install) or ask_install()
    if root is None:
        print("AoE3 install not found. Pass --install with the folder that contains age3.exe.", file=sys.stderr)
        return 1
    cache_dir = Path(args.cache) if args.cache else default_cache_dir()
    setup_logging(args.verbose)
    started = time.perf_counter()
    log.info("3rdAge importer %s", IMPORTER_VERSION)
    log.info("install  %s", root)
    log.info("cache    %s", cache_dir)
    if args.clean and cache_dir.exists():
        if not safe_to_clean(cache_dir):
            log.error("refusing to delete %s: the folder must be named %s", cache_dir, CACHE_FOLDER)
            return 1
        shutil.rmtree(cache_dir)
        log.info("removed the old cache")
    for folder in CACHE_DIRS:
        (cache_dir / folder).mkdir(parents=True, exist_ok=True)
    manifest_path = cache_dir / "manifest.json"
    previous = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.is_file() else {}
    cache = Cache(cache_dir, previous)
    model_source, de_root = model_choice(args, previous)
    log.info("models   %s%s", model_source, f" from {de_root}" if de_root else "")
    with ArchiveSet(root) as archive_set, (ArchiveSet(de_game_folder(de_root), include=de_archives(de_root)) if de_root else contextlib.nullcontext()) as de_set:
        importer = Importer(root, archive_set, cache, args.lod, args.fps, previous, de_set)
        catalog = units.Catalog(units.Sources(root, archive_set))
        cultures = units.civ_cultures(catalog.sources)
        maps = read_maps(root, args.maps) if args.maps else {}
        if args.random_maps is not None:
            maps.update(generate_random_maps(root, archive_set, catalog, args))
        wanted_units = list(args.units)
        civ_section = civs.civ_content(catalog, args.civs) if args.civs else {}
        for entry in civ_section.values():
            for item in entry["buildings"] + entry["units"] + [{"name": name} for name in entry.get("walls", [])]:
                if item["name"] not in wanted_units and item["name"] not in civs.SKIPPED_UNITS:
                    wanted_units.append(item["name"])
        scene_units = {}
        homecity_section, nugget_section = homecity.build(catalog, civ_section, scene_units) if civ_section else ({}, {})
        for name, anim_file in scene_units.items():
            catalog.units[name.lower()] = scene_proto(name, anim_file)
            if name not in wanted_units:
                wanted_units.append(name)
        card_techs = homecity.card_names(homecity_section)
        extra_units = homecity.shipped_units(techs.TechTree(catalog.sources), card_techs) + homecity.nugget_units(nugget_section)
        extra_units += homecity.power_units(catalog.sources) if civ_section else []
        extra_units += homecity.trade_units(catalog) + techs.alliance_units(catalog) + techs.army_units(catalog) if civ_section else []
        trade_section = homecity.read_trade_routes(catalog.sources) if civ_section else {}
        for name in extra_units:
            if name.lower() in catalog.units and name not in wanted_units and name not in civs.SKIPPED_UNITS:
                wanted_units.append(catalog.units[name.lower()].get("name", name))
        start_rules = techs.civ_rules(catalog.sources) if civ_section else {}
        for civ in civ_section:
            rule = start_rules.get(civ, {})
            for name in rule.get("starting_units", []) + rule.get("town_starting_units", []):
                proto = catalog.units.get(name.lower())
                if proto is not None and proto.get("name", name) not in wanted_units:
                    wanted_units.append(proto.get("name", name))
        for name in list(wanted_units):
            for building in trained_buildings(catalog, name):
                if building not in wanted_units and building not in civs.SKIPPED_UNITS:
                    wanted_units.append(building)
        for name in map_object_protos(maps, args.map_objects, catalog) + generator_objects(catalog):
            if name not in wanted_units:
                wanted_units.append(name)
        planned = []
        naval = {item["name"] for entry in civ_section.values() for item in entry["units"] if item.get("naval")}
        armies = {army["army"] for rule in techs.civ_rules(catalog.sources).values() for army in rule.get("armies", [])} if civ_section else set()
        for name in wanted_units:
            try:
                planned.append(importer.plan(catalog, name))
            except (units.UnitError, gr2.GrannyError, xmb.XmbError, ddt.DdtError) as error:
                (log.error if name in args.units else log.warning)("unit %s failed: %s", name, error)
                if name in armies:
                    planned.append(units.stub_manifest(catalog, name, str(error)))
                    log.info("unit     %s written without models (an army, only its members are drawn)", name)
                elif name in naval:
                    try:
                        stub, _ = units.plan_unit(catalog, name, args.lod)
                        stub["stub"] = str(error)
                        planned.append((stub, {"body_models": [], "attachment_models": [], "anims": []}))
                        log.info("unit     %s written without models (stand-in ship)", name)
                    except (units.UnitError, xmb.XmbError) as stub_error:
                        log.warning("ship %s has no stats either: %s", name, stub_error)
            except (ValueError, KeyError, IndexError, TypeError) as error:
                if name in args.units:
                    raise
                log.warning("map object %s failed: %s", name, error)
        users = {}
        for manifest, jobs in planned:
            for anim_path in jobs["anims"]:
                users.setdefault(anim_path, set()).update(jobs["body_models"])
            for anim_path, models in jobs.get("attachment_anims", {}).items():
                users.setdefault(anim_path, set()).update(models)
        for anim_path in sorted(users):
            try:
                importer.clip(anim_path, sorted(users[anim_path]))
            except gr2.GrannyError as error:
                if NO_ANIMATION in str(error):
                    log.info("clip %s: the file holds no animation (a model used as an animation), skipped", anim_path)
                else:
                    log.error("clip %s failed: %s", anim_path, error)
        catalog_sounds = None
        if args.sounds:
            catalog_sounds = sounds.SoundCatalog(units.Sources(root, archive_set))
            for manifest, jobs in planned:
                types, label = catalog_sounds.unit_types(manifest["unit"])
                if "Select" not in types:
                    types.update(catalog_sounds.convention_types(manifest["unit"], [civ.lower() for civ in args.civs or civs.DEFAULT_CIVS]))
                manifest["sounds"] = types
                manifest["sound_file_found_in"] = label
                if label is None:
                    log.warning("unit %s has no sound file", manifest["unit"])
        unit_files = {}
        for manifest, jobs in planned:
            unit_files[manifest["unit"]] = importer.write_unit(manifest, jobs)
        extra = []
        for pattern in args.textures:
            matches = [entry for entry in archive_set.glob(pattern) if entry.path.lower().endswith(".ddt")]
            if not matches:
                log.warning("no textures match %s", pattern)
            for entry in matches:
                try:
                    extra.append(importer.texture(entry)["png"])
                except ddt.DdtError as error:
                    log.warning("texture %s skipped: %s", entry.path, error)
        props = {}
        for pattern in args.props:
            for entry in archive_set.glob(pattern):
                if not entry.path.lower().endswith(".gr2"):
                    continue
                try:
                    info = importer.model(entry.path.replace("\\", "/"))
                except gr2.GrannyError as error:
                    log.warning("prop %s skipped: %s", entry.path, error)
                    continue
                if info:
                    props[entry.path] = info["gltf"]
        cliff_library = randommap.TerrainLibrary(catalog.sources, archive_set, catalog).cliffs if maps else {}
        try:
            map_strings = catalog.strings() if maps else {}
        except units.UnitError:
            map_strings = {}
        try:
            personality_section = personalities.read(root, catalog.strings())
        except units.UnitError:
            personality_section = personalities.read(root, {})
        map_section = write_maps(importer, archive_set, cache, maps, unit_files, cliff_library, map_strings)
        ui_section = import_ui(importer, archive_set, args.ui) if args.ui else []
        font_section = import_fonts(archive_set, cache, args.fonts) if args.fonts else {}
        effect_section = effects.import_effects(importer, archive_set, cache, [manifest for manifest, _ in planned])
        tech_file = import_techs(importer, archive_set, cache, catalog, civ_section, card_techs + homecity.trade_techs(catalog) + campaign_techs(maps),
                                 lambda tree, strings, icon: homecity.explorer_upgrades(catalog.sources, strings, icon, tree)) if civ_section else None
        homecity_file = write_json(cache, homecity.HOMECITY_FILE, homecity_section) if homecity_section else None
        nugget_file = write_json(cache, homecity.NUGGETS_FILE, nugget_section) if nugget_section else None
        trade_file = write_json(cache, homecity.TRADE_FILE, trade_section) if trade_section else None
        lighting_section = lightsets.read(archive_set)
        lighting_file = write_json(cache, lightsets.LIGHTSETS_FILE, lighting_section) if lighting_section["sets"] else None
        campaign_file = write_json(cache, campaigns.CAMPAIGN_FILE, campaigns.read(root, map_strings, campaign_texture(importer, archive_set, catalog.sources), set(map_section))) if map_section else None
        sound_section = import_sounds(importer, catalog_sounds, [manifest for manifest, _ in planned],
                                      effect_section.get("sounds", [])) if catalog_sounds else {}
    music = import_music(root, cache) if args.music else {}
    manifest = {
        "importer_version": IMPORTER_VERSION,
        "cache_layout": CACHE_LAYOUT,
        "generated": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "aoe3": aoe3_info(root),
        "options": {"lod": args.lod, "fps": args.fps, "units": args.units, "textures": args.textures, "music": args.music,
                    "sounds": args.sounds, "maps": args.maps, "map_objects": args.map_objects, "random_maps": args.random_maps,
                    "random_players": args.random_players, "random_seed": args.random_seed,
                    "models": model_source, "de_install": str(de_root) if de_root else None},
        "model_sources": dict(Counter(meta.get("model_source", "legacy") for meta in importer.models.values() if meta)),
        "de_rejected": dict(importer.de_rejected.most_common()),
        "units": unit_files,
        "cultures": cultures,
        "textures": sorted(set(extra)),
        "props": dict(sorted(props.items())),
        "maps": map_section,
        "civs": civ_section,
        "personalities": personality_section,
        "techs": tech_file,
        "homecity": homecity_file,
        "nuggets": nugget_file,
        "traderoutes": trade_file,
        "lightsets": lighting_file,
        "campaigns": campaign_file,
        "ui": ui_section,
        "fonts": font_section,
        "music": music,
        "sounds": sound_section,
        "effects": effect_section,
        "missing": sorted(cache.missing),
        "track_names": dict(sorted(importer.track_names.items())),
        "files": dict(sorted(cache.files.items())),
    }
    manifest_path.write_text(json.dumps(manifest, indent=1), encoding="utf-8")
    stale = sorted(set(previous.get("files", {})) - set(cache.files))
    for relative in stale:
        log.debug("no longer produced (left on disk): %s", relative)
    elapsed = time.perf_counter() - started
    summary = ", ".join(f"{count} {kind}" for kind, count in sorted(cache.stats.items())) or "nothing to do"
    log.warning("done in %.1fs: %s; %d files in the cache; %d missing sources; log: %s",
                elapsed, summary, len(cache.files), len(cache.missing), LOG_FILE)
    log.warning("cache: %s", cache_dir)
    failed = any(name not in unit_files for name in args.units)
    return 1 if failed else 0


def build_parser():
    parser = argparse.ArgumentParser(prog="main.py", description="Convert AoE3 assets into the 3rdAge cache.")
    parser.add_argument("--install")
    parser.add_argument("--cache")
    parser.add_argument("--units", nargs="+", default=DEFAULT_UNITS)
    parser.add_argument("--textures", nargs="*", default=DEFAULT_TEXTURES)
    parser.add_argument("--props", nargs="*", default=DEFAULT_PROPS)
    parser.add_argument("--maps", nargs="*", default=DEFAULT_MAPS)
    parser.add_argument("--civs", nargs="*", default=civs.DEFAULT_CIVS)
    parser.add_argument("--ui", nargs="*", default=DEFAULT_UI)
    parser.add_argument("--fonts", nargs="*", default=DEFAULT_FONTS)
    parser.add_argument("--map-objects", nargs="*", default=DEFAULT_MAP_OBJECTS)
    parser.add_argument("--random-maps", nargs="*", default=[])
    parser.add_argument("--no-random-maps", dest="random_maps", action="store_const", const=None)
    parser.add_argument("--random-players", type=int, choices=range(2, randommap.MAX_PLAYERS + 1), default=randommap.DEFAULT_PLAYERS,
                        metavar="2-8")
    parser.add_argument("--random-seed", type=int, default=randommap.DEFAULT_SEED)
    parser.add_argument("--lod", choices=["normal", "all"], default="normal")
    parser.add_argument("--fps", type=float, default=gr2.DEFAULT_FPS)
    parser.add_argument("--no-music", dest="music", action="store_false")
    parser.add_argument("--no-sounds", dest="sounds", action="store_false")
    parser.add_argument("--clean", action="store_true")
    parser.add_argument("--verbose", "-v", action="store_true")
    parser.add_argument("--no-pause", dest="pause", action="store_false")
    parser.add_argument("--models", choices=MODEL_SOURCES)
    parser.add_argument("--de-install")
    parser.add_argument("--detect", action="store_true")
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    if args.detect:
        return detect(args)
    try:
        code = run(args)
    except (BarError, gr2.GrannyError) as error:
        print(f"error: {error}", file=sys.stderr)
        code = 1
    if locate.FROZEN and args.pause and sys.stdin and sys.stdin.isatty():
        print()
        print("Done: start 3rdAge.exe to play." if code == 0 else "The importer stopped with an error (see above).")
        input("Press Enter to close this window.")
    return code


if __name__ == "__main__":
    sys.exit(main())
