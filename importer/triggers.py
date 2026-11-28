import re
import struct

TRIGGER_TAG = b"TR"
TRIGGER_VERSION = 9
TEXT_KINDS = {22}
UNIT_KINDS = {4}
AREA_KINDS = {5}
MAX_TEXT = 100000
OBJECTIVE_TAG = b"OM"
OBJECTIVE_TAIL = 29
OBJECTIVE_VERSION = 7
PLAYER_TAG = b"BP"
TEAM_TAG = b"TE"
PLAYER_LENGTHS = (100, 100000)
PLAYER_VERSIONS = (120, 200)
WIDE_LIMIT = 300
HOMECITY_SUFFIX = ".xml"
AI_SCRIPT_GAP = 19
STRING_ID = re.compile(r"^\{(\d+)\}$")


class TriggerError(Exception):
    pass


class Reader:
    def __init__(self, data, offset):
        self.data = data
        self.offset = offset

    def u32(self):
        value = struct.unpack_from("<I", self.data, self.offset)[0]
        self.offset += 4
        return value

    def i32(self):
        value = struct.unpack_from("<i", self.data, self.offset)[0]
        self.offset += 4
        return value

    def u8(self):
        value = self.data[self.offset]
        self.offset += 1
        return value

    def text(self):
        length = self.u32()
        if length > MAX_TEXT:
            raise TriggerError(f"bad text length {length}")
        raw = self.data[self.offset:self.offset + length]
        self.offset += length
        return raw.rstrip(b"\x00").decode("latin-1")

    def wide(self):
        length = self.u32()
        if length > MAX_TEXT:
            raise TriggerError(f"bad wide length {length}")
        raw = self.data[self.offset:self.offset + 2 * length]
        self.offset += 2 * length
        return raw.decode("utf-16le", "replace")


def _area(text):
    try:
        return [round(float(part), 3) for part in text.split(",")][:3]
    except ValueError:
        return text


def _part(reader):
    reader.u32()
    name = reader.text()
    reader.text()
    params = {}
    for _ in range(reader.u32()):
        reader.u32()
        param = reader.text()
        reader.text()
        kind = reader.u32()
        values = []
        for _ in range(reader.u32()):
            if kind in TEXT_KINDS:
                reader.u32()
            values.append(reader.wide())
        if kind in UNIT_KINDS:
            params[param] = [value for value in values if value != ""]
        elif kind in AREA_KINDS:
            params[param] = _area(values[0]) if values else []
        else:
            params[param] = values[0] if values else ""
    reader.text()
    for _ in range(reader.u32()):
        reader.text()
        reader.u8()
        for _ in range(reader.u32()):
            reader.text()
    return {"type": name, "params": params}


def _chunk(data, tag, version):
    at = data.find(tag)
    while at >= 0:
        if at + 10 <= len(data):
            length = struct.unpack_from("<I", data, at + 2)[0]
            if at + 6 + length <= len(data) and struct.unpack_from("<I", data, at + 6)[0] == version:
                return at + 6, at + 6 + length
        at = data.find(tag, at + 1)
    return None


def read_triggers(data):
    found = _chunk(data, TRIGGER_TAG, TRIGGER_VERSION)
    if found is None:
        return []
    reader = Reader(data, found[0])
    header = [reader.u32() for _ in range(5)]
    result = []
    try:
        for _ in range(header[4]):
            lead = [reader.u32() for _ in range(4)]
            name = reader.text()
            reader.u32()
            flags = [reader.u8() for _ in range(5)]
            conditions = [_part(reader) for _ in range(reader.u32())]
            effects = [_part(reader) for _ in range(reader.u32())]
            result.append({"id": lead[1], "name": name, "group": lead[2], "active": flags[1] == 1, "immediate": flags[2] == 1,
                           "loop": flags[4] == 1, "conditions": conditions, "effects": effects})
    except (TriggerError, struct.error, IndexError) as error:
        raise TriggerError(f"trigger {len(result)}: {error}") from error
    if reader.offset > found[1]:
        raise TriggerError("triggers run past their chunk")
    return result


