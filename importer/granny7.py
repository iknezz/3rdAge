import struct

import numpy as np

MAGIC_LE64_V7 = bytes.fromhex("e59b495e6f631f141e13eba990beedc4")
MAGIC_HEADER = struct.Struct("<16sII8x")
FILE_HEADER = struct.Struct("<IIIIIIIIII")
SECTION = struct.Struct("<11I")
RELOCATION = struct.Struct("<III")
MEMBER = struct.Struct("<IQQIIIIQ")
POINTER = 8
COMPRESSION_NAMES = {0: "none", 1: "Oodle0", 2: "Oodle1", 3: "BitKnit1", 4: "BitKnit2"}
READER_VERSION = "granny7.py (Granny file format 7)"

M_END, M_INLINE, M_REFERENCE, M_REF_TO_ARRAY, M_ARRAY_OF_REFS, M_VARIANT, M_UNSUPPORTED = range(7)
M_REF_TO_VARIANT_ARRAY, M_STRING, M_TRANSFORM, M_REAL32 = 7, 8, 9, 10
M_INT8, M_UINT8, M_BINORMAL_INT8, M_NORMAL_UINT8 = 11, 12, 13, 14
M_INT16, M_UINT16, M_BINORMAL_INT16, M_NORMAL_UINT16 = 15, 16, 17, 18
M_INT32, M_UINT32, M_REAL16, M_EMPTY_REF = 19, 20, 21, 22

SCALARS = {
    M_REAL32: "<f4", M_INT8: "i1", M_UINT8: "u1", M_BINORMAL_INT8: "i1", M_NORMAL_UINT8: "u1",
    M_INT16: "<i2", M_UINT16: "<u2", M_BINORMAL_INT16: "<i2", M_NORMAL_UINT16: "<u2",
    M_INT32: "<i4", M_UINT32: "<u4", M_REAL16: "<f2",
}
FIXED_SIZES = {
    M_REFERENCE: POINTER, M_REF_TO_ARRAY: 4 + POINTER, M_ARRAY_OF_REFS: 4 + POINTER, M_VARIANT: 2 * POINTER,
    M_REF_TO_VARIANT_ARRAY: 2 * POINTER + 4, M_STRING: POINTER, M_TRANSFORM: 68, M_EMPTY_REF: POINTER,
    M_UNSUPPORTED: 0,
}
TRANSFORM = struct.Struct("<I3f4f9f")


class Granny7Error(Exception):
    pass


def is_granny7(data):
    return data[:16] == MAGIC_LE64_V7


class Member:
    __slots__ = ("kind", "name", "reference", "width", "size")

    def __init__(self, kind, name, reference, width):
        self.kind = kind
        self.name = name
        self.reference = reference
        self.width = width
        self.size = 0


