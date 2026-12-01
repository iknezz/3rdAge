import re
import struct
import zlib
from dataclasses import dataclass, field
from pathlib import Path

import triggers as trigger_data

FORMAT = 1
TERRAIN_TAGS = (b"TT", b"TS", b"WC", b"WI", b"WT")
NO_TEXTURE = 0xFFFF
NO_WATER = 0xFF
ROUTE_HEADER_LIMIT = 200
ROUTE_MIN_BYTES = 40
ROUTE_POINT_LIMIT = 5000
ROUTE_NAME_LIMIT = 40
ROUTE_MARGIN = 16.0
ROUTE_NAME = re.compile(r"[a-z][a-z0-9_]*")
DEFAULT_ROUTE = "dirt"
TECH_TABLE_MARK = b"Colonialize\x00"
TECH_ID_PARAM = "TechID"
TECH_NAME_PARAM = "Tech"


CHUNK_TAG = re.compile(rb"[A-Za-z0-9]{2}")
AI_FOLDERS = ["AI3", "AI2", "AI"]
AI_ASSIGNMENT = re.compile(r"\b((?:cv|bt|g)[A-Z]\w*)\s*=\s*(true|false|-?\d+(?:\.\d+)?|c[A-Z]\w*|\"[^\"]*\")\s*;")
AI_HANDICAP = re.compile(r"kbSetPlayerHandicap\s*\(\s*cMyID\s*,\s*kbGetPlayerHandicap\s*\(\s*cMyID\s*\)\s*\*\s*([\d.]+)")


LIGHTING_PATTERN = re.compile(rb"\xff\xff\xff\xff.{4}\x01\x00\x00\x80\x3f.{4}", re.DOTALL)
LIGHTING_MAX_CHARS = 64


class ScenarioError(Exception):
    pass


@dataclass
class Scenario:
    source: str
    title: str
    width: int
    height: int
    tile_size: float
    base_height: float
    groups: list
    tile_group: bytes
    tile_index: object
    heights: tuple
    water_heights: tuple
    water_color: bytes
    water_types: list
    tile_water: bytes
    protos: list = field(default_factory=list)
    objects: list = field(default_factory=list)
    triggers: list = field(default_factory=list)
    objectives: list = field(default_factory=list)
    player_names: dict = field(default_factory=dict)
    teams: dict = field(default_factory=dict)
    trade_routes: list = field(default_factory=list)
    camera_tracks: list = field(default_factory=list)
    camera_start: dict = field(default_factory=dict)
    player_ai: dict = field(default_factory=dict)
    lighting: str = ""

    def texture_of(self, tile):
        group = self.tile_group[tile]
        index = self.tile_index[tile]
        if group < len(self.groups) and index < len(self.groups[group][1]):
            name = self.groups[group][1][index]
            return name or None
        return None

    def players(self):
        return sorted({obj["player"] for obj in self.objects if obj["player"] > 0})


def unpack(data):
    if data[:4] == b"l33t":
        return zlib.decompress(data[8:])
    if data[:4] == b"l66t":
        return zlib.decompress(data[8:])
    return data


def _u32(data, offset):
    return struct.unpack_from("<I", data, offset)[0]


def _wide(data, offset):
    length = _u32(data, offset)
    if length > 4096:
        raise ScenarioError(f"string too long at {offset}")
    end = offset + 4 + 2 * length
    return data[offset + 4:end].decode("utf-16le", "replace"), end


def _title(data):
    match = re.match(rb"BG.{4}.{4}", data, re.S)
    if not match:
        return ""
    try:
        _, offset = _wide(data, match.end())
        offset += 8
        title, _ = _wide(data, offset)
        return title.strip()
    except (ScenarioError, struct.error):
        return ""


