import argparse
import hashlib
import json
import logging
import os
import posixpath
import shutil
import sys
import time
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

import ddt
import gr2
import sounds
import units
import xmb
from bar import OUT_DIR, ArchiveSet, BarError
from inventory import read_pe
from locate import detect_content, find_install, registry_info

IMPORTER_VERSION = "0.1.1"
CACHE_LAYOUT = 1
GODOT_PROJECT_NAME = "3rdAge"
CACHE_FOLDER = "aoe3_cache"
DEFAULT_UNITS = ["Explorer", "Musketeer", "Settler", "TownCenter", "Manor", "Barracks", "TreeNewEngland", "BerryBush", "MineGold"]
DEFAULT_TEXTURES = ["art/terrain/new_england/ground*.ddt", "art/terrain/carolinas/grass*.ddt"]
EXECUTABLES = ["age3.exe", "age3x.exe", "age3y.exe"]
MUSIC_FOLDERS = {
    "gameplay": ["Sound/music/standard", "Sound/XPack/Music/Strategy", "Sound/ypack/Music/strategy"],
    "battle": ["Sound/music/battle"],
    "interface": ["Sound/music/interface", "Sound/XPack/Music/Interface", "Sound/ypack/Music/interface"],
}
LOG_FILE = OUT_DIR / "import.log"
CACHE_DIRS = ["textures", "models", "anims", "units", "sounds"]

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


class Importer:
    def __init__(self, root, archive_set, cache, lod, fps, previous):
        self.root = root
        self.archive_set = archive_set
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
        fingerprint = Cache.fingerprint("model", [source])
        meta = self.cache.reusable(parts, fingerprint)
        if meta is not None:
            self.cache.keep(parts)
            for texture_source in meta.get("texture_sources", []):
                texture_entry = self.archive_set.get(texture_source)
                if texture_entry is not None:
                    self.texture(texture_entry)
            self.cache.stats["model skipped"] += 1
        else:
            _, model = self.load_model(art_path)
            used = []
            model_dir = posixpath.dirname(relative)

            def texture_for(artist_path):
                texture_entry = gr2.find_texture(self.archive_set, artist_path)
                if texture_entry is None:
                    log.warning("texture not found for %s: %s", art_path, artist_path)
                    return None
                texture = self.texture(texture_entry)
                used.append(texture_entry.path)
                return {"uri": posixpath.relpath(texture["png"], model_dir), "name": texture_entry.path,
                        "alpha": texture["alpha"]}

            gr2.write_gltf(model, [], self.cache.path(relative), texture_for)
            meta = {
                "source": art_path,
                "rig": gr2.rig_id(model),
                "bones": [bone.name for bone in model.bones],
                "vertices": sum(len(mesh.positions) for mesh in model.meshes),
                "triangles": sum(len(p.indices) for mesh in model.meshes for p in mesh.primitives) // 3,
                "texture_sources": sorted(set(used)),
                "textures": sorted({self.textures[self.archive_set.get(t).key]["png"] for t in used}),
                "units_per_meter_declared": model.units_per_meter,
            }
            self.cache.record(parts, fingerprint, [source], meta)
            self.cache.stats["model converted"] += 1
            log.info("model    %s (%d bones, %d triangles, rig %s)", relative, len(meta["bones"]), meta["triangles"], meta["rig"])
        self.models[art_path] = {"gltf": relative, **meta}
        return self.models[art_path]

    def tracks_of(self, anim_entry, anim_source):
        names = self.known_tracks.get(anim_source[1])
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
        sampler = min(candidates, key=lambda path: (-len(track_names & set(self.models[path]["bones"])), path))
        model_entry, model_source = self.source(sampler)
        relative = cache_path(anim_path, "anims", ".gltf")
        parts = [relative, relative[:-5] + ".bin"]
        fingerprint = Cache.fingerprint("anim", [anim_source, model_source], {"fps": self.fps})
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
        for art_path in jobs["body_models"] + jobs["attachment_models"]:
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
            name = value.get("#text") if isinstance(value, dict) else value
            if not name:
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
        for anim_path in jobs["anims"]:
            converted = self.clips.get(anim_path)
            if converted:
                clips[anim_path] = {key: converted[key] for key in ("gltf", "duration", "tracks", "tracks_lost", "sampled_with")}
        manifest["models"] = models
        manifest["rigs"] = sorted({models[path]["rig"] for path in jobs["body_models"] if path in models})
        manifest["clips"] = clips
        manifest["missing"] = sorted(path for path in jobs["body_models"] + jobs["attachment_models"] + jobs["anims"]
                                     if path in self.cache.missing)
        relative = f"units/{manifest['unit'].lower()}.json"
        target = self.cache.path(relative)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(json.dumps(manifest, indent=1), encoding="utf-8")
        self.cache.record([relative], Cache.fingerprint("unit", [manifest["unit"]]), [manifest["anim_file_found_in"]],
                          {"unit": manifest["unit"]})
        return relative