class GrannyFile:
    def __init__(self, data):
        if len(data) < MAGIC_HEADER.size + FILE_HEADER.size:
            raise Granny7Error("file is shorter than the Granny header")
        magic, header_size, header_format = MAGIC_HEADER.unpack_from(data)
        if magic != MAGIC_LE64_V7:
            raise Granny7Error(f"not a little-endian 64-bit Granny file: magic {magic.hex()}")
        fields = FILE_HEADER.unpack_from(data, MAGIC_HEADER.size)
        self.version, self.total_size, _, section_offset, section_count = fields[:5]
        if self.version != 7:
            raise Granny7Error(f"Granny file format {self.version}, this reader knows 7")
        self.root_type = (fields[5], fields[6])
        self.root_object = (fields[7], fields[8])
        self.sections = []
        self.relocations = []
        for index in range(section_count):
            (compression, offset, size, unpacked, _, _, _, reloc_offset, reloc_count,
             _, _) = SECTION.unpack_from(data, MAGIC_HEADER.size + section_offset + index * SECTION.size)
            if compression and unpacked:
                raise Granny7Error(f"section {index} is {COMPRESSION_NAMES.get(compression, compression)}-compressed")
            if offset + size > len(data):
                raise Granny7Error(f"section {index} ends past the end of the file")
            self.sections.append(data[offset:offset + size])
            table = {}
            for entry in range(reloc_count):
                at, target, target_offset = RELOCATION.unpack_from(data, reloc_offset + entry * RELOCATION.size)
                table[at] = (target, target_offset)
            self.relocations.append(table)
        self._types = {}
        self._objects = {}
        self._strings = {}

    def pointer(self, section, offset):
        return self.relocations[section].get(offset)

    def string(self, address):
        if address is None:
            return None
        if address not in self._strings:
            section, offset = address
            blob = self.sections[section]
            end = blob.find(b"\0", offset)
            self._strings[address] = blob[offset:end if end >= 0 else len(blob)].decode("utf-8", "replace")
        return self._strings[address]

    def type_at(self, address):
        if address is None:
            return None
        if address in self._types:
            return self._types[address]
        members = []
        self._types[address] = members
        section, offset = address
        blob = self.sections[section]
        while True:
            kind = struct.unpack_from("<I", blob, offset)[0]
            if kind == M_END:
                break
            name = self.string(self.pointer(section, offset + 4))
            reference = self.pointer(section, offset + 12)
            width = struct.unpack_from("<I", blob, offset + 20)[0]
            members.append(Member(kind, name, reference, width))
            offset += MEMBER.size
        for member in members:
            member.size = self.member_size(member)
        return members

    def member_size(self, member):
        count = member.width if member.width > 1 else 1
        if member.kind == M_INLINE:
            return self.struct_size(self.type_at(member.reference)) * count
        if member.kind in SCALARS:
            return np.dtype(SCALARS[member.kind]).itemsize * count
        if member.kind in FIXED_SIZES:
            return FIXED_SIZES[member.kind] * count
        raise Granny7Error(f"member {member.name!r} has unknown type {member.kind}")

    def struct_size(self, members):
        return sum(member.size for member in members)

    def layout(self, members):
        return [[member.name, member.kind, member.width] for member in members]

    def read_struct(self, members, section, offset, target=None):
        result = {} if target is None else target
        for member in members:
            result[member.name or "?"] = self.read_member(member, section, offset)
            offset += member.size
        return result

    def referenced(self, members, address):
        if address is None:
            return None
        if members is None:
            return {"$untyped": True}
        key = (address, id(members))
        if key in self._objects:
            return self._objects[key]
        result = {}
        self._objects[key] = result
        return self.read_struct(members, address[0], address[1], result)

    def read_member(self, member, section, offset):
        if member.width <= 1 or member.kind == M_STRING:
            return self.read_one(member, section, offset)
        step = member.size // member.width
        if member.kind in SCALARS:
            values = np.frombuffer(self.sections[section], dtype=SCALARS[member.kind], count=member.width, offset=offset)
            return values.astype(np.float64).tolist() if member.kind in (M_REAL32, M_REAL16) else values.tolist()
        return [self.read_one(member, section, offset + index * step) for index in range(member.width)]

    def read_one(self, member, section, offset):
        blob = self.sections[section]
        kind = member.kind
        if kind in SCALARS:
            value = np.frombuffer(blob, dtype=SCALARS[kind], count=1, offset=offset)[0]
            return float(value) if kind in (M_REAL32, M_REAL16) else int(value)
        if kind == M_INLINE:
            return self.read_struct(self.type_at(member.reference), section, offset)
        if kind == M_REFERENCE:
            return self.referenced(self.type_at(member.reference), self.pointer(section, offset))
        if kind == M_REF_TO_ARRAY:
            count = struct.unpack_from("<i", blob, offset)[0]
            address = self.pointer(section, offset + 4)
            if address is None or count <= 0:
                return []
            return self.inline_array(self.type_at(member.reference), address, count)
        if kind == M_ARRAY_OF_REFS:
            count = struct.unpack_from("<i", blob, offset)[0]
            address = self.pointer(section, offset + 4)
            if address is None or count <= 0:
                return []
            members = self.type_at(member.reference)
            return [self.referenced(members, self.pointer(address[0], address[1] + index * POINTER)) for index in range(count)]
        if kind == M_VARIANT:
            type_address = self.pointer(section, offset)
            value = self.pointer(section, offset + POINTER)
            if value is None:
                return None
            members = self.type_at(type_address)
            if members is None:
                return {"$untyped": True}
            return {"$layout": self.layout(members), "value": self.referenced(members, value)}
        if kind == M_REF_TO_VARIANT_ARRAY:
            type_address = self.pointer(section, offset)
            count = struct.unpack_from("<i", blob, offset + POINTER)[0]
            address = self.pointer(section, offset + POINTER + 4)
            members = self.type_at(type_address)
            if members is None or address is None or count <= 0:
                return None
            return {"$layout": self.layout(members), "rows": self.rows(members, address, count)}
        if kind == M_STRING:
            return self.string(self.pointer(section, offset))
        if kind == M_TRANSFORM:
            values = TRANSFORM.unpack_from(blob, offset)
            return {"flags": values[0], "position": list(values[1:4]), "orientation": list(values[4:8]),
                    "scale_shear": list(values[8:17])}
        return None

    def scalar_dtype(self, members):
        fields = []
        for index, member in enumerate(members):
            if member.kind not in SCALARS:
                return None
            shape = (member.width,) if member.width > 1 else ()
            fields.append((f"f{index}", SCALARS[member.kind], shape))
        return np.dtype(fields)

    def inline_array(self, members, address, count):
        section, offset = address
        if len(members) == 1 and members[0].width <= 1 and members[0].kind in SCALARS:
            values = np.frombuffer(self.sections[section], dtype=SCALARS[members[0].kind], count=count, offset=offset)
            return values.astype(np.float64).tolist() if members[0].kind in (M_REAL32, M_REAL16) else values.tolist()
        stride = self.struct_size(members)
        return [self.read_struct(members, section, offset + index * stride) for index in range(count)]

    def rows(self, members, address, count):
        section, offset = address
        dtype = self.scalar_dtype(members)
        if dtype is not None:
            table = np.frombuffer(self.sections[section], dtype=dtype, count=count, offset=offset)
            columns = []
            for index, member in enumerate(members):
                column = table[f"f{index}"]
                columns.append(column.astype(np.float64).tolist() if member.kind in (M_REAL32, M_REAL16) else column.tolist())
            return [list(row) for row in zip(*columns)]
        stride = self.struct_size(members)
        result = []
        for index in range(count):
            position = offset + index * stride
            row = []
            for member in members:
                row.append(self.read_member(member, section, position))
                position += member.size
            result.append(row)
        return result

    def document(self):
        members = self.type_at(self.root_type)
        info = self.referenced(members, self.root_object)
        return {"granny_version": READER_VERSION, "file_info": info}


def read_document(data):
    try:
        return GrannyFile(data).document()
    except (struct.error, IndexError, ValueError) as error:
        raise Granny7Error(f"damaged Granny 7 file: {error}") from None


def compression_of(data):
    if not is_granny7(data):
        return None
    _, section_offset, section_count = struct.unpack_from("<III", data, MAGIC_HEADER.size + 8)
    kinds = set()
    for index in range(section_count):
        compression, _, _, unpacked = struct.unpack_from("<IIII", data, MAGIC_HEADER.size + section_offset + index * SECTION.size)
        if unpacked:
            kinds.add(COMPRESSION_NAMES.get(compression, str(compression)))
    return kinds