def _terrain(data):
    match = re.search(rb"T3.{4}.{4}TT", data, re.S)
    if not match:
        raise ScenarioError("no terrain block")
    start = match.start()
    terrain_end = start + 6 + _u32(data, start + 2)
    offset = start + 10
    types_end = offset + 6 + _u32(data, offset + 2)
    offset += 6
    _, group_count = struct.unpack_from("<II", data, offset)
    offset += 8
    groups = []
    for _ in range(group_count):
        name, offset = _wide(data, offset)
        count = _u32(data, offset)
        offset += 4
        names = []
        for _ in range(count):
            texture, offset = _wide(data, offset)
            names.append(texture.replace("\\", "/"))
        groups.append((name, names))
    if offset != types_end:
        raise ScenarioError("terrain type list has an unexpected size")
    width, height, tile_size, base_height = struct.unpack_from("<IIff", data, offset)
    offset += 16
    chunks = {}
    while data[offset:offset + 2] in TERRAIN_TAGS:
        length = _u32(data, offset + 2)
        chunks[data[offset:offset + 2].decode()] = (offset + 6, length)
        offset += 6 + length
    for tag in ("TT", "TS", "WC", "WI", "WT"):
        if tag not in chunks:
            raise ScenarioError(f"terrain chunk {tag} missing")
    tiles = width * height
    vertices = (width + 1) * (height + 1)

    def tile_bytes(tag):
        at, length = chunks[tag]
        if _u32(data, at) != tiles:
            raise ScenarioError(f"{tag} has the wrong tile count")
        width_bytes = (length - 4) // tiles
        if width_bytes == 2:
            return list(struct.unpack_from(f"<{tiles}H", data, at + 4))
        return data[at + 4:at + 4 + tiles]

    at, _ = chunks["WC"]
    if _u32(data, at) != vertices:
        raise ScenarioError("water colour has the wrong vertex count")
    bgra = data[at + 4:at + 4 + 4 * vertices]
    rgba = bytearray(len(bgra))
    rgba[0::4], rgba[1::4], rgba[2::4], rgba[3::4] = bgra[2::4], bgra[1::4], bgra[0::4], bgra[3::4]
    at, length = chunks["WI"]
    water_types = []
    count = _u32(data, at + 4)
    cursor = at + 8
    for _ in range(count):
        name, cursor = _wide(data, cursor)
        water_types.append(name)
    if _u32(data, offset) != vertices:
        raise ScenarioError("height array has the wrong vertex count")
    heights = struct.unpack_from(f"<{vertices}f", data, offset + 4)
    offset += 4 + 4 * vertices
    if offset + 4 * vertices > terrain_end:
        raise ScenarioError("water height array is cut short")
    water_heights = struct.unpack_from(f"<{vertices}f", data, offset)
    return dict(width=width, height=height, tile_size=tile_size, base_height=base_height, groups=groups,
                tile_group=tile_bytes("TT"), tile_index=tile_bytes("TS"), tile_water=tile_bytes("WT"),
                water_color=bytes(rgba), water_types=water_types, heights=heights, water_heights=water_heights)


def _protos(data):
    for match in re.finditer(rb"PT.{4}\x00\x00\x00\x00(.{4})", data, re.S):
        count = _u32(match.group(1), 0)
        if not 50 < count < 10000:
            continue
        offset = match.end()
        names = []
        try:
            for _ in range(count):
                length = _u32(data, offset)
                if not 0 < length < 128:
                    raise ScenarioError("bad proto name")
                names.append(data[offset + 4:offset + 3 + length].decode("ascii"))
                offset += 4 + length
        except (ScenarioError, UnicodeDecodeError, struct.error):
            continue
        return names
    raise ScenarioError("no proto table")


def _tech_names(data):
    for match in re.finditer(rb"TM.{4}\x00\x00\x00\x00(.{4})", data, re.S):
        count = _u32(match.group(1), 0)
        if not 50 < count < 10000:
            continue
        offset = match.end()
        names = []
        try:
            for _ in range(count):
                length = _u32(data, offset)
                if not 0 < length < 128:
                    raise ScenarioError("bad tech name")
                names.append(data[offset + 4:offset + 3 + length].decode("ascii"))
                offset += 4 + length
        except (ScenarioError, UnicodeDecodeError, struct.error):
            continue
        if "Colonialize" in names:
            return names
    return []


def _name_techs(triggers, names):
    for trigger in triggers:
        for effect in trigger.get("effects", []):
            params = effect.get("params", {})
            value = params.get(TECH_ID_PARAM)
            if value is not None and str(value).lstrip("-").isdigit() and 0 <= int(value) < len(names):
                params[TECH_NAME_PARAM] = names[int(value)]