def import_sounds(importer, catalog, manifests):
    impacts = catalog.impact_sets()
    used_impacts = {effect: {material: materials[material] for material in sounds.IMPACT_MATERIALS if material in materials}
                    for effect, materials in impacts.items()}
    soundsets = {}
    for name in sorted(sounds.wanted_sets(manifests, used_impacts), key=str.lower):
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
            "near_miss": sounds.GENERIC_SETS[1], "found_in": catalog.found_in}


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


def run(args):
    root = find_install(args.install)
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
    with ArchiveSet(root) as archive_set:
        importer = Importer(root, archive_set, cache, args.lod, args.fps, previous)
        catalog = units.Catalog(units.Sources(root, archive_set))
        cultures = units.civ_cultures(catalog.sources)
        planned = []
        for name in args.units:
            try:
                planned.append(importer.plan(catalog, name))
            except (units.UnitError, gr2.GrannyError, xmb.XmbError, ddt.DdtError) as error:
                log.error("unit %s failed: %s", name, error)
        users = {}
        for manifest, jobs in planned:
            for anim_path in jobs["anims"]:
                users.setdefault(anim_path, set()).update(jobs["body_models"])
        for anim_path in sorted(users):
            try:
                importer.clip(anim_path, sorted(users[anim_path]))
            except gr2.GrannyError as error:
                log.error("clip %s failed: %s", anim_path, error)
        catalog_sounds = None
        if args.sounds:
            catalog_sounds = sounds.SoundCatalog(units.Sources(root, archive_set))
            for manifest, jobs in planned:
                types, label = catalog_sounds.unit_types(manifest["unit"])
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
        sound_section = import_sounds(importer, catalog_sounds, [manifest for manifest, _ in planned]) if catalog_sounds else {}
    music = import_music(root, cache) if args.music else {}
    manifest = {
        "importer_version": IMPORTER_VERSION,
        "cache_layout": CACHE_LAYOUT,
        "generated": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "aoe3": aoe3_info(root),
        "options": {"lod": args.lod, "fps": args.fps, "units": args.units, "textures": args.textures, "music": args.music,
                    "sounds": args.sounds},
        "units": unit_files,
        "cultures": cultures,
        "textures": sorted(set(extra)),
        "music": music,
        "sounds": sound_section,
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
    failed = len(unit_files) < len(args.units)
    return 1 if failed else 0


def build_parser():
    parser = argparse.ArgumentParser(prog="main.py", description="Convert AoE3 assets into the 3rdAge cache.")
    parser.add_argument("--install")
    parser.add_argument("--cache")
    parser.add_argument("--units", nargs="+", default=DEFAULT_UNITS)
    parser.add_argument("--textures", nargs="*", default=DEFAULT_TEXTURES)
    parser.add_argument("--lod", choices=["normal", "all"], default="normal")
    parser.add_argument("--fps", type=float, default=gr2.DEFAULT_FPS)
    parser.add_argument("--no-music", dest="music", action="store_false")
    parser.add_argument("--no-sounds", dest="sounds", action="store_false")
    parser.add_argument("--clean", action="store_true")
    parser.add_argument("--verbose", "-v", action="store_true")
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    try:
        return run(args)
    except (BarError, gr2.GrannyError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
