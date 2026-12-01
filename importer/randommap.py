import hashlib
import heapq
import inspect
import json
import logging
import math
import random
import re
import struct
import xml.etree.ElementTree as ET
from array import array
from collections import Counter, defaultdict
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

import ddt
import xmb
import xs

try:
    from scipy import ndimage
except ImportError:
    ndimage = None

log = logging.getLogger("import")

GENERATOR_VERSION = 13
SOCKET_SIDE = 6.0
SOCKET_SLACK = 1.0
GROUPING_ROUTE_CLEARANCE = 4.0
GROUPING_SHIFT_STEP = 2.0
GROUPING_SHIFT_MAX = 24.0
ROUTE_STEP = 6.0
TILE = 2.0
NO_TEXTURE = 0xFFFF
NO_WATER = 255
LAND, WATER, BLOCKED, SHALLOW = 0, 1, 2, 3
SCRIPT_FOLDERS = ("RM3", "RM2", "RM")
INCLUDES = {"mercenaries.xs", "ypasianinclude.xs", "ypkothinclude.xs"}
GROUP = "Random Maps"
DEFAULT_PLAYERS = 2
DEFAULT_SEED = 1
MAX_PLAYERS = 8
ELEVATION_FREQUENCY = 0.25
PLACEMENT_TRIES = 80
LOCATION_SLACK = 3.0
INFLUENCE_WEIGHT = 1.6
TREE_SPACING = 3.0
WATER_ALPHA = 200
SHALLOW_DEPTH = 0.35
BANK_SLOPE = 0.8
CLIFF_BLEND = 1.0
RAMP_BLEND = 6.0
DEFAULT_SIDE_HEIGHT = 1.5
BEACH_LIMIT = 12.0
FLAT_PROBE_MIP = 3
FLAT_SPREAD = 1.0
CIVS = ["Spanish", "British", "French", "Portuguese", "Dutch", "Russians", "Germans", "Ottomans", "XPIroquois", "XPSioux",
        "XPAztec", "Japanese", "Chinese", "Indians"]
DEFAULT_TERRAIN = "great_plains\\ground1_gp"
LIBRARY_SOURCES = {
    "terraintypes": ["art/terrain/terraintypes.xml.xmb", "art/terrain/terraintypes2.xml.xmb"],
    "forests": ["data/forest.xml.xmb", "data/forest2.xml.xmb"],
    "cliffs": ["data/clifftypes.xml.xmb", "data/clifftypes2.xml.xmb"],
    "waters": ["data/waterbodies.xml.xmb", "data/waterbodies2.xml.xmb"],
}
MIX_GLOB = "art/terrain/mix/*.xml.xmb"
IGNORED = re.compile(r"^rm(SetStatusText|EchoInfo|EchoError|EchoWarning|SetWindMagnitude|SetGlobalRain|SetGlobalSnow|"
                     r"SetGlobalStormLength|SetOceanReveal|SetNuggetDifficulty|SetHomeCity\w*|"
                     r"\w*Trigger\w*|SetAreaWarnFailure|SetAreaEdgeFilling|SetTeamSpacingModifier|RiverSetBankNoiseParams|"
                     r"RiverSetConnections|RiverConnectRiver|RiverReveal|SetObjectDefGarrisonStartingUnits|SetAreaReveal|"
                     r"SetMapClustering\w*|PlaceMapClusters|\w*Connection\w*|SetVPFile|SetGaiaCiv|SetIgnoreForceToGaia)$")


class RandomMapError(Exception):
    pass


def smoothstep(edge0, edge1, x):
    if edge1 <= edge0:
        return (x >= edge1).astype(np.float32)
    t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def distance_field(mask):
    mask = np.asarray(mask, dtype=bool)
    if not mask.any():
        return np.full(mask.shape, np.float32(1e9), dtype=np.float32)
    if ndimage is not None:
        return ndimage.distance_transform_edt(~mask).astype(np.float32)
    return numpy_distance_field(mask)


