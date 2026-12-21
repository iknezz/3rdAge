import struct

MAGIC = b"alz4"
HEADER = struct.Struct("<4sIII")
SUPPORTED_VERSION = 1


class Alz4Error(Exception):
    pass


def lz4_block(source, size):
    out = bytearray()
    position = 0
    end = len(source)
    while position < end:
        token = source[position]
        position += 1
        literal = token >> 4
        if literal == 15:
            while True:
                extra = source[position]
                position += 1
                literal += extra
                if extra != 255:
                    break
        out += source[position:position + literal]
        position += literal
        if position >= end:
            break
        offset = source[position] | (source[position + 1] << 8)
        position += 2
        if offset == 0 or offset > len(out):
            raise Alz4Error(f"match offset {offset} outside the {len(out)} bytes written")
        length = token & 15
        if length == 15:
            while True:
                extra = source[position]
                position += 1
                length += extra
                if extra != 255:
                    break
        length += 4
        start = len(out) - offset
        if offset >= length:
            out += out[start:start + length]
        else:
            pattern = bytes(out[start:])
            out += (pattern * (length // offset + 1))[:length]
    if len(out) != size:
        raise Alz4Error(f"LZ4 block gave {len(out)} bytes, header says {size}")
    return bytes(out)


def is_alz4(data):
    return data[:4] == MAGIC


def decompress(data):
    if len(data) < HEADER.size:
        raise Alz4Error("alz4 header truncated")
    magic, size, packed, version = HEADER.unpack_from(data)
    if magic != MAGIC:
        raise Alz4Error(f"not alz4: {magic!r}")
    if version != SUPPORTED_VERSION:
        raise Alz4Error(f"alz4 version {version}")
    if HEADER.size + packed > len(data):
        raise Alz4Error(f"alz4 says {packed} packed bytes, only {len(data) - HEADER.size} present")
    return lz4_block(data[HEADER.size:HEADER.size + packed], size)