def _objects(data, protos):
    for match in re.finditer(rb"Z1(.{4})(.{4}).{4}", data, re.S):
        start = match.start()
        end = start + 6 + _u32(match.group(1), 0)
        count = _u32(match.group(2), 0)
        if end > len(data) or count > 200000:
            continue
        if count == 0:
            continue
        offset = match.end()
        found = []
        try:
            while len(found) < count and offset < end:
                if data[offset:offset + 2] != b"H1":
                    skip = data.find(b"H1", offset, min(end, offset + 64))
                    if skip < 0:
                        raise ScenarioError("object list lost")
                    offset = skip
                length = _u32(data, offset + 2)
                body = data[offset + 6:offset + 6 + length]
                if body[:2] != b"EN":
                    raise ScenarioError("object without EN")
                entity_length = _u32(body, 2)
                entity = body[6:6 + entity_length]
                rest = body[6 + entity_length:]
                if rest[:2] != b"UN":
                    raise ScenarioError("object without UN")
                tail = 6 + _u32(rest, 2)
                proto = struct.unpack_from("<i", rest, tail)[0]
                if not 0 <= proto < len(protos) and len(rest) >= tail + 9 and rest[tail + 8] == 1:
                    proto = struct.unpack_from("<i", rest, tail + 4)[0]
                name_length = _u32(rest, 6) if _u32(rest, 2) >= 4 else 0
                scenario_name = rest[10:10 + name_length].rstrip(b"\x00").decode("latin-1") if 0 < name_length < 128 else ""
                player = _u32(entity, 8)
                x, y, z = struct.unpack_from("<3f", entity, 32)
                fx, fy, fz = struct.unpack_from("<3f", entity, 44)
                if 0 <= proto < len(protos):
                    found.append({"proto": protos[proto], "player": player, "at": [round(x, 3), round(y, 3), round(z, 3)],
                                  "facing": [round(fx, 4), round(fz, 4)], "name": scenario_name, "id": _u32(entity, 0)})
                else:
                    found.append({"proto": None, "player": player, "at": [x, y, z], "facing": [fx, fz]})
                offset += 6 + length
        except (ScenarioError, struct.error):
            continue
        if len(found) == count:
            return [obj for obj in found if obj["proto"]]
    return []


def _route_name(data, start, end):
    for offset in range(start, end - 4):
        length = _u32(data, offset)
        if 0 < length < ROUTE_NAME_LIMIT and offset + 4 + 2 * length <= end:
            name = data[offset + 4:offset + 4 + 2 * length].decode("utf-16le", "replace")
            if ROUTE_NAME.fullmatch(name):
                return name
    return ""


def _trade_routes(data, width, height):
    routes = []
    for match in re.finditer(rb"Tr(.{4})", data, re.S):
        start = match.end()
        end = start + _u32(match.group(1), 0)
        if end > len(data) or end - start < ROUTE_MIN_BYTES:
            continue
        tiles = data.find(b"QT", start, min(end, start + ROUTE_HEADER_LIMIT))
        if tiles < 0:
            continue
        offset = tiles + 6 + _u32(data, tiles + 2)
        if offset + 4 > end:
            continue
        count = _u32(data, offset)
        if not 2 <= count <= ROUTE_POINT_LIMIT or offset + 4 + 12 * count > end:
            continue
        points = [struct.unpack_from("<3f", data, offset + 4 + 12 * index) for index in range(count)]
        if not all(-ROUTE_MARGIN <= x <= width + ROUTE_MARGIN and -ROUTE_MARGIN <= z <= height + ROUTE_MARGIN for x, _, z in points):
            continue
        points = [(min(max(x, 0.0), width), y, min(max(z, 0.0), height)) for x, y, z in points]
        routes.append({"points": [[round(x, 3), round(y, 3), round(z, 3)] for x, y, z in points],
                       "terrain": _route_name(data, start, tiles) or DEFAULT_ROUTE})
    return routes


def _lighting(data):
    found = ""
    for match in LIGHTING_PATTERN.finditer(data):
        length = _u32(data, match.end() - 4)
        start = match.end()
        if not 0 < length <= LIGHTING_MAX_CHARS or start + length * 2 > len(data):
            continue
        try:
            name = data[start:start + length * 2].decode("utf-16-le")
        except UnicodeDecodeError:
            continue
        if name.isprintable():
            found = name
    return found