def numpy_distance_field(mask):
    rows, cols = mask.shape
    big = rows + cols + 10
    index = np.arange(cols)
    before = np.maximum.accumulate(np.where(mask, index[None, :], -big), axis=1)
    after = np.minimum.accumulate(np.where(mask, index[None, :], 2 * big)[:, ::-1], axis=1)[:, ::-1]
    column = np.minimum(index[None, :] - before, after - index[None, :]).astype(np.float32)
    column2 = column * column
    offsets = np.arange(rows, dtype=np.float32)
    square = (offsets[:, None] - offsets[None, :]) ** 2
    out = np.empty(mask.shape, dtype=np.float32)
    chunk = max(1, 2_000_000 // max(1, rows * rows))
    for start in range(0, cols, chunk):
        stop = min(cols, start + chunk)
        out[:, start:stop] = np.min(square[:, :, None] + column2[None, :, start:stop], axis=1)
    return np.sqrt(out)


def fbm(shape, frequency, octaves, persistence, rng):
    width, depth = shape
    total = np.zeros(shape, dtype=np.float32)
    amplitude = 1.0
    norm = 0.0
    for octave in range(max(1, min(8, int(octaves)))):
        step = max(1e-3, frequency * (2 ** octave))
        lattice = rng.random((int(width * step) + 3, int(depth * step) + 3), dtype=np.float32)
        x = np.arange(width) * step + rng.random()
        z = np.arange(depth) * step + rng.random()
        x0 = np.floor(x).astype(int)
        z0 = np.floor(z).astype(int)
        tx = x - x0
        tz = z - z0
        tx = (tx * tx * (3 - 2 * tx))[:, None]
        tz = (tz * tz * (3 - 2 * tz))[None, :]
        a = lattice[x0][:, z0]
        b = lattice[x0 + 1][:, z0]
        c = lattice[x0][:, z0 + 1]
        d = lattice[x0 + 1][:, z0 + 1]
        total += ((a * (1 - tx) + b * tx) * (1 - tz) + (c * (1 - tx) + d * tx) * tz) * amplitude
        norm += amplitude
        amplitude *= max(0.0, persistence)
    return total / max(norm, 1e-6)


def uniform_rank(values):
    flat = values.ravel()
    ranks = np.empty(flat.size, dtype=np.float32)
    ranks[np.argsort(flat, kind="stable")] = np.arange(flat.size, dtype=np.float32) / max(1, flat.size)
    return ranks.reshape(values.shape)


def vertex_mask(tile_mask, every=True):
    padded = np.pad(tile_mask, 1, mode="edge")
    parts = (padded[:-1, :-1], padded[1:, :-1], padded[:-1, 1:], padded[1:, 1:])
    if every:
        return parts[0] & parts[1] & parts[2] & parts[3]
    return parts[0] | parts[1] | parts[2] | parts[3]


def box_blur(values, radius):
    radius = int(radius)
    if radius < 1:
        return values
    out = values.astype(np.float64)
    size = 2 * radius + 1
    for axis in (0, 1):
        pad = [(radius, radius) if a == axis else (0, 0) for a in (0, 1)]
        total = np.cumsum(np.pad(out, pad, mode="edge"), axis=axis)
        total = np.concatenate([np.zeros_like(np.take(total, [0], axis=axis)), total], axis=axis)
        count = out.shape[axis]
        out = (np.take(total, np.arange(size, size + count), axis=axis) - np.take(total, np.arange(count), axis=axis)) / size
    return out.astype(np.float32)


def tile_average(vertices):
    return (vertices[:-1, :-1] + vertices[1:, :-1] + vertices[:-1, 1:] + vertices[1:, 1:]) * 0.25


def texture_key(name):
    return name.replace("\\", "/").strip().lower()


def flat_texture(archive_set, key):
    entry = archive_set.get(f"art/terrain/{key}.ddt")
    if entry is None:
        return False
    try:
        data = entry.read()
        info = ddt.parse(data)
        image = ddt.decode_face(data, info, min(FLAT_PROBE_MIP, info.mip_count - 1))
    except (ddt.DdtError, OSError, ValueError):
        return False
    spread = np.asarray(image.convert("RGB"), dtype=np.float32).reshape(-1, 3).std(axis=0).max()
    return float(spread) < FLAT_SPREAD


def number(value, default=0.0):
    try:
        return float(value)
    except (TypeError, ValueError):
        return default


def snake(name):
    name = re.sub(r"(.)([A-Z][a-z]+)", r"\1_\2", name)
    return re.sub(r"([a-z0-9])([A-Z])", r"\1_\2", name).lower()


class PointIndex:
    CELL = 8.0

    def __init__(self):
        self.cells = defaultdict(list)
        self.points = []

    def add(self, x, z):
        self.cells[(int(x // self.CELL), int(z // self.CELL))].append((x, z))
        self.points.append((x, z))

    def near(self, x, z, distance):
        if not self.points or distance <= 0:
            return False
        reach = int(distance // self.CELL) + 1
        cx = int(x // self.CELL)
        cz = int(z // self.CELL)
        limit = distance * distance
        cells = self.cells
        for i in range(cx - reach, cx + reach + 1):
            for j in range(cz - reach, cz + reach + 1):
                for px, pz in cells.get((i, j), ()):
                    if (px - x) * (px - x) + (pz - z) * (pz - z) < limit:
                        return True
        return False


@dataclass
class Mix:
    textures: list
    weights: list
    frequency: float
    octaves: int
    persistence: float


@dataclass
class Forest:
    name: str
    floor: str
    floormix: str
    density: float
    protos: list
    underbrush: list


@dataclass
class WaterBody:
    name: str
    kind: str
    color: tuple
    depth: float
    bottom: str
    bank: str
    outerbank: str
    beach: list
    shallow: bool


class TerrainLibrary:
    def __init__(self, sources, archive_set, catalog):
        self.archive_set = archive_set
        self._flat = {}
        self.kinds = {}
        self.mixes = {}
        self.forests = {}
        self.cliffs = {}
        self.waters = {}
        self.catalog = catalog
        self.protos = {}
        for relative in LIBRARY_SOURCES["terraintypes"]:
            root = self._xml(sources, relative)
            if root is None:
                continue
            for kind in root.iter("type"):
                for subtype in kind.iter("subtype"):
                    if subtype.text and subtype.text.strip():
                        self.kinds.setdefault(texture_key(subtype.text), kind.get("name", ""))
        for entry in archive_set.glob(MIX_GLOB):
            name = entry.path.replace("\\", "/").rsplit("/", 1)[-1][:-len(".xml.xmb")].lower()
            try:
                root = xmb.decode(entry.read()).root
            except xmb.XmbError as error:
                log.debug("mix %s unreadable: %s", entry.path, error)
                continue
            paint = root.find("paint")
            if paint is None:
                continue
            textures = [(texture.text or "").strip() for texture in paint.iter("texture") if (texture.text or "").strip()]
            weights = [max(0.0, number(texture.get("weight"), 1.0)) for texture in paint.iter("texture") if (texture.text or "").strip()]
            if textures:
                self.mixes[name] = Mix(textures, weights, number(paint.get("freq"), 0.1), int(number(paint.get("octaves"), 3)),
                                       number(paint.get("persistence"), 0.5))
        for relative in LIBRARY_SOURCES["forests"]:
            root = self._xml(sources, relative)
            if root is None:
                continue
            for forest in root.iter("forest"):
                protos = [(p.text or "").strip() for p in forest.iter("protounit") if (p.text or "").strip()]
                brush = [(number(u.get("prob"), 0.5), (u.text or "").strip()) for u in forest.iter("underbrushobj") if (u.text or "").strip()]
                self.forests[forest.get("name", "").lower()] = Forest(forest.get("name", ""), forest.get("floor", ""), forest.get("floormix", ""),
                                                                     number(forest.get("density"), 0.5), protos, brush)
        for relative in LIBRARY_SOURCES["cliffs"]:
            root = self._xml(sources, relative)
            if root is None:
                continue
            for cliff in root.iter("cliff"):
                texturing = cliff.find("texturing")
                parts = {}
                if texturing is not None:
                    for key in ("top", "topedge", "side", "edge", "bottomedge", "piecetex"):
                        child = texturing.find(key)
                        if child is not None and (child.text or "").strip():
                            parts[key] = child.text.strip()
                self.cliffs[cliff.get("name", "").lower()] = parts
        for relative in LIBRARY_SOURCES["waters"]:
            root = self._xml(sources, relative)
            if root is None:
                continue
            for body in root:
                name = body.get("name")
                if not name:
                    continue
                color = tuple(int(number(c, 64)) for c in (body.get("color") or "40 60 90").split()[:3])
                if len(color) != 3:
                    color = (40, 60, 90)
                beach = []
                for placement in body.iter("beachtextureplacement"):
                    for texture in placement.iter("texture"):
                        if (texture.text or "").strip():
                            beach.append((number(texture.get("distance"), 2.0), number(texture.get("variance"), 0.0), texture.text.strip()))
                depth = number(body.get("depth"), 3.0)
                self.waters[name.lower()] = WaterBody(name, body.tag, color, depth, body.get("bottom", ""), body.get("bank", ""),
                                                      body.get("outerbank", ""), sorted(beach), depth < 1.0)
        self._stand_in_beaches()

    def is_flat(self, name):
        key = texture_key(name)
        if key not in self._flat:
            self._flat[key] = flat_texture(self.archive_set, key)
        return self._flat[key]

    def _stand_in_beaches(self):
        for body in self.waters.values():
            if not any(self.is_flat(texture) for _, _, texture in body.beach):
                continue
            spare = [name for name in (body.bank, body.outerbank, body.bottom) if name and not self.is_flat(name)]
            beach = []
            for meters, variance, texture in body.beach:
                if spare and self.is_flat(texture):
                    texture = spare.pop(0)
                beach.append((meters, variance, texture))
            log.debug("water %s: flat beach textures stand in as %s", body.name, [item[2] for item in beach])
            body.beach = beach

    @staticmethod
    def _xml(sources, relative):
        try:
            root, _ = sources.xml(relative)
            return root
        except (OSError, xmb.XmbError, ET.ParseError) as error:
            log.debug("random map data %s unreadable: %s", relative, error)
            return None

    def known(self, name):
        return self.catalog is not None and name.lower() in self.catalog.units

    def proto(self, name):
        key = name.lower()
        found = self.protos.get(key)
        if found is not None:
            return found
        unit = self.catalog.units.get(key) if self.catalog is not None else None
        if unit is None:
            found = (name, frozenset({key, "all"}), False, 1.0)
        else:
            types = {key, "all"} | {(t.text or "").strip().lower() for t in unit.iter("unittype") if t.text}
            movement = unit.find("movementtype")
            radius = unit.find("obstructionradiusx")
            found = (unit.get("name", name), frozenset(types), movement is not None and (movement.text or "").strip().lower() == "water",
                     number(radius.text if radius is not None else None, 1.0))
        self.protos[key] = found
        return found


@dataclass
class Area:
    id: int
    name: str
    parent: int
    size: tuple = (0.01, 0.01)
    location: tuple = None
    loc_player: int = 0
    loc_team: int = -1
    coherence: float = 0.0
    blobs: tuple = (1, 1)
    blob_distance: tuple = (0.0, 0.0)
    smooth: float = 3.0
    terrain: str = None
    mix: str = None
    layers: list = field(default_factory=list)
    base_height: float = None
    height_blend: int = 1
    elevation: dict = field(default_factory=dict)
    water: str = None
    cliff: str = None
    cliff_edge: tuple = (1, 1.0)
    cliff_height: tuple = (4.0, 0.0, 0.5)
    cliff_paint: tuple = (True, True, True, DEFAULT_SIDE_HEIGHT, True)
    forest: str = None
    forest_density: float = None
    underbrush: float = 0.0
    constraints: list = field(default_factory=list)
    classes: list = field(default_factory=list)
    influences: list = field(default_factory=list)
    obey_circle: bool = True
    built: bool = False
    mask: object = None
    tile_count: int = 0


@dataclass
class ObjectDef:
    id: int
    name: str
    items: list = field(default_factory=list)
    min_distance: float = 0.0
    max_distance: float = 0.0
    constraints: list = field(default_factory=list)
    classes: list = field(default_factory=list)
    herd: bool = False
    overlap: bool = False
    starting_units: bool = False
    placed: list = field(default_factory=list)
    trade_route: int = -1


@dataclass
class Constraint:
    id: int
    name: str
    kind: str
    args: tuple

    def static_mask(self, gen):
        return gen.constraint_mask(self, objects=False)

    def area_mask(self, gen):
        return gen.constraint_mask(self, objects=True)

    def point_ok(self, gen, x, z):
        if self.kind == "type":
            index = gen.type_index.get(self.args[0])
            return index is None or not index.near(x, z, self.args[1])
        if self.kind == "class":
            index = gen.class_points.get(self.args[0])
            return index is None or not index.near(x, z, self.args[1])
        return True


class Generator:
    def __init__(self, library, players=DEFAULT_PLAYERS, seed=DEFAULT_SEED, label="map"):
        self.cliff_types = []
        self.lib = library
        self.label = label
        self.players = max(1, min(MAX_PLAYERS, int(players)))
        self.rng = random.Random(seed)
        self.np_rng = np.random.default_rng(seed)
        self.unknown = Counter()
        self.warnings = Counter()
        self.methods = {}
        self.width = self.depth = 0
        self.size_x = self.size_z = 0.0
        self.sea_level = 0.0
        self.sea_type = None
        self.sea_floods = False
        self.base_mix = None
        self.map_types = set()
        self.world_circle = False
        self.map_elevation = None
        self.map_blend = 0
        self.areas = []
        self.areas_built = []
        self.area_names = {}
        self.classes = []
        self.class_names = {}
        self.class_area_masks = {}
        self.class_points = {}
        self.class_versions = Counter()
        self.constraints = []
        self.constraint_names = {}
        self.defs = []
        self.objects = []
        self.type_index = {}
        self.object_version = 0
        self.terrain_version = 0
        self.route_version = 0
        self.routes = []
        self.route_mask = None
        self.rivers = []
        self.groupings = []
        self.grouping_dirs = []
        self.grouping_files = {}
        self.mercs = []
        self.closest = []
        self.player_locs = {}
        self.player_areas = {}
        self.teams = {}
        self.placement_team = -1
        self.section = (0.0, 1.0)
        self.placement_area = None
        self.cache = {}
        self.palette = []
        self.palette_ids = {}
        self.water_names = []
        self.water_ids = {}
        team_size = (self.players + 1) // 2
        for player in range(1, self.players + 1):
            self.teams[player] = (player - 1) // team_size if self.players > 1 else 0
        self.allocate(200.0, 200.0)

    def constant(self, name):
        values = {
            "cNumberNonGaiaPlayers": self.players,
            "cNumberPlayers": self.players + 1,
            "cNumberTeams": len(set(self.teams.values())),
            "cMapSize": 0,
            "cOriginVector": (0.0, 0.0, 0.0),
            "cInvalidVector": (-1.0, -1.0, -1.0),
            "cElevNormal": 0, "cElevTurbulence": 1, "cElevFractalSum": 2, "cElevFractal": 2,
            "cClusterLand": 0, "cClusterWater": 1, "cClusterShallowWater": 2, "cClusterEverywhere": 3,
            "cConnectAreas": 0, "cConnectPlayers": 1, "cConnectAllies": 2, "cConnectEnemies": 3,
        }
        if name in values:
            return values[name]
        raise KeyError(name)

    def warn(self, text):
        self.warnings[text] += 1
        if self.warnings[text] == 1:
            log.debug("random map %s: %s", self.label, text)

    def call(self, name, args):
        method = self.methods.get(name)
        if method is None:
            target = getattr(self, "api_" + snake(name[2:]), None) if name.startswith("rm") else None
            if target is None:
                if not IGNORED.match(name):
                    self.unknown[name] += 1
                return 0
            limit = sum(1 for p in inspect.signature(target).parameters.values() if p.kind == p.POSITIONAL_OR_KEYWORD)
            method = (target, limit)
            self.methods[name] = method
        target, limit = method
        try:
            result = target(*args[:limit])
        except (TypeError, ValueError, IndexError, KeyError, ZeroDivisionError, OverflowError) as error:
            self.warn(f"{name}{tuple(args)} failed: {error}")
            return 0
        return 0 if result is None else result

    def allocate(self, size_x, size_z):
        self.width = max(16, int(round(size_x / TILE)))
        self.depth = max(16, int(round(size_z / TILE)))
        self.size_x = self.width * TILE
        self.size_z = self.depth * TILE
        shape = (self.width, self.depth)
        self.tex = np.zeros(shape, dtype=np.int32)
        self.kind = np.full(shape, LAND, dtype=np.int8)
        self.heights = np.zeros((self.width + 1, self.depth + 1), dtype=np.float32)
        self.water_body = np.full(shape, -1, dtype=np.int16)
        self.water_level = np.full(shape, np.nan, dtype=np.float32)
        self.route_mask = np.zeros(shape, dtype=bool)
        self.forest_floor = np.zeros(shape, dtype=bool)
        ii, jj = np.meshgrid(np.arange(self.width), np.arange(self.depth), indexing="ij")
        self.center_x = ((ii + 0.5) * TILE).astype(np.float32)
        self.center_z = ((jj + 0.5) * TILE).astype(np.float32)
        self.palette = []
        self.palette_ids = {}
        self.tex[:] = self.texture_id(DEFAULT_TERRAIN)
        self.cache.clear()
        self.terrain_version += 1

    def texture_id(self, name):
        key = texture_key(name)
        found = self.palette_ids.get(key)
        if found is None:
            found = len(self.palette)
            self.palette.append(key)
            self.palette_ids[key] = found
        return found

    def water_id(self, body):
        found = self.water_ids.get(body.name.lower())
        if found is None:
            found = len(self.water_names)
            self.water_names.append(body.name)
            self.water_ids[body.name.lower()] = found
        return found

    def noise(self, shape, frequency, octaves, persistence):
        seed = self.rng.randrange(1 << 30)
        return fbm(shape, frequency, octaves, persistence, np.random.default_rng(seed))

    def fraction_to_tile(self, xf, zf):
        i = int(min(self.width - 1, max(0, math.floor(xf * self.width))))
        j = int(min(self.depth - 1, max(0, math.floor(zf * self.depth))))
        return i, j

    def tile_index_of(self, x, z):
        i = int(min(self.width - 1, max(0, math.floor(x / TILE))))
        j = int(min(self.depth - 1, max(0, math.floor(z / TILE))))
        return i, j

    def height_at(self, x, z):
        gx = min(self.width - 1e-4, max(0.0, x / TILE))
        gz = min(self.depth - 1e-4, max(0.0, z / TILE))
        i, j = int(gx), int(gz)
        tx, tz = gx - i, gz - j
        h = self.heights
        a = h[i, j] * (1 - tx) + h[i + 1, j] * tx
        b = h[i, j + 1] * (1 - tx) + h[i + 1, j + 1] * tx
        return float(a * (1 - tz) + b * tz)

    def land_passable(self):
        return (self.kind == LAND) | (self.kind == SHALLOW)

    def water_passable(self):
        return (self.kind == WATER) | (self.kind == SHALLOW)

    def cached_distance(self, key, version, builder):
        entry = self.cache.get(key)
        if entry is not None and entry[0] == version:
            return entry[1]
        field_ = distance_field(builder()) * TILE
        self.cache[key] = (version, field_)
        return field_

    def class_mask(self, class_id, objects):
        mask = self.class_area_masks.get(class_id)
        mask = np.zeros((self.width, self.depth), dtype=bool) if mask is None else mask.copy()
        if objects:
            points = self.class_points.get(class_id)
            if points is not None:
                for x, z in points.points:
                    mask[self.tile_index_of(x, z)] = True
        return mask

    def type_mask(self, type_name):
        mask = np.zeros((self.width, self.depth), dtype=bool)
        index = self.type_index.get(type_name)
        if index is not None:
            for x, z in index.points:
                mask[self.tile_index_of(x, z)] = True
        return mask

    def constraint_mask(self, constraint, objects):
        kind, args = constraint.kind, constraint.args
        if kind == "class":
            class_id, distance = args
            version = (self.class_versions[("area", class_id)], self.class_versions[("objects", class_id)] if objects else 0)
            field_ = self.cached_distance(("class", class_id, objects), version, lambda: self.class_mask(class_id, objects))
            return field_ >= distance
        if kind == "type":
            if not objects:
                return None
            type_name, distance = args
            field_ = self.cached_distance(("type", type_name), self.object_version, lambda: self.type_mask(type_name))
            return field_ >= distance
        if kind in ("terrain", "terrain_max"):
            terrain, passable, distance = args
            if terrain.startswith("water"):
                feature_builder = (lambda: self.water_passable()) if passable else (lambda: ~self.water_passable())
            else:
                feature_builder = (lambda: self.land_passable()) if passable else (lambda: ~self.land_passable())
            field_ = self.cached_distance(("terrain", terrain, passable), self.terrain_version, feature_builder)
            if kind == "terrain":
                return field_ >= max(distance, 0.5)
            return field_ <= distance
        if kind == "box":
            x0, z0, x1, z1 = args
            fx = self.center_x / self.size_x
            fz = self.center_z / self.size_z
            return (fx >= min(x0, x1)) & (fx <= max(x0, x1)) & (fz >= min(z0, z1)) & (fz <= max(z0, z1))
        if kind == "pie":
            xf, zf, inner, outer, start, end = args
            dx = self.center_x - xf * self.size_x
            dz = self.center_z - zf * self.size_z
            radius = np.sqrt(dx * dx + dz * dz)
            mask = (radius >= inner) & (radius <= outer)
            span = (end - start) % (2 * math.pi)
            if abs(end - start) > 1e-6 and span > 1e-6 and abs(span - 2 * math.pi) > 1e-6:
                angle = np.mod(np.arctan2(dx, dz) - start, 2 * math.pi)
                mask &= angle <= span
            return mask
        if kind == "corner":
            corner, outside = args
            dx = self.center_x / self.size_x - 0.5
            dz = self.center_z / self.size_z - 0.5
            radial = np.sqrt(dx * dx + dz * dz) > 0.5
            quadrant = [(dx < 0) & (dz < 0), (dx < 0) & (dz >= 0), (dx >= 0) & (dz >= 0), (dx >= 0) & (dz < 0)][int(corner) % 4]
            return quadrant & (radial if outside else ~radial)
        if kind == "route":
            distance = args[0]
            field_ = self.cached_distance(("route",), self.route_version, lambda: self.route_mask)
            return field_ >= distance
        if kind in ("area", "area_distance", "area_max"):
            area = self.areas[args[0]] if 0 <= args[0] < len(self.areas) else None
            if area is None or area.mask is None:
                return np.zeros((self.width, self.depth), dtype=bool) if kind != "area_distance" else None
            if kind == "area":
                return area.mask
            field_ = self.cached_distance(("area", area.id), 0, lambda: area.mask)
            return field_ >= args[1] if kind == "area_distance" else field_ <= args[1]
        if kind == "max_height":
            return tile_average(self.heights) <= args[0]
        if kind == "edge":
            distance = args[0]
            edge = np.minimum(np.minimum(self.center_x, self.size_x - self.center_x), np.minimum(self.center_z, self.size_z - self.center_z))
            return edge >= distance
        return None

    def combined_mask(self, constraints, objects):
        mask = np.ones((self.width, self.depth), dtype=bool)
        for constraint in constraints:
            part = constraint.area_mask(self) if objects else constraint.static_mask(self)
            if part is not None:
                mask &= part
        return mask

    def circle_mask(self):
        dx = self.center_x / self.size_x - 0.5
        dz = self.center_z / self.size_z - 0.5
        return dx * dx + dz * dz <= 0.25

    def api_set_map_size(self, x, z=None):
        self.allocate(float(x), float(z if z is not None else x))

    def api_get_map_x_size(self):
        return self.size_x

    def api_get_map_z_size(self):
        return self.size_z

    def api_set_sea_level(self, height):
        self.sea_level = float(height)

    def api_set_sea_type(self, name):
        body = self.lib.waters.get(str(name).lower())
        if body is None:
            self.warn(f"unknown sea type {name!r}")
        self.sea_type = body

    def api_set_base_terrain_mix(self, name):
        self.base_mix = str(name)

    def api_set_map_type(self, name):
        self.map_types.add(str(name).lower())

    def api_is_map_type(self, name):
        return str(name).lower() in self.map_types

    def api_set_world_circle_constraint(self, value):
        self.world_circle = bool(value)

    def api_enable_local_water(self, value):
        return None

    def api_set_map_elevation_parameters(self, kind=1, frequency=0.1, octaves=4, persistence=0.5, variation=2.0):
        self.map_elevation = (float(frequency), int(octaves), float(persistence), float(variation))

    def api_set_map_elevation_height_blend(self, passes):
        self.map_blend = int(passes)

    def api_terrain_initialize(self, name="", height=None):
        name = str(name)
        self.kind[:] = LAND
        self.water_body[:] = -1
        self.water_level[:] = np.nan
        self.sea_floods = name.lower() == "water"
        if self.sea_floods:
            body = self.sea_type or self.lib.waters.get("new england lake")
            self.kind[:] = WATER
            if body is not None:
                self.water_body[:] = self.water_id(body)
                self.water_level[:] = self.sea_level
                self.tex[:] = self.texture_id(body.bottom or DEFAULT_TERRAIN)
                floor = self.sea_level - body.depth
            else:
                floor = self.sea_level - 3.0
            self.heights[:] = floor if height is None else min(float(height), floor)
        else:
            self.heights[:] = 0.0 if height is None else float(height)
            mix = self.lib.mixes.get(self.base_mix.lower()) if self.base_mix else None
            if mix is not None:
                self.paint_mix(np.ones((self.width, self.depth), dtype=bool), mix)
            elif name in self.lib.mixes or name.lower() in self.lib.mixes:
                self.paint_mix(np.ones((self.width, self.depth), dtype=bool), self.lib.mixes[name.lower()])
            else:
                self.tex[:] = self.texture_id(name or DEFAULT_TERRAIN)
        if self.map_elevation is not None:
            frequency, octaves, persistence, variation = self.map_elevation
            noise = self.noise(self.heights.shape, frequency * ELEVATION_FREQUENCY, octaves, persistence)
            land = vertex_mask(self.kind == LAND, every=False)
            self.heights += np.where(land, np.abs(noise - 0.5) * 2.0 * variation, 0.0).astype(np.float32)
        for _ in range(max(0, self.map_blend)):
            self.blur(np.ones(self.heights.shape, dtype=bool))
        self.terrain_version += 1

    def blur(self, where):
        h = self.heights
        padded = np.pad(h, 1, mode="edge")
        average = (padded[:-2, 1:-1] + padded[2:, 1:-1] + padded[1:-1, :-2] + padded[1:-1, 2:] + 4 * h) / 8.0
        self.heights = np.where(where, average, h).astype(np.float32)

    def paint_mix(self, mask, mix):
        key = ("mixnoise", id(mix))
        noise = self.cache.get(key)
        if noise is None:
            noise = uniform_rank(self.noise((self.width, self.depth), mix.frequency, mix.octaves, mix.persistence))
            self.cache[key] = noise
        weights = np.array(mix.weights, dtype=np.float64)
        if weights.sum() <= 0:
            weights = np.ones(len(mix.textures))
        thresholds = np.cumsum(weights) / weights.sum()
        choice = np.minimum(np.searchsorted(thresholds, noise, side="right"), len(mix.textures) - 1)
        ids = np.array([self.texture_id(t) for t in mix.textures], dtype=np.int32)
        self.tex[mask] = ids[choice][mask]

    def paint_named(self, mask, name):
        mix = self.lib.mixes.get(str(name).lower())
        if mix is not None:
            self.paint_mix(mask, mix)
        else:
            self.tex[mask] = self.texture_id(name)

    def api_x_fraction_to_meters(self, value):
        return float(value) * self.size_x

    def api_z_fraction_to_meters(self, value):
        return float(value) * self.size_z

    def api_x_meters_to_fraction(self, value):
        return float(value) / self.size_x

    def api_z_meters_to_fraction(self, value):
        return float(value) / self.size_z

    def api_x_tiles_to_fraction(self, value):
        return float(value) / self.width

    def api_z_tiles_to_fraction(self, value):
        return float(value) / self.depth

    def api_x_fraction_to_tiles(self, value):
        return float(value) * self.width

    def api_z_fraction_to_tiles(self, value):
        return float(value) * self.depth

    def api_area_tiles_to_fraction(self, value):
        return float(value) / (self.width * self.depth)

    def api_area_fraction_to_tiles(self, value):
        return float(value) * self.width * self.depth

    def api_degrees_to_radians(self, value):
        return math.radians(float(value))

    def api_rand_int(self, low, high):
        low, high = int(low), int(high)
        if high < low:
            low, high = high, low
        return self.rng.randint(low, high)

    def api_rand_float(self, low, high):
        return self.rng.uniform(float(low), float(high))

    def api_get_civ_id(self, name):
        lowered = [civ.lower() for civ in CIVS]
        key = str(name).lower()
        return lowered.index(key) if key in lowered else 100 + int(hashlib.sha1(key.encode()).hexdigest()[:4], 16)

    def api_set_lighting_set(self, name):
        self.lighting_set = str(name)
        return True

    def api_allocate_sub_civs(self, count):
        self.sub_civs = [-1] * max(0, int(count))
        return True

    def api_set_sub_civ(self, index, name):
        index = int(index)
        if not hasattr(self, "sub_civs"):
            self.sub_civs = []
        while len(self.sub_civs) <= index:
            self.sub_civs.append(-1)
        self.sub_civs[index] = self.api_get_civ_id(name)
        return True

    def api_get_player_civ(self, player):
        return 1 if int(player) > 0 else -1

    def api_get_player_team(self, player):
        return self.teams.get(int(player), -1)

    def api_get_number_players_on_team(self, team):
        return sum(1 for value in self.teams.values() if value == int(team))

    def api_get_nomad_start(self):
        return False

    def api_get_is_koth(self):
        return False

    def api_get_is_fog_of_war(self):
        return True

    def placing(self):
        return [p for p in range(1, self.players + 1) if self.placement_team < 0 or self.teams[p] == self.placement_team]

    def api_set_placement_team(self, team):
        self.placement_team = int(team)

    def api_set_placement_section(self, start, end):
        self.section = (float(start), float(end))

    def api_set_player_placement_area(self, x0, z0, x1, z1):
        self.placement_area = (min(float(x0), float(x1)), min(float(z0), float(z1)), max(float(x0), float(x1)), max(float(z0), float(z1)))

    def place_at(self, player, xf, zf, use_area=False):
        if use_area and self.placement_area is not None:
            x0, z0, x1, z1 = self.placement_area
            xf = x0 + min(1.0, max(0.0, xf)) * (x1 - x0)
            zf = z0 + min(1.0, max(0.0, zf)) * (z1 - z0)
        self.player_locs[player] = (min(0.98, max(0.02, xf)), min(0.98, max(0.02, zf)))

    def api_place_players_circular(self, low, high=None, variation=0.0):
        low = float(low)
        high = float(high if high is not None else low)
        players = self.placing()
        start, end = self.section
        if end <= start:
            end += 1.0
        count = len(players)
        for index, player in enumerate(players):
            fraction = start + (index + 0.5) * (end - start) / max(1, count)
            angle = 2 * math.pi * fraction + self.rng.uniform(-float(variation), float(variation))
            radius = self.rng.uniform(min(low, high), max(low, high))
            self.place_at(player, 0.5 + radius * math.sin(angle), 0.5 + radius * math.cos(angle), True)
        return True

    def api_place_players_square(self, distance, variation=0.0, spacing=0.0):
        return self.api_place_players_circular(distance, distance, 0.0)

    def api_place_players_line(self, x1, z1, x2, z2, variation=0.0, spacing=0.0):
        players = self.placing()
        count = len(players)
        for index, player in enumerate(players):
            t = 0.5 if count == 1 else index / (count - 1)
            self.place_at(player, float(x1) + (float(x2) - float(x1)) * t, float(z1) + (float(z2) - float(z1)) * t)
        return True

    def api_place_player(self, player, xf, zf):
        player = int(player)
        if 1 <= player <= self.players:
            self.place_at(player, float(xf), float(zf))
        return True

    def player_loc(self, player):
        player = int(player)
        if player not in self.player_locs:
            self.default_placement()
        return self.player_locs.get(player, (0.5, 0.5))

    def default_placement(self):
        for index, player in enumerate(range(1, self.players + 1)):
            if player not in self.player_locs:
                angle = 2 * math.pi * (index + 0.5) / self.players
                self.player_locs[player] = (0.5 + 0.35 * math.sin(angle), 0.5 + 0.35 * math.cos(angle))

    def api_player_loc_x_fraction(self, player):
        return self.player_loc(player)[0]

    def api_player_loc_z_fraction(self, player):
        return self.player_loc(player)[1]

    def api_set_player_area(self, player, area_id):
        self.player_areas[int(player)] = int(area_id)

    def api_define_class(self, name):
        key = str(name).lower()
        if key not in self.class_names:
            self.class_names[key] = len(self.classes)
            self.classes.append(str(name))
        return self.class_names[key]

    def api_class_id(self, name):
        return self.api_define_class(name)

    def add_constraint(self, name, kind, args):
        key = str(name)
        if key in self.constraint_names:
            return self.constraint_names[key]
        constraint = Constraint(len(self.constraints), key, kind, args)
        self.constraints.append(constraint)
        self.constraint_names[key] = constraint.id
        return constraint.id

    def constraint(self, constraint_id):
        index = int(constraint_id)
        return self.constraints[index] if 0 <= index < len(self.constraints) else None

    def api_create_class_distance_constraint(self, name, class_id, distance):
        return self.add_constraint(name, "class", (int(class_id), float(distance)))

    def api_create_type_distance_constraint(self, name, type_name, distance):
        return self.add_constraint(name, "type", (str(type_name).lower(), float(distance)))

    def api_create_terrain_distance_constraint(self, name, terrain, passable, distance):
        return self.add_constraint(name, "terrain", (str(terrain).lower(), bool(passable), float(distance)))

    def api_create_terrain_max_distance_constraint(self, name, terrain, passable, distance):
        return self.add_constraint(name, "terrain_max", (str(terrain).lower(), bool(passable), float(distance)))

    def api_create_box_constraint(self, name, x0, z0, x1, z1, buffer=0.0):
        return self.add_constraint(name, "box", (float(x0), float(z0), float(x1), float(z1)))

    def api_create_pie_constraint(self, name, xf, zf, inner, outer, start, end, buffer=0.0):
        return self.add_constraint(name, "pie", (float(xf), float(zf), float(inner), float(outer), float(start), float(end)))

    def api_create_corner_constraint(self, name, corner, outside=True):
        return self.add_constraint(name, "corner", (int(corner), bool(outside)))

    def api_create_trade_route_distance_constraint(self, name, distance):
        return self.add_constraint(name, "route", (float(distance),))

    def api_create_area_constraint(self, name, area_id):
        return self.add_constraint(name, "area", (int(area_id),))

    def api_create_area_distance_constraint(self, name, area_id, distance):
        return self.add_constraint(name, "area_distance", (int(area_id), float(distance)))

    def api_create_area_max_distance_constraint(self, name, area_id, distance):
        return self.add_constraint(name, "area_max", (int(area_id), float(distance)))

    def api_create_max_height_constraint(self, name, height):
        return self.add_constraint(name, "max_height", (float(height),))

    def api_create_edge_distance_constraint(self, name, distance=0.0, *_):
        return self.add_constraint(name, "edge", (float(distance),))

    def api_create_hcgp_constraint(self, name, distance=0.0):
        return self.add_constraint(name, "none", ())

    def api_create_cliff_edge_distance_constraint(self, name, *_):
        return self.add_constraint(name, "none", ())

    def area(self, area_id):
        index = int(area_id)
        return self.areas[index] if 0 <= index < len(self.areas) else None

    def api_create_area(self, name, parent=-1):
        area = Area(len(self.areas), str(name), int(parent))
        self.areas.append(area)
        self.area_names.setdefault(str(name).lower(), area.id)
        return area.id

    def api_area_id(self, name):
        return self.area_names.get(str(name).lower(), -1)

    def set_area(self, area_id, **values):
        area = self.area(area_id)
        if area is not None:
            for key, value in values.items():
                setattr(area, key, value)

    def api_set_area_size(self, area_id, low, high=None):
        low = float(low)
        high = float(high if high is not None else low)
        self.set_area(area_id, size=(min(low, high), max(low, high)))

    def api_set_area_location(self, area_id, xf, zf):
        self.set_area(area_id, location=(float(xf), float(zf)))

    def api_set_area_loc_player(self, area_id, player):
        self.set_area(area_id, loc_player=int(player))

    def api_set_area_loc_team(self, area_id, team):
        self.set_area(area_id, loc_team=int(team))

    def api_set_area_coherence(self, area_id, value):
        self.set_area(area_id, coherence=min(1.0, max(0.0, float(value))))

    def api_set_area_min_blobs(self, area_id, value):
        area = self.area(area_id)
        if area is not None:
            area.blobs = (int(value), max(int(value), area.blobs[1]))

    def api_set_area_max_blobs(self, area_id, value):
        area = self.area(area_id)
        if area is not None:
            area.blobs = (min(area.blobs[0], int(value)), int(value))

    def api_set_area_min_blob_distance(self, area_id, value):
        area = self.area(area_id)
        if area is not None:
            area.blob_distance = (float(value), max(float(value), area.blob_distance[1]))

    def api_set_area_max_blob_distance(self, area_id, value):
        area = self.area(area_id)
        if area is not None:
            area.blob_distance = (min(area.blob_distance[0], float(value)), float(value))

    def api_set_area_smooth_distance(self, area_id, value):
        self.set_area(area_id, smooth=float(value))

    def api_set_area_terrain_type(self, area_id, name):
        self.set_area(area_id, terrain=str(name))

    def api_set_area_mix(self, area_id, name):
        self.set_area(area_id, mix=str(name))

    def api_add_area_terrain_layer(self, area_id, name, low, high):
        area = self.area(area_id)
        if area is not None:
            area.layers.append((str(name), float(low), float(high)))

    def api_set_area_base_height(self, area_id, value):
        self.set_area(area_id, base_height=float(value))

    def api_set_area_height_blend(self, area_id, value):
        self.set_area(area_id, height_blend=int(value))

    def elevation(self, area_id, key, value):
        area = self.area(area_id)
        if area is not None:
            area.elevation[key] = value

    def api_set_area_elevation_type(self, area_id, value):
        self.elevation(area_id, "type", int(value))

    def api_set_area_elevation_variation(self, area_id, value):
        self.elevation(area_id, "variation", float(value))

    def api_set_area_elevation_min_frequency(self, area_id, value):
        self.elevation(area_id, "frequency", float(value))

    def api_set_area_elevation_octaves(self, area_id, value):
        self.elevation(area_id, "octaves", int(value))

    def api_set_area_elevation_persistence(self, area_id, value):
        self.elevation(area_id, "persistence", float(value))

    def api_set_area_elevation_noise_bias(self, area_id, value):
        self.elevation(area_id, "bias", float(value))

    def api_set_area_elevation_edge_falloff_dist(self, area_id, value):
        self.elevation(area_id, "falloff", float(value))

    def api_set_area_water_type(self, area_id, name):
        body = self.lib.waters.get(str(name).lower())
        if body is None:
            self.warn(f"unknown water type {name!r}")
            return
        self.set_area(area_id, water=body.name.lower())

    def api_set_area_cliff_type(self, area_id, name):
        if str(name).lower() not in self.lib.cliffs:
            self.warn(f"unknown cliff type {name!r}")
        self.set_area(area_id, cliff=str(name).lower())

    def api_set_area_cliff_edge(self, area_id, count, size=1.0, variance=0.0, spacing=1.0, map_edge=0):
        self.set_area(area_id, cliff_edge=(max(1, int(count)), float(size)))

    def api_set_area_cliff_height(self, area_id, height, variance=0.0, ramp=0.5):
        self.set_area(area_id, cliff_height=(float(height), float(variance), float(ramp)))

    def api_set_area_cliff_painting(self, area_id, ground=True, outside=True, side=True, min_side=DEFAULT_SIDE_HEIGHT, inside=True):
        self.set_area(area_id, cliff_paint=(bool(ground), bool(outside), bool(side), float(min_side), bool(inside)))

    def api_set_area_forest_type(self, area_id, name):
        if str(name).lower() not in self.lib.forests:
            self.warn(f"unknown forest type {name!r}")
        self.set_area(area_id, forest=str(name).lower())

    def api_set_area_forest_density(self, area_id, value):
        self.set_area(area_id, forest_density=float(value))

    def api_set_area_forest_underbrush(self, area_id, value):
        self.set_area(area_id, underbrush=float(value))

    def api_set_area_forest_clumpiness(self, area_id, value):
        return None

    def api_add_area_constraint(self, area_id, constraint_id):
        area = self.area(area_id)
        constraint = self.constraint(constraint_id)
        if area is not None and constraint is not None:
            area.constraints.append(constraint)

    def api_add_area_to_class(self, area_id, class_id):
        area = self.area(area_id)
        if area is not None and 0 <= int(class_id) < len(self.classes):
            area.classes.append(int(class_id))
            if area.built and area.mask is not None:
                self.add_area_to_class(area, int(class_id))
        return True

    def api_add_area_influence_point(self, area_id, xf, zf):
        area = self.area(area_id)
        if area is not None:
            area.influences.append((float(xf), float(zf)))

    def api_add_area_influence_segment(self, area_id, x1, z1, x2, z2):
        area = self.area(area_id)
        if area is None:
            return
        length = math.hypot((float(x2) - float(x1)) * self.width, (float(z2) - float(z1)) * self.depth)
        steps = max(1, int(length / 2))
        for step in range(steps + 1):
            t = step / steps
            area.influences.append((float(x1) + (float(x2) - float(x1)) * t, float(z1) + (float(z2) - float(z1)) * t))

    def api_set_area_obey_world_circle_constraint(self, area_id, value):
        self.set_area(area_id, obey_circle=bool(value))

    def api_build_area(self, area_id):
        area = self.area(area_id)
        if area is None:
            return False
        if area.built:
            return area.tile_count > 0
        return self.build_areas([area])[0]

    def api_build_all_areas(self):
        pending = [area for area in self.areas if not area.built]
        if pending:
            self.build_areas(pending)
        return True

    def add_area_to_class(self, area, class_id):
        current = self.class_area_masks.get(class_id)
        self.class_area_masks[class_id] = area.mask.copy() if current is None else (current | area.mask)
        self.class_versions[("area", class_id)] += 1

    def area_center(self, area):
        if area.loc_player > 0:
            return self.player_loc(area.loc_player)
        if area.loc_team >= 0:
            members = [self.player_loc(p) for p, team in self.teams.items() if team == area.loc_team]
            if members:
                return (sum(m[0] for m in members) / len(members), sum(m[1] for m in members) / len(members))
        return area.location

    def prepare_area(self, area):
        total = self.width * self.depth
        target = max(1, int(round(self.rng.uniform(area.size[0], area.size[1]) * total)))
        allowed = self.combined_mask(area.constraints, objects=True)
        parent = self.area(area.parent) if area.parent >= 0 else None
        if parent is not None:
            allowed &= parent.mask if parent.mask is not None else False
        if self.world_circle and area.obey_circle:
            allowed &= self.circle_mask()
        candidates = np.flatnonzero(allowed)
        if candidates.size == 0:
            return None
        center = self.area_center(area)
        if center is None:
            start = int(candidates[self.rng.randrange(candidates.size)])
            ci, cj = divmod(start, self.depth)
        else:
            ci, cj = self.fraction_to_tile(*center)
        radius = math.sqrt(target / math.pi)
        seeds = [(ci, cj)]
        blob_count = self.rng.randint(max(1, area.blobs[0]), max(1, area.blobs[0], area.blobs[1]))
        for _ in range(blob_count - 1):
            distance = self.rng.uniform(area.blob_distance[0], area.blob_distance[1]) / TILE
            angle = self.rng.uniform(0, 2 * math.pi)
            seeds.append((int(round(ci + distance * math.cos(angle))), int(round(cj + distance * math.sin(angle)))))
        for xf, zf in area.influences:
            seeds.append(self.fraction_to_tile(xf, zf))
        seeds = [(min(self.width - 1, max(0, i)), min(self.depth - 1, max(0, j))) for i, j in seeds]
        if not allowed[seeds[0]]:
            ci_all, cj_all = np.divmod(candidates, self.depth)
            distance = (ci_all - seeds[0][0]) ** 2 + (cj_all - seeds[0][1]) ** 2
            best = int(np.argmin(distance))
            if math.sqrt(distance[best]) > LOCATION_SLACK and center is not None:
                seeds = seeds[1:]
                if not any(allowed[s] for s in seeds):
                    return None
            else:
                seeds[0] = (int(ci_all[best]), int(cj_all[best]))
        seed_i = np.array([s[0] for s in seeds], dtype=np.float32)
        seed_j = np.array([s[1] for s in seeds], dtype=np.float32)
        ii = self.center_x / TILE - 0.5
        jj = self.center_z / TILE - 0.5
        nearest = np.full((self.width, self.depth), np.float32(1e9), dtype=np.float32)
        blob_seeds = len(seeds) - len(area.influences)
        for index, (si, sj) in enumerate(zip(seed_i, seed_j)):
            scale = 1.0 if index < blob_seeds else INFLUENCE_WEIGHT
            np.minimum(nearest, np.sqrt((ii - si) ** 2 + (jj - sj) ** 2) * scale, out=nearest)
        frequency = 1.0 / max(3.0, radius * 0.8)
        wobble = self.noise((self.width, self.depth), frequency, 2, 0.5)
        priority = nearest + (1.0 - area.coherence) * max(2.0, radius) * 1.6 * (wobble - 0.5)
        return {"area": area, "target": target, "allowed": allowed.ravel().tobytes(),
                "priority": priority.ravel().tolist(), "seeds": [i * self.depth + j for i, j in seeds if allowed[i, j]],
                "claimed": [], "heap": [], "queued": bytearray(self.width * self.depth), "started": False}

    def grow_step(self, grower, owner):
        heap = grower["heap"]
        queued = grower["queued"]
        allowed = grower["allowed"]
        priority = grower["priority"]
        area_id = grower["area"].id
        depth = self.depth
        width = self.width
        if not grower["started"]:
            grower["started"] = True
            for seed in grower["seeds"]:
                if not queued[seed]:
                    queued[seed] = 1
                    heapq.heappush(heap, (priority[seed], seed))
        while heap:
            _, tile = heapq.heappop(heap)
            if owner[tile] != -1:
                continue
            owner[tile] = area_id
            grower["claimed"].append(tile)
            i, j = divmod(tile, depth)
            for ni, nj in ((i - 1, j), (i + 1, j), (i, j - 1), (i, j + 1)):
                if 0 <= ni < width and 0 <= nj < depth:
                    neighbour = ni * depth + nj
                    if not queued[neighbour] and allowed[neighbour] and owner[neighbour] == -1:
                        queued[neighbour] = 1
                        heapq.heappush(heap, (priority[neighbour], neighbour))
            return len(grower["claimed"]) < grower["target"]
        return False

    def build_areas(self, areas):
        growers = []
        for area in areas:
            area.built = True
            grower = self.prepare_area(area)
            growers.append(grower)
        active = [g for g in growers if g is not None]
        owner = array("i", [-1]) * (self.width * self.depth)
        while active:
            active = [g for g in active if self.grow_step(g, owner)]
        masks = {}
        for area, grower in zip(areas, growers):
            mask = np.zeros(self.width * self.depth, dtype=bool)
            if grower is not None and grower["claimed"]:
                mask[np.array(grower["claimed"], dtype=np.int64)] = True
            masks[area.id] = mask.reshape(self.width, self.depth)
        if len(areas) > 1:
            self.separate(areas, masks)
        results = []
        for area, grower in zip(areas, growers):
            area.mask = masks[area.id]
            area.tile_count = int(area.mask.sum())
            if grower is None or area.tile_count == 0:
                results.append(False)
                continue
            log.debug("random map %s: area %r %d of %d tiles", self.label, area.name, area.tile_count, grower["target"])
            self.areas_built.append(area.id)
            for class_id in area.classes:
                self.add_area_to_class(area, class_id)
            self.apply_area(area)
            minimum = area.size[0] * self.width * self.depth
            results.append(area.tile_count >= min(minimum * 0.5, grower["target"] * 0.5) and area.tile_count > 0)
        return results

    def separate(self, areas, masks):
        shrunk = {}
        for area in areas:
            mask = masks[area.id]
            if not mask.any():
                continue
            for constraint in area.constraints:
                if constraint.kind != "class":
                    continue
                class_id, distance = constraint.args
                others = np.zeros(mask.shape, dtype=bool)
                for other in areas:
                    if other is not area and class_id in other.classes:
                        others |= masks[other.id]
                if others.any():
                    mask = mask & (distance_field(others) * TILE >= distance * 0.5)
            shrunk[area.id] = mask
        masks.update(shrunk)

    def inside_distance(self, mask):
        inside = vertex_mask(mask, every=True)
        return distance_field(~inside), inside

    def apply_area(self, area):
        mask = area.mask
        body = self.lib.waters.get(area.water) if area.water else None
        forest = self.lib.forests.get(area.forest) if area.forest else None
        if body is not None:
            surface = area.base_height if area.base_height is not None else self.sea_level
            self.kind[mask] = SHALLOW if body.shallow else WATER
            self.water_body[mask] = self.water_id(body)
            self.water_level[mask] = surface
            self.tex[mask] = self.texture_id(body.bottom or DEFAULT_TERRAIN)
            self.carve_water(mask, surface, body.depth, area.smooth)
        else:
            if area.base_height is not None or area.cliff:
                change = mask & (self.kind != BLOCKED)
                if not area.cliff:
                    surface = np.where(np.isnan(self.water_level), self.sea_level, self.water_level)
                    change &= surface <= area.base_height + 0.01
                self.kind[change] = LAND
                self.water_body[change] = -1
                self.water_level[change] = np.nan
            dry = mask & ((self.kind == LAND) | (self.kind == BLOCKED))
            if area.terrain:
                self.paint_named(dry, area.terrain)
            if area.mix:
                mix = self.lib.mixes.get(area.mix.lower())
                if mix is not None:
                    self.paint_mix(dry, mix)
                else:
                    self.warn(f"unknown mix {area.mix!r}")
            if area.base_height is not None:
                self.raise_area(area)
        dry = mask & ((self.kind == LAND) | (self.kind == BLOCKED))
        if forest is not None:
            self.forest_floor |= dry
            if forest.floormix and forest.floormix.lower() in self.lib.mixes:
                self.paint_mix(dry, self.lib.mixes[forest.floormix.lower()])
            elif forest.floor:
                self.tex[dry] = self.texture_id(forest.floor)
        if area.layers:
            inside = distance_field(~mask)
            for name, low, high in area.layers:
                band = dry & (inside >= low) & (inside < max(high, low + 1))
                if low <= 0:
                    band |= dry & (inside < max(high, 1))
                self.paint_named(band, name)
        if area.cliff:
            self.build_cliff(area)
        if forest is not None:
            self.plant_forest(area, forest)
        self.terrain_version += 1

    def raise_area(self, area):
        touching = vertex_mask(area.mask, every=False)
        radius = int(round(min(10.0, max(1.5, area.smooth * 0.35))))
        target = np.full(self.heights.shape, area.base_height, dtype=np.float32)
        elevation = area.elevation
        variation = elevation.get("variation", 0.0)
        if variation:
            frequency = elevation.get("frequency", 0.1) * ELEVATION_FREQUENCY
            noise = self.noise(self.heights.shape, frequency, elevation.get("octaves", 3), elevation.get("persistence", 0.5))
            if elevation.get("type", 1) == 1:
                target += variation * np.abs(noise - 0.5) * 2.0
            else:
                target += variation * ((noise - 0.5) + 0.5 * elevation.get("bias", 0.0))
        wanted = np.where(touching, target, self.heights)
        smoothed = box_blur(box_blur(wanted, max(1, radius // 2)), max(1, radius - radius // 2))
        reach = (distance_field(touching) <= radius) & ~touching
        heights = np.where(touching, target, self.heights)
        self.heights = np.where(reach, smoothed, heights).astype(np.float32)
        for _ in range(max(0, min(4, area.height_blend - 1))):
            self.blur(vertex_mask(area.mask, every=False))

    def carve_water(self, mask, surface, depth, smooth):
        distance, inside = self.inside_distance(mask)
        width = min(6.0, max(1.5, smooth * 0.25))
        floor = surface - max(0.3, depth)
        inner = smoothstep(0.0, width, distance)
        edge = vertex_mask(mask, every=False) & ~inside
        h = self.heights
        h = np.where(inside, np.minimum(h, surface - 0.3) * (1 - inner) + floor * inner, h)
        h = np.where(edge, np.minimum(h, surface + 0.1), h)
        outside = distance_field(vertex_mask(mask, every=False))
        bank = (outside > 0) & (outside <= 4)
        h = np.where(bank, np.minimum(h, surface + 0.1 + BANK_SLOPE * outside), h)
        self.heights = h.astype(np.float32)

    def build_cliff(self, area):
        textures = self.lib.cliffs.get(area.cliff, {})
        if area.cliff not in self.cliff_types:
            self.cliff_types.append(area.cliff)
        height, variance, _ = area.cliff_height
        height += self.rng.uniform(-variance, variance)
        distance, inside = self.inside_distance(area.mask)
        count, size = area.cliff_edge
        ys, xs_ = np.nonzero(area.mask)
        ci, cj = ys.mean() + 0.5, xs_.mean() + 0.5
        vi, vj = np.meshgrid(np.arange(self.width + 1), np.arange(self.depth + 1), indexing="ij")
        if count * size >= 0.999:
            steep = np.ones(self.heights.shape, dtype=bool)
        else:
            angle = np.mod(np.arctan2(vi - ci, vj - cj), 2 * math.pi) / (2 * math.pi)
            offset = self.rng.random()
            phase = np.mod(angle * count + offset, 1.0)
            steep = phase < size * count
        blend = np.where(steep, CLIFF_BLEND, RAMP_BLEND).astype(np.float32)
        weight = np.clip(distance / blend, 0.0, 1.0)
        weight = weight * weight * (3 - 2 * weight) * inside
        self.heights = (self.heights + height * weight).astype(np.float32)
        h = self.heights
        spread = np.maximum.reduce([h[:-1, :-1], h[1:, :-1], h[:-1, 1:], h[1:, 1:]]) - np.minimum.reduce([h[:-1, :-1], h[1:, :-1], h[:-1, 1:], h[1:, 1:]])
        ground, outside_paint, side_paint, min_side, inside_paint = area.cliff_paint
        near = distance_field(area.mask) <= 2
        sides = (spread >= max(0.5, min_side)) & (area.mask | near)
        around = distance_field(sides) <= 1
        if ground and textures.get("top"):
            self.tex[area.mask & ~sides] = self.texture_id(textures["top"])
        if inside_paint and textures.get("topedge"):
            self.tex[area.mask & ~sides & around] = self.texture_id(textures["topedge"])
        if outside_paint and (textures.get("bottomedge") or textures.get("edge")):
            self.tex[~area.mask & ~sides & around] = self.texture_id(textures.get("bottomedge") or textures["edge"])
        if side_paint and textures.get("side"):
            self.tex[sides] = self.texture_id(textures["side"])
        self.kind[sides & (self.kind == LAND)] = BLOCKED

    def plant_forest(self, area, forest):
        if not forest.protos:
            return
        density = area.forest_density if area.forest_density is not None else forest.density
        keep = 0.35 + 0.65 * min(1.0, max(0.0, density))
        spacing = TREE_SPACING
        ys, xs_ = np.nonzero(area.mask & (self.kind == LAND))
        if ys.size == 0:
            return
        x0, x1 = ys.min() * TILE, (ys.max() + 1) * TILE
        z0, z1 = xs_.min() * TILE, (xs_.max() + 1) * TILE
        mask = area.mask & (self.kind == LAND)
        rows = int((x1 - x0) / spacing) + 1
        cols = int((z1 - z0) / spacing) + 1
        rng = self.rng
        for r in range(rows):
            for c in range(cols):
                if rng.random() > keep:
                    continue
                x = x0 + (r + 0.5) * spacing + rng.uniform(-0.35, 0.35) * spacing
                z = z0 + (c + 0.5) * spacing + rng.uniform(-0.35, 0.35) * spacing
                if not (0 < x < self.size_x and 0 < z < self.size_z):
                    continue
                if not mask[self.tile_index_of(x, z)]:
                    continue
                self.add_object(rng.choice(forest.protos), 0, x, z, None)
                if area.underbrush > 0 and forest.underbrush:
                    probability, name = rng.choice(forest.underbrush)
                    if rng.random() < probability * area.underbrush and self.lib.known(name):
                        self.add_object(name, 0, x + rng.uniform(-1.2, 1.2), z + rng.uniform(-1.2, 1.2), None)

    def add_object(self, proto_name, player, x, z, definition):
        canonical, types, water, radius = self.lib.proto(proto_name)
        yaw = self.rng.uniform(0, 2 * math.pi)
        index = len(self.objects)
        self.objects.append({"proto": canonical, "player": int(player), "x": float(x), "z": float(z), "yaw": yaw, "def": definition})
        for type_name in types:
            point_index = self.type_index.get(type_name)
            if point_index is None:
                point_index = self.type_index[type_name] = PointIndex()
            point_index.add(x, z)
        if definition is not None:
            for class_id in definition.classes:
                point_index = self.class_points.get(class_id)
                if point_index is None:
                    point_index = self.class_points[class_id] = PointIndex()
                point_index.add(x, z)
                self.class_versions[("objects", class_id)] += 1
            definition.placed.append(index)
        self.object_version += 1
        return index

    def definition(self, def_id):
        index = int(def_id)
        return self.defs[index] if 0 <= index < len(self.defs) else None

    def api_create_object_def(self, name):
        definition = ObjectDef(len(self.defs), str(name))
        self.defs.append(definition)
        return definition.id

    def api_create_starting_units_object_def(self, cluster=0.0):
        def_id = self.api_create_object_def("starting units")
        self.defs[def_id].starting_units = True
        return def_id

    def api_add_object_def_item(self, def_id, proto, count=1, cluster=0.0):
        definition = self.definition(def_id)
        if definition is not None:
            definition.items.append((str(proto), max(0, int(count)), float(cluster)))

    def api_set_object_def_min_distance(self, def_id, value):
        definition = self.definition(def_id)
        if definition is not None:
            definition.min_distance = float(value)

    def api_set_object_def_max_distance(self, def_id, value):
        definition = self.definition(def_id)
        if definition is not None:
            definition.max_distance = float(value)

    def api_add_object_def_constraint(self, def_id, constraint_id):
        definition = self.definition(def_id)
        constraint = self.constraint(constraint_id)
        if definition is not None and constraint is not None:
            definition.constraints.append(constraint)

    def api_add_object_def_to_class(self, def_id, class_id):
        definition = self.definition(def_id)
        if definition is not None and 0 <= int(class_id) < len(self.classes):
            definition.classes.append(int(class_id))

    def api_set_object_def_create_herd(self, def_id, value):
        definition = self.definition(def_id)
        if definition is not None:
            definition.herd = bool(value)

    def api_set_object_def_allow_overlap(self, def_id, value):
        definition = self.definition(def_id)
        if definition is not None:
            definition.overlap = bool(value)

    def api_set_object_def_trade_route_id(self, def_id, route_id):
        definition = self.definition(def_id)
        if definition is not None:
            definition.trade_route = int(route_id)
        return None

    def built_paths(self):
        return [route["path"] for route in self.routes if route.get("built") and len(route.get("path", [])) >= 2]

    @staticmethod
    def nearest_on_path(path, x, z):
        best = (float("inf"), 0.0, 0.0, 0.0, 0.0)
        for (ax, az), (bx, bz) in zip(path[:-1], path[1:]):
            vx, vz = bx - ax, bz - az
            length2 = vx * vx + vz * vz
            u = 0.0 if length2 <= 0 else min(max(((x - ax) * vx + (z - az) * vz) / length2, 0.0), 1.0)
            px, pz = ax + u * vx, az + u * vz
            distance = math.hypot(x - px, z - pz)
            if distance < best[0]:
                length = math.sqrt(length2) or 1.0
                best = (distance, px, pz, -vz / length, vx / length)
        return best

    def route_distance(self, x, z):
        return min((self.nearest_on_path(path, x, z)[0] for path in self.built_paths()), default=float("inf"))

    def beside_route(self, definition, spot):
        route = self.route(definition.trade_route)
        if route is None or not route.get("built") or len(route.get("path", [])) < 2:
            return spot
        _, px, pz, nx, nz = self.nearest_on_path(route["path"], spot[0], spot[1])
        passable = self.land_passable()
        sides = [1.0, -1.0] if self.rng.random() < 0.5 else [-1.0, 1.0]
        for reach in (SOCKET_SIDE, SOCKET_SIDE * 1.5):
            for side in sides:
                x, z = px + nx * reach * side, pz + nz * reach * side
                if 0 < x < self.size_x and 0 < z < self.size_z and passable[self.tile_index_of(x, z)]                         and self.route_distance(x, z) >= SOCKET_SIDE - SOCKET_SLACK:
                    return (x, z)
        return spot

    def grouping_clear(self, definition, spot):
        if not self.built_paths():
            return True
        for _, dx, dz, _, _ in definition.items:
            if self.route_distance(spot[0] + dx, spot[1] + dz) < GROUPING_ROUTE_CLEARANCE:
                return False
        return True

    def shift_off_routes(self, definition, spot):
        if self.grouping_clear(definition, spot):
            return spot
        paths = self.built_paths()
        nearest = min((self.nearest_on_path(path, spot[0], spot[1]) for path in paths), key=lambda entry: entry[0])
        _, px, pz, nx, nz = nearest
        if (spot[0] - px) * nx + (spot[1] - pz) * nz < 0:
            nx, nz = -nx, -nz
        step = GROUPING_SHIFT_STEP
        while step <= GROUPING_SHIFT_MAX:
            for side in (1.0, -1.0):
                x, z = spot[0] + nx * step * side, spot[1] + nz * step * side
                if 0 < x < self.size_x and 0 < z < self.size_z and self.grouping_clear(definition, (x, z)):
                    return (x, z)
            step += GROUPING_SHIFT_STEP
        return spot

    def candidate_mask(self, definition, center, area, water, exact):
        mask = self.combined_mask(definition.constraints, objects=False)
        if area is not None:
            if area.mask is None:
                return np.zeros((self.width, self.depth), dtype=bool)
            mask &= area.mask
        if exact:
            return mask
        if center is not None:
            dx = self.center_x - center[0]
            dz = self.center_z - center[1]
            distance = np.sqrt(dx * dx + dz * dz)
            low = definition.min_distance
            high = max(definition.max_distance, TILE * 0.75)
            mask &= (distance >= low - TILE * 0.5) & (distance <= high)
        mask &= self.water_passable() if water else self.land_passable()
        return mask

    def place_definition(self, definition, player, center=None, area=None, count=1):
        if definition is None or not definition.items:
            return 0
        water = self.lib.proto(definition.items[0][0])[2]
        dynamic = [c for c in definition.constraints if c.kind in ("type", "class")]
        exact = center is not None and definition.max_distance <= 0 and definition.min_distance <= 0
        mask = self.candidate_mask(definition, center, area, water, exact)
        tiles = np.flatnonzero(mask) if not exact else None
        placed = 0
        for _ in range(max(0, int(count))):
            spot = None
            if exact:
                x, z = center
                inside = 0 <= x < self.size_x and 0 <= z < self.size_z
                if inside and mask[self.tile_index_of(x, z)] and all(c.point_ok(self, x, z) for c in dynamic):
                    spot = (x, z)
            else:
                for _ in range(PLACEMENT_TRIES):
                    if tiles.size == 0:
                        break
                    tile = int(tiles[self.rng.randrange(tiles.size)])
                    i, j = divmod(tile, self.depth)
                    x = (i + self.rng.random()) * TILE
                    z = (j + self.rng.random()) * TILE
                    if all(c.point_ok(self, x, z) for c in dynamic):
                        spot = (x, z)
                        break
            if spot is None:
                continue
            if definition.trade_route >= 0:
                spot = self.beside_route(definition, spot)
            self.place_items(definition, player, spot)
            placed += 1
        return placed

    def place_items(self, definition, player, spot):
        passable = self.land_passable()
        wet = self.water_passable()
        for proto, count, cluster in definition.items:
            water = self.lib.proto(proto)[2]
            surface = wet if water else passable
            for index in range(count):
                x, z = spot
                if index > 0 or cluster > 0:
                    for _ in range(12):
                        angle = self.rng.uniform(0, 2 * math.pi)
                        reach = self.rng.uniform(0, max(cluster, 1.5 if count > 1 else 0.0))
                        cx = spot[0] + reach * math.cos(angle)
                        cz = spot[1] + reach * math.sin(angle)
                        if 0 < cx < self.size_x and 0 < cz < self.size_z and surface[self.tile_index_of(cx, cz)]:
                            x, z = cx, cz
                            break
                self.add_object(proto, player, x, z, definition)

    def api_place_object_def_at_loc(self, def_id, player, xf, zf, count=1):
        return self.place_definition(self.definition(def_id), int(player), (float(xf) * self.size_x, float(zf) * self.size_z), None, count)

    def api_place_object_def_at_point(self, def_id, player, point, count=1):
        point = xs.coerce("vector", point)
        return self.place_definition(self.definition(def_id), int(player), (point[0], point[2]), None, count)

    def api_place_object_def_in_area(self, def_id, player, area_id, count=1):
        return self.place_definition(self.definition(def_id), int(player), None, self.area(area_id), count)

    def api_place_object_def_per_player(self, def_id, player_owned=True, count=1):
        total = 0
        for player in range(1, self.players + 1):
            xf, zf = self.player_loc(player)
            total += self.place_definition(self.definition(def_id), player if player_owned else 0,
                                           (xf * self.size_x, zf * self.size_z), None, count)
        return total

    def api_place_object_def_at_area_loc(self, def_id, player, area_id, count=1):
        area = self.area(area_id)
        center = self.area_center(area) if area is not None else None
        if center is None:
            return self.api_place_object_def_in_area(def_id, player, area_id, count)
        return self.api_place_object_def_at_loc(def_id, player, center[0], center[1], count)

    def api_get_unit_placed_of_player(self, def_id, player):
        definition = self.definition(def_id)
        if definition is None:
            return -1
        for index in reversed(definition.placed):
            if self.objects[index]["player"] == int(player):
                return index
        return -1

    def api_get_unit_placed(self, def_id, index=0):
        definition = self.definition(def_id)
        if definition is None or not 0 <= int(index) < len(definition.placed):
            return -1
        return definition.placed[int(index)]

    def api_get_number_units_placed(self, def_id):
        definition = self.definition(def_id)
        return len(definition.placed) if definition is not None else 0

    def api_get_unit_position(self, unit):
        unit = int(unit)
        if not 0 <= unit < len(self.objects):
            return (-1.0, -1.0, -1.0)
        obj = self.objects[unit]
        return (obj["x"], self.height_at(obj["x"], obj["z"]), obj["z"])

    def api_add_closest_point_constraint(self, constraint_id):
        constraint = self.constraint(constraint_id)
        if constraint is not None:
            self.closest.append(constraint)

    def api_clear_closest_point_constraints(self):
        self.closest = []

    def closest_point(self, x, z, max_distance):
        mask = self.combined_mask(self.closest, objects=False)
        dx = self.center_x - x
        dz = self.center_z - z
        distance = np.sqrt(dx * dx + dz * dz)
        mask &= distance <= float(max_distance)
        tiles = np.flatnonzero(mask)
        if tiles.size == 0:
            return (-1.0, -1.0, -1.0)
        order = tiles[np.argsort(distance.ravel()[tiles], kind="stable")]
        dynamic = [c for c in self.closest if c.kind in ("type", "class")]
        for tile in order[:400]:
            i, j = divmod(int(tile), self.depth)
            cx, cz = (i + 0.5) * TILE, (j + 0.5) * TILE
            if all(c.point_ok(self, cx, cz) for c in dynamic):
                return (cx, self.height_at(cx, cz), cz)
        return (-1.0, -1.0, -1.0)

    def api_find_closest_point_vector(self, point, max_distance):
        point = xs.coerce("vector", point)
        return self.closest_point(point[0], point[2], max_distance)

    def api_find_closest_point(self, xf, zf, max_distance):
        return self.closest_point(float(xf) * self.size_x, float(zf) * self.size_z, max_distance)

    def api_add_merc(self, name, count=1):
        name = str(name)
        if name and name not in self.mercs:
            self.mercs.append(name)
        return True

    def grouping_units(self, filename):
        key = str(filename).strip().lower()
        if key in self.grouping_files:
            return self.grouping_files[key]
        units = []
        for folder in self.grouping_dirs:
            if not folder.is_dir():
                continue
            match = next((path for path in folder.iterdir() if path.name.lower() == key + ".xml"), None)
            if match is None:
                continue
            try:
                root = ET.fromstring(match.read_bytes())
            except ET.ParseError as error:
                self.warn(f"grouping {match.name} unreadable: {error}")
                break
            for unit in root.iter("unit"):
                name = (unit.text or "").strip()
                if not name:
                    continue
                try:
                    units.append((name, float(unit.get("posx", 0.0)), float(unit.get("posz", 0.0)),
                                  float(unit.get("orientx", 0.0)), float(unit.get("orientz", 1.0))))
                except ValueError:
                    continue
            break
        if not units:
            self.unknown["grouping " + key] += 1
        self.grouping_files[key] = units
        return units

    def grouping(self, grouping_id):
        index = int(grouping_id)
        return self.groupings[index] if 0 <= index < len(self.groupings) else None

    def api_create_grouping(self, name, filename=""):
        definition = ObjectDef(len(self.groupings), str(name))
        definition.items = self.grouping_units(filename)
        self.groupings.append(definition)
        return definition.id

    def api_add_grouping_constraint(self, grouping_id, constraint_id):
        definition = self.grouping(grouping_id)
        constraint = self.constraint(constraint_id) if hasattr(self, "constraint") else None
        if definition is not None and constraint is not None:
            definition.constraints.append(constraint)
        return definition is not None

    def api_add_grouping_to_class(self, grouping_id, class_id):
        definition = self.grouping(grouping_id)
        if definition is not None:
            definition.classes.append(int(class_id))
        return definition is not None

    def api_set_grouping_min_distance(self, grouping_id, value):
        definition = self.grouping(grouping_id)
        if definition is not None:
            definition.min_distance = float(value)

    def api_set_grouping_max_distance(self, grouping_id, value):
        definition = self.grouping(grouping_id)
        if definition is not None:
            definition.max_distance = float(value)

    def place_grouping(self, definition, player, center=None, area=None, count=1):
        if definition is None or not definition.items:
            return 0
        dynamic = [c for c in definition.constraints if c.kind in ("type", "class")]
        exact = center is not None and definition.max_distance <= 0 and definition.min_distance <= 0
        mask = self.candidate_mask(definition, center, area, False, exact)
        tiles = np.flatnonzero(mask) if not exact else None
        placed = 0
        for _ in range(max(0, int(count))):
            spot = None
            if exact:
                if 0 <= center[0] < self.size_x and 0 <= center[1] < self.size_z:
                    spot = self.shift_off_routes(definition, center)
            else:
                for _ in range(PLACEMENT_TRIES):
                    if tiles.size == 0:
                        break
                    tile = int(tiles[self.rng.randrange(tiles.size)])
                    i, j = divmod(tile, self.depth)
                    x = (i + self.rng.random()) * TILE
                    z = (j + self.rng.random()) * TILE
                    if all(c.point_ok(self, x, z) for c in dynamic) and self.grouping_clear(definition, (x, z)):
                        spot = (x, z)
                        break
            if spot is None:
                continue
            for name, dx, dz, ox, oz in definition.items:
                x, z = spot[0] + dx, spot[1] + dz
                if not (0 < x < self.size_x and 0 < z < self.size_z):
                    continue
                index = self.add_object(name, int(player), x, z, definition)
                self.objects[index]["yaw"] = math.atan2(ox, oz)
            placed += 1
        return placed

    def api_place_grouping_at_loc(self, grouping_id, player, xf, zf, count=1):
        return self.place_grouping(self.grouping(grouping_id), player, (float(xf) * self.size_x, float(zf) * self.size_z), None, count)

    def api_place_grouping_in_area(self, grouping_id, player, area_id, count=1):
        area = self.area(area_id) if hasattr(self, "area") else None
        return self.place_grouping(self.grouping(grouping_id), player, None, area, count)

    def api_place_grouping_at_point(self, grouping_id, player, point, count=1):
        point = xs.coerce("vector", point)
        return self.place_grouping(self.grouping(grouping_id), player, (point[0], point[2]), None, count)

    def api_create_trade_route(self):
        self.routes.append({"points": [], "built": False, "path": []})
        return len(self.routes) - 1

    def route(self, route_id):
        index = int(route_id)
        return self.routes[index] if 0 <= index < len(self.routes) else None

    def api_add_trade_route_waypoint(self, route_id, xf, zf):
        route = self.route(route_id)
        if route is not None:
            route["points"].append((float(xf), float(zf)))
        return True

    def api_add_random_trade_route_waypoints(self, route_id, xf, zf, count=4, variation=4.0):
        route = self.route(route_id)
        if route is None:
            return False
        start = route["points"][-1] if route["points"] else (0.5, 0.5)
        count = max(1, int(count))
        for step in range(1, count + 1):
            t = step / count
            jitter = float(variation) / max(self.width, 1) if step < count else 0.0
            route["points"].append((start[0] + (float(xf) - start[0]) * t + self.rng.uniform(-jitter, jitter),
                                    start[1] + (float(zf) - start[1]) * t + self.rng.uniform(-jitter, jitter)))
        return True

    def api_build_trade_route(self, route_id, terrain=""):
        route = self.route(route_id)
        if route is None or len(route["points"]) < 2:
            return False
        path = [(x * self.size_x, z * self.size_z) for x, z in route["points"]]
        route["path"] = path
        route["built"] = True
        route["terrain"] = str(terrain or "dirt").lower()
        distance = self.polyline_distance(path)
        self.route_mask |= distance <= TILE
        self.route_version += 1
        return True

    def api_get_trade_route_way_point(self, route_id, fraction):
        route = self.route(route_id)
        if route is None:
            return (0.0, 0.0, 0.0)
        path = route["path"] or [(x * self.size_x, z * self.size_z) for x, z in route["points"]]
        if not path:
            return (0.0, 0.0, 0.0)
        x, z = self.along(path, float(fraction))
        return (x, self.height_at(x, z), z)

    def along(self, path, fraction):
        if len(path) == 1:
            return path[0]
        lengths = [math.dist(path[k], path[k + 1]) for k in range(len(path) - 1)]
        total = sum(lengths)
        if total <= 0:
            return path[0]
        target = min(1.0, max(0.0, fraction)) * total
        for k, length in enumerate(lengths):
            if target <= length or k == len(lengths) - 1:
                t = target / length if length else 0.0
                return (path[k][0] + (path[k + 1][0] - path[k][0]) * t, path[k][1] + (path[k + 1][1] - path[k][1]) * t)
            target -= length
        return path[-1]

    def polyline_distance(self, path, grid=None):
        px = self.center_x if grid is None else grid[0]
        pz = self.center_z if grid is None else grid[1]
        best = np.full(px.shape, np.float32(1e9), dtype=np.float32)
        for (ax, az), (bx, bz) in zip(path[:-1], path[1:]):
            vx, vz = bx - ax, bz - az
            length2 = vx * vx + vz * vz
            if length2 <= 0:
                t = np.zeros(px.shape, dtype=np.float32)
            else:
                t = np.clip(((px - ax) * vx + (pz - az) * vz) / length2, 0.0, 1.0)
            dx = px - (ax + t * vx)
            dz = pz - (az + t * vz)
            np.minimum(best, np.sqrt(dx * dx + dz * dz), out=best)
        return best

    def api_river_create(self, area_id=-1, water="", breaks=5, offset=5.0, min_width=5.0, max_width=5.0):
        body = self.lib.waters.get(str(water).lower())
        if body is None:
            self.warn(f"unknown river type {water!r}")
        self.rivers.append({"body": body, "breaks": max(1, int(breaks)), "offset": float(offset), "width": (float(min_width), float(max_width)),
                            "points": [], "shallows": [], "shallow_radius": 4.0})
        return len(self.rivers) - 1

    def river(self, river_id):
        index = int(river_id)
        return self.rivers[index] if 0 <= index < len(self.rivers) else None

    def api_river_add_waypoint(self, river_id, xf, zf):
        river = self.river(river_id)
        if river is not None:
            river["points"].append((float(xf), float(zf)))

    def api_river_set_shallow_radius(self, river_id, radius):
        river = self.river(river_id)
        if river is not None:
            river["shallow_radius"] = float(radius)

    def api_river_add_shallow(self, river_id, fraction):
        river = self.river(river_id)
        if river is not None:
            river["shallows"].append(float(fraction))

    def api_river_add_shallows(self, river_id, count, radius=None):
        river = self.river(river_id)
        if river is not None:
            count = max(1, int(count))
            river["shallows"] += [(k + 0.5) / count for k in range(count)]
            if radius is not None:
                river["shallow_radius"] = float(radius)

    def api_river_build(self, river_id):
        river = self.river(river_id)
        if river is None or len(river["points"]) < 2 or river["body"] is None:
            return False
        body = river["body"]
        points = [(x * self.size_x, z * self.size_z) for x, z in river["points"]]
        path = [points[0]]
        for (ax, az), (bx, bz) in zip(points[:-1], points[1:]):
            length = math.hypot(bx - ax, bz - az)
            nx, nz = (-(bz - az) / length, (bx - ax) / length) if length else (0.0, 0.0)
            for k in range(1, river["breaks"] + 1):
                t = k / river["breaks"]
                shift = self.rng.uniform(-1, 1) * river["offset"] * TILE if k < river["breaks"] else 0.0
                path.append((ax + (bx - ax) * t + nx * shift, az + (bz - az) * t + nz * shift))
        half = (self.rng.uniform(*sorted(river["width"])) / 2.0 + 1.0) * TILE
        distance = self.polyline_distance(path)
        mask = distance <= half
        vx, vz = np.meshgrid(np.arange(self.width + 1) * TILE, np.arange(self.depth + 1) * TILE, indexing="ij")
        vertex_distance = self.polyline_distance(path, (vx.astype(np.float32), vz.astype(np.float32)))
        land = tile_average(self.heights)[~mask]
        typical = float(np.median(land)) if land.size else self.sea_level
        surface = self.sea_level if typical - self.sea_level <= 4.0 else typical - 2.0
        shallow_mask = np.zeros(mask.shape, dtype=bool)
        shallow_vertices = np.zeros(self.heights.shape, dtype=bool)
        radius = max(2.0, river["shallow_radius"]) * TILE
        for fraction in river["shallows"]:
            sx, sz = self.along(path, fraction)
            shallow_mask |= ((self.center_x - sx) ** 2 + (self.center_z - sz) ** 2) <= radius * radius
            shallow_vertices |= ((vx - sx) ** 2 + (vz - sz) ** 2) <= radius * radius
        depth = max(1.0, body.depth)
        inner = smoothstep(half * 0.25, half, vertex_distance)
        bed = surface - depth * (1 - inner) - 0.3 * inner
        bed = np.where(shallow_vertices, surface - SHALLOW_DEPTH, bed)
        h = np.where(vertex_distance <= half, np.minimum(self.heights, bed), self.heights)
        bank = (vertex_distance > half) & (vertex_distance <= half + 4 * TILE)
        h = np.where(bank, np.minimum(h, surface + 0.2 + BANK_SLOPE * (vertex_distance - half) / TILE), h)
        self.heights = h.astype(np.float32)
        self.kind[mask] = WATER
        self.kind[mask & shallow_mask] = SHALLOW
        self.water_body[mask] = self.water_id(body)
        self.water_level[mask] = surface
        self.tex[mask] = self.texture_id(body.bottom or DEFAULT_TERRAIN)
        banks = ~mask & (distance <= half + TILE * 1.5)
        if body.bank:
            self.tex[banks] = self.texture_id(body.bank)
        outer = ~mask & ~banks & (distance <= half + TILE * 3)
        if body.outerbank:
            self.tex[outer] = self.texture_id(body.outerbank)
        self.terrain_version += 1
        return True

    def finish(self):
        self.default_placement()
        ground = tile_average(self.heights)
        level = np.where(np.isnan(self.water_level), -np.inf, self.water_level)
        if self.sea_type is not None and self.sea_floods:
            sea = (ground < self.sea_level - 0.05) & (level < self.sea_level)
            self.water_body[sea & (self.water_body < 0)] = self.water_id(self.sea_type)
            level = np.where(sea, self.sea_level, level)
        wet = ground < level - 0.05
        tile_water = np.full((self.width, self.depth), NO_WATER, dtype=np.uint8)
        bodies = np.clip(self.water_body, 0, 254).astype(np.uint8)
        tile_water[wet & (self.water_body >= 0)] = bodies[wet & (self.water_body >= 0)]
        wet &= self.water_body >= 0
        self.paint_beaches(wet)
        padded = np.pad(np.where(wet, level, -np.inf), 1, mode="constant", constant_values=-np.inf)
        vertex_level = np.maximum.reduce([padded[:-1, :-1], padded[1:, :-1], padded[:-1, 1:], padded[1:, 1:]])
        water_heights = np.where(np.isfinite(vertex_level), vertex_level, np.maximum(self.heights, self.sea_level)).astype(np.float32)
        colors = np.zeros((self.width + 1, self.depth + 1, 4), dtype=np.uint8)
        body_list = [self.lib.waters.get(name.lower()) for name in self.water_names]
        padded_body = np.pad(np.where(wet, self.water_body, -1), 1, mode="constant", constant_values=-1)
        vertex_body = np.maximum.reduce([padded_body[:-1, :-1], padded_body[1:, :-1], padded_body[:-1, 1:], padded_body[1:, 1:]])
        for index, body in enumerate(body_list):
            if body is None:
                continue
            where = vertex_body == index
            colors[where] = (*body.color, WATER_ALPHA)
        return tile_water, water_heights, colors

    def paint_beaches(self, wet):
        if not wet.any():
            return
        distance = distance_field(wet) * TILE
        nearest_body = self.nearest_water_body(wet)
        noise = self.noise((self.width, self.depth), 0.15, 2, 0.5)
        for index, name in enumerate(self.water_names):
            body = self.lib.waters.get(name.lower())
            if body is None:
                continue
            land = ~wet & (nearest_body == index) & (self.kind != BLOCKED) & ~self.forest_floor
            if body.beach:
                for meters, variance, texture in reversed(body.beach):
                    reach = np.minimum(BEACH_LIMIT, meters + variance * (noise - 0.5) * 2)
                    self.tex[land & (distance <= np.maximum(TILE, reach))] = self.texture_id(texture)
            else:
                if body.outerbank:
                    self.tex[land & (distance <= TILE * 2.0)] = self.texture_id(body.outerbank)
                if body.bank:
                    self.tex[land & (distance <= TILE * 1.0)] = self.texture_id(body.bank)

    def nearest_water_body(self, wet):
        result = np.full(wet.shape, -1, dtype=np.int32)
        best = np.full(wet.shape, np.float32(1e9), dtype=np.float32)
        for index in range(len(self.water_names)):
            members = wet & (self.water_body == index)
            if not members.any():
                continue
            field_ = distance_field(members)
            closer = field_ < best
            result[closer] = index
            best = np.minimum(best, field_)
        return result


@dataclass
class RandomMap:
    key: str
    source: str
    title: str
    description: str
    width: int
    height: int
    tile_size: float
    base_height: float
    textures: list
    tile_index: list
    heights: tuple
    water_heights: tuple
    water_color: bytes
    water_types: list
    tile_water: bytes
    objects: list
    starts: list
    player_count: int
    group: str = GROUP
    unknown: dict = field(default_factory=dict)
    map_types: list = field(default_factory=list)
    trade_routes: list = field(default_factory=list)
    mercs: list = field(default_factory=list)
    lighting: str = ""
    cliff_types: list = field(default_factory=list)

    def texture_of(self, tile):
        index = self.tile_index[tile]
        return self.textures[index] if 0 <= index < len(self.textures) else None

    def players(self):
        return list(range(1, self.player_count + 1))


def generate(script, library, players=DEFAULT_PLAYERS, seed=DEFAULT_SEED, key=None, title=None, description="", search_dirs=()):
    script = Path(script)
    generator = Generator(library, players, seed, script.stem)
    generator.grouping_dirs = [folder / "groupings" for folder in [script.parent, *[Path(d) for d in search_dirs]]]
    for sibling in ("RM3", "RM2", "RM"):
        candidate = script.parent.parent / sibling / "groupings"
        if candidate not in generator.grouping_dirs:
            generator.grouping_dirs.append(candidate)
    interpreter = xs.Interpreter(generator, [script.parent, *search_dirs])
    interpreter.load(script)
    interpreter.run()
    tile_water, water_heights, colors = generator.finish()
    objects = []
    for obj in generator.objects:
        if obj["player"] != 0:
            continue
        x, z = obj["x"], obj["z"]
        objects.append({"proto": obj["proto"], "player": 0, "at": [round(x, 3), round(generator.height_at(x, z), 3), round(z, 3)],
                        "facing": [round(math.sin(obj["yaw"]), 4), round(math.cos(obj["yaw"]), 4)]})
    starts = []
    for player in range(1, generator.players + 1):
        xf, zf = generator.player_loc(player)
        x, z = xf * generator.size_x, zf * generator.size_z
        starts.append([round(x, 3), round(generator.height_at(x, z), 3), round(z, 3)])
    textures = ["terrain/" + name for name in generator.palette]
    trade_routes = []
    for route in generator.routes:
        if not route.get("built") or len(route.get("path", [])) < 2:
            continue
        path = route["path"]
        total = sum(math.dist(path[k], path[k + 1]) for k in range(len(path) - 1))
        steps = max(2, int(total / ROUTE_STEP) + 1)
        points = []
        for step in range(steps + 1):
            x, z = generator.along(path, step / steps)
            points.append([round(x, 3), round(generator.height_at(x, z), 3), round(z, 3)])
        trade_routes.append({"points": points, "terrain": route.get("terrain", "dirt")})
    return RandomMap(
        map_types=sorted(generator.map_types),
        trade_routes=trade_routes,
        mercs=list(generator.mercs),
        lighting=getattr(generator, "lighting_set", ""),
        cliff_types=list(generator.cliff_types),
        key=key or map_key(script.stem),
        source=script.as_posix(),
        title=title or script.stem,
        description=description,
        width=generator.width,
        height=generator.depth,
        tile_size=TILE,
        base_height=generator.sea_level,
        textures=textures,
        tile_index=generator.tex.ravel().tolist(),
        heights=tuple(generator.heights.ravel().tolist()),
        water_heights=tuple(water_heights.ravel().tolist()),
        water_color=colors.reshape(-1).tobytes(),
        water_types=list(generator.water_names),
        tile_water=tile_water.ravel().tobytes(),
        objects=objects,
        starts=starts,
        player_count=generator.players,
        unknown=dict(generator.unknown.most_common()),
    )


def script_info(path, strings):
    info = path.with_suffix(".xml")
    if not info.is_file():
        for sibling in path.parent.iterdir():
            if sibling.suffix.lower() == ".xml" and sibling.stem.lower() == path.stem.lower():
                info = sibling
                break
        else:
            return None
    try:
        root = ET.fromstring(info.read_bytes())
    except ET.ParseError:
        return None
    if root.tag.lower() != "mapinfo":
        return None
    title = strings.get(root.get("displayNameID") or root.get("displaynameid") or "", "") if strings else ""
    description = strings.get(root.get("details") or "", "") if strings else ""
    return {"title": title or path.stem, "description": description}


def map_key(stem):
    return "rm_" + re.sub(r"[^a-z0-9]+", "_", stem.lower()).strip("_")


def name_pattern(name):
    text = re.sub(r"[^a-z0-9*]+", "_", name.lower()).strip("_")
    text = text[3:] if text.startswith("rm_") else text
    return re.compile("rm_" + ".*".join(re.escape(part) for part in text.split("*")))


def find_scripts(root, folders=SCRIPT_FOLDERS, names=None):
    patterns = [name_pattern(name) for name in names or [] if name.strip()]
    found = {}
    for folder in folders:
        directory = Path(root) / folder
        if not directory.is_dir():
            continue
        for path in sorted(directory.iterdir(), key=lambda p: p.name.lower()):
            if path.suffix.lower() != ".xs" or path.name.lower() in INCLUDES:
                continue
            key = path.stem.lower()
            if key in found:
                continue
            if patterns and not any(pattern.fullmatch(map_key(path.stem)) for pattern in patterns):
                continue
            found[key] = path
        if found and not patterns:
            break
    return found


def fingerprint(path, players, seed):
    digest = hashlib.sha1()
    digest.update(f"{GENERATOR_VERSION}|{players}|{seed}".encode())
    directory = Path(path).parent
    for candidate in [Path(path)] + sorted((p for p in directory.iterdir() if p.name.lower() in INCLUDES), key=lambda p: p.name.lower()):
        digest.update(candidate.name.lower().encode())
        digest.update(candidate.read_bytes())
    info = Path(path).with_suffix(".xml")
    if info.is_file():
        digest.update(info.read_bytes())
    return digest.hexdigest()


def save(item, folder, stamp):
    folder.mkdir(parents=True, exist_ok=True)
    document = {k: getattr(item, k) for k in ("key", "source", "title", "description", "width", "height", "tile_size", "base_height",
                                               "textures", "water_types", "objects", "starts", "player_count", "group", "unknown",
                                               "map_types", "trade_routes", "mercs", "cliff_types")}
    document["fingerprint"] = stamp
    payload = bytearray()
    vertices = (item.width + 1) * (item.height + 1)
    tiles = item.width * item.height
    payload += struct.pack(f"<{vertices}f", *item.heights)
    payload += struct.pack(f"<{vertices}f", *item.water_heights)
    payload += item.water_color
    payload += struct.pack(f"<{tiles}H", *item.tile_index)
    payload += item.tile_water
    (folder / f"{item.key}.bin").write_bytes(bytes(payload))
    (folder / f"{item.key}.json").write_text(json.dumps(document, separators=(",", ":")), encoding="utf-8")


def load(folder, key, stamp):
    document_path = folder / f"{key}.json"
    data_path = folder / f"{key}.bin"
    if not document_path.is_file() or not data_path.is_file():
        return None
    try:
        document = json.loads(document_path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    if document.get("fingerprint") != stamp:
        return None
    data = data_path.read_bytes()
    width, height = document["width"], document["height"]
    vertices = (width + 1) * (height + 1)
    tiles = width * height
    if len(data) != vertices * 12 + tiles * 3:
        return None
    offset = 0
    heights = struct.unpack_from(f"<{vertices}f", data, offset)
    offset += vertices * 4
    water_heights = struct.unpack_from(f"<{vertices}f", data, offset)
    offset += vertices * 4
    water_color = data[offset:offset + vertices * 4]
    offset += vertices * 4
    tile_index = list(struct.unpack_from(f"<{tiles}H", data, offset))
    offset += tiles * 2
    tile_water = data[offset:offset + tiles]
    document.pop("fingerprint", None)
    return RandomMap(heights=heights, water_heights=water_heights, water_color=water_color, tile_index=tile_index, tile_water=tile_water,
                     **document)


def generate_all(root, library, strings, folder, players=DEFAULT_PLAYERS, seed=DEFAULT_SEED, names=None):
    maps = {}
    for stem, path in find_scripts(root, names=names).items():
        info = script_info(path, strings)
        if info is None:
            log.debug("random map %s skipped: no map description next to it", path.name)
            continue
        key = map_key(path.stem)
        stamp = fingerprint(path, players, seed)
        cached = load(folder, key, stamp)
        if cached is not None:
            maps[key] = cached
            log.info("random   %s %s (reused)", key, cached.title)
            continue
        try:
            item = generate(path, library, players, seed, key, info["title"], info["description"])
        except (xs.XsError, RandomMapError, RecursionError, MemoryError, ValueError, IndexError) as error:
            log.warning("random map %s failed: %s", path.name, error)
            continue
        save(item, folder, stamp)
        maps[key] = item
        unknown = ", ".join(f"{name} x{count}" for name, count in list(item.unknown.items())[:8])
        log.info("random   %s %s (%dx%d, %d objects)%s", key, item.title, item.width, item.height, len(item.objects),
                 f"; ignored: {unknown}" if unknown else "")
    return maps