def read_objectives(data):
    at = data.find(OBJECTIVE_TAG)
    while at >= 0:
        try:
            reader = Reader(data, at + 6)
            length = struct.unpack_from("<I", data, at + 2)[0]
            end = at + 6 + length
            version = reader.u32()
            reader.u32()
            count = reader.u32()
            if end <= len(data) and count < 200 and version == OBJECTIVE_VERSION:
                result = []
                for _ in range(count):
                    ident = reader.u32()
                    name = reader.wide()
                    player = reader.i32()
                    reader.u32()
                    text = reader.u32()
                    inline_text = reader.wide()
                    hint = reader.u32()
                    inline_hint = reader.wide()
                    reader.offset += OBJECTIVE_TAIL
                    if reader.offset > end or ident > 10000:
                        raise TriggerError("objective table lost")
                    result.append({"id": ident, "name": name, "player": player, "text": text, "hint": hint,
                                   "inline_text": inline_text, "inline_hint": inline_hint})
                return result
        except (TriggerError, struct.error):
            pass
        at = data.find(OBJECTIVE_TAG, at + 1)
    return []


def read_players(data):
    names = {}
    for match in re.finditer(re.escape(PLAYER_TAG) + rb"(.{4})\x8f\x00\x00\x00", data, re.S):
        try:
            reader = Reader(data, match.end())
            number = reader.u32()
            reader.wide()
            name = reader.wide()
            if 0 < number <= 16 and name and number not in names:
                names[number] = name
        except (TriggerError, struct.error):
            continue
    for number, record in _player_records(data).items():
        if number not in names and record["name"]:
            names[number] = record["name"]
    teams = {}
    for match in re.finditer(re.escape(TEAM_TAG) + rb"(.{4})\x08\x00\x00\x00", data, re.S):
        try:
            reader = Reader(data, match.end())
            team = reader.u32()
            reader.wide()
            count = reader.u32()
            if count > 16:
                continue
            for _ in range(count):
                player = reader.u32()
                if 0 < player <= 16:
                    teams.setdefault(player, team)
        except (TriggerError, struct.error):
            continue
    return names, teams


def _wide_at(body, offset):
    length = struct.unpack_from("<I", body, offset)[0]
    if length > WIDE_LIMIT:
        raise TriggerError("wide string too long")
    return body[offset + 4:offset + 4 + 2 * length].decode("utf-16le", "replace"), offset + 4 + 2 * length


def _player_records(data):
    records = {}
    for match in re.finditer(re.escape(PLAYER_TAG) + rb"(.{4})(.{4})(.{4})", data, re.S):
        length, version, number = (struct.unpack("<I", group)[0] for group in match.groups())
        if not (PLAYER_LENGTHS[0] < length < PLAYER_LENGTHS[1] and PLAYER_VERSIONS[0] < version < PLAYER_VERSIONS[1] and 0 < number <= 16):
            continue
        if number in records or match.start() + 6 + length > len(data):
            continue
        body = data[match.start() + 6:match.start() + 6 + length]
        try:
            name, offset = _wide_at(body, 8)
            civ, offset = _wide_at(body, offset)
        except (TriggerError, struct.error, UnicodeDecodeError):
            continue
        script = ""
        marker = HOMECITY_SUFFIX.encode("utf-16le")
        found = body.find(marker, offset)
        if found >= 0:
            end = found + len(marker)
            try:
                script, _ = _wide_at(body, end + AI_SCRIPT_GAP)
            except (TriggerError, struct.error, UnicodeDecodeError):
                script = ""
        records[number] = {"name": name, "civ": civ, "script": script}
    return records


def read_player_ai(data):
    return {number: record["script"] for number, record in _player_records(data).items() if record["script"]}


def string_id(value):
    match = STRING_ID.match(value) if isinstance(value, str) else None
    return match.group(1) if match else None


def resolve_text(triggers, objectives, strings):
    for trigger in triggers:
        for part in trigger["conditions"] + trigger["effects"]:
            for key, value in part["params"].items():
                ident = string_id(value)
                if ident is not None:
                    part["params"][key] = strings.get(ident, "")
    resolved = []
    for objective in objectives:
        resolved.append({"id": objective["id"], "name": objective["name"], "player": objective["player"],
                         "text": strings.get(str(objective["text"]), "") or objective.get("inline_text", "") or objective["name"],
                         "hint": strings.get(str(objective["hint"]), "") or objective.get("inline_hint", "")})
    return resolved


def protos_in(triggers):
    found = set()
    for trigger in triggers:
        for part in trigger["effects"]:
            for key in ("ProtoName", "ProtoUnit"):
                value = part["params"].get(key)
                if isinstance(value, str) and value:
                    found.add(value)
    return found