def _top_chunks(data):
    offset = data.find(b"J1")
    found = {}
    while 0 <= offset and offset + 6 <= len(data):
        tag = data[offset:offset + 2]
        length = _u32(data, offset + 2)
        if not CHUNK_TAG.fullmatch(tag) or offset + 6 + length > len(data):
            break
        found[tag.decode()] = (offset + 6, length)
        offset += 6 + length
    return found


def _camera_tracks(data, chunks):
    if "CT" not in chunks:
        return []
    start, length = chunks["CT"]
    block = data[start:start + length]
    tracks = []
    try:
        count = _u32(block, 21)
        offset = 25
        for _ in range(count):
            points_count = _u32(block, offset + 4)
            duration = struct.unpack_from("<f", block, offset + 8)[0]
            name_length = _u32(block, offset + 12)
            name = block[offset + 16:offset + 16 + name_length].rstrip(b"\x00").decode("latin-1")
            offset += 16 + name_length
            points = []
            for _ in range(points_count):
                if block[offset:offset + 2] != b"BC":
                    raise ScenarioError("camera waypoint lost")
                size = _u32(block, offset + 2)
                if size >= 52:
                    values = struct.unpack_from("<I12f", block, offset + 6)
                    points.append({"t": round(values[8], 1), "at": [round(v, 3) for v in values[1:4]], "quat": [round(v, 5) for v in values[4:8]]})
                offset += 6 + size
            offset += 4
            tracks.append({"name": name, "duration": round(duration, 1), "points": points})
    except (ScenarioError, struct.error, IndexError):
        return tracks
    return tracks


def _camera_start(data, chunks):
    if "CM" not in chunks:
        return {}
    start, length = chunks["CM"]
    if length < 52:
        return {}
    values = struct.unpack_from("<I12f", data, start)
    return {"at": [round(v, 3) for v in values[1:4]], "dir": [round(v, 5) for v in values[4:7]], "up": [round(v, 5) for v in values[7:10]]}


def _ai_params(root, script):
    params = {}
    if not script:
        return params
    for folder in AI_FOLDERS:
        path = Path(root) / folder / (script + ".xs")
        if path.is_file():
            text = path.read_text(encoding="latin-1", errors="replace")
            for name, value in AI_ASSIGNMENT.findall(text):
                params[name] = value.strip()
            handicap = AI_HANDICAP.search(text)
            if handicap:
                params["handicap"] = handicap.group(1)
            break
    return params


def read(path, label=None):
    data = unpack(Path(path).read_bytes())
    terrain = _terrain(data)
    try:
        protos = _protos(data)
        objects = _objects(data, protos)
    except ScenarioError:
        protos, objects = [], []
    try:
        triggers = trigger_data.read_triggers(data)
    except trigger_data.TriggerError:
        triggers = []
    _name_techs(triggers, _tech_names(data))
    objectives = trigger_data.read_objectives(data)
    names, teams = trigger_data.read_players(data)
    routes = _trade_routes(data, terrain["width"] * terrain["tile_size"], terrain["height"] * terrain["tile_size"])
    chunks = _top_chunks(data)
    root = Path(path).resolve().parents[2]
    player_ai = {number: {"script": script, "params": _ai_params(root, script)} for number, script in trigger_data.read_player_ai(data).items()}
    return Scenario(source=label or str(path), title=_title(data), protos=protos, objects=objects, triggers=triggers,
                    objectives=objectives, player_names=names, teams=teams, trade_routes=routes, camera_tracks=_camera_tracks(data, chunks),
                    camera_start=_camera_start(data, chunks), player_ai=player_ai, lighting=_lighting(data), **terrain)


def texture_art_path(name):
    return "art/" + name.replace("\\", "/").lower() + ".ddt"


def binary(scenario, palette):
    vertices = (scenario.width + 1) * (scenario.height + 1)
    tiles = scenario.width * scenario.height
    out = bytearray()
    out += struct.pack(f"<{vertices}f", *scenario.heights)
    out += struct.pack(f"<{vertices}f", *scenario.water_heights)
    out += scenario.water_color
    indices = []
    for tile in range(tiles):
        name = scenario.texture_of(tile)
        indices.append(palette.get(name.lower(), NO_TEXTURE) if name else NO_TEXTURE)
    out += struct.pack(f"<{tiles}H", *indices)
    out += scenario.tile_water
    return bytes(out)
