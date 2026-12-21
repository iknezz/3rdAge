import argparse
import json
import random
import struct
import sys
import time
from collections import Counter
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np
from PIL import Image

from bar import DEFAULT_EXTRACT_DIR, OUT_DIR, REPO, ArchiveSet, BarError, is_safe
from locate import find_install

MAGIC = b"RTS3"
HEADER = struct.Struct("<4sBBBBII")
PALETTE_HEADER = struct.Struct("<I5I")
MIP_ENTRY = struct.Struct("<II")

FORMATS = {
    1: "bgra",
    3: "palette8",
    4: "dxt1",
    5: "dxt1a",
    7: "grey8",
    8: "dxt3",
    9: "dxt5",
}
BCN_TYPES = {"dxt1": 1, "dxt1a": 1, "dxt3": 2, "dxt5": 3}
BLOCK_BYTES = {"dxt1": 8, "dxt1a": 8, "dxt3": 16, "dxt5": 16}
PIXEL_BYTES = {"bgra": 4, "palette8": 1, "grey8": 1}
ALPHA_TYPES = {0: "none", 1: "player_color", 4: "transparency", 8: "blend"}
USAGE_CUBE = 0x08


class DdtError(Exception):
    pass


@dataclass
class DdtInfo:
    usage: int
    alpha: int
    format: int
    mip_count: int
    width: int
    height: int
    faces: int
    mips: list = field(default_factory=list)
    palette_entries: int = 0
    palette_offsets: tuple = ()
    warnings: list = field(default_factory=list)

    @property
    def kind(self):
        return FORMATS[self.format]

    @property
    def alpha_type(self):
        return ALPHA_TYPES.get(self.alpha, f"unknown_{self.alpha}")

    @property
    def is_normal_map(self):
        return self.format == 9

    def level_size(self, level):
        return max(1, self.width >> level), max(1, self.height >> level)

    def expected_length(self, level):
        width, height = self.level_size(level)
        if self.kind in BLOCK_BYTES:
            return ((width + 3) // 4) * ((height + 3) // 4) * BLOCK_BYTES[self.kind]
        return width * height * PIXEL_BYTES[self.kind]

    def mip(self, level, face=0):
        return self.mips[level * self.faces + face]

    def summary(self):
        return {
            "width": self.width,
            "height": self.height,
            "format": self.kind,
            "alpha": self.alpha_type,
            "usage": self.usage,
            "mips": self.mip_count,
            "faces": self.faces,
            "normal_map": "dxt5nm" if self.is_normal_map else None,
        }


def parse(data):
    if len(data) < HEADER.size:
        raise DdtError(f"{len(data)} bytes is shorter than the DDT header")
    magic, usage, alpha, fmt, mip_count, width, height = HEADER.unpack_from(data)
    if magic != MAGIC:
        raise DdtError(f"not a DDT (magic {magic!r})")
    if fmt not in FORMATS:
        raise DdtError(f"unknown format {fmt}")
    if mip_count < 1 or width < 1 or height < 1 or width > 16384 or height > 16384:
        raise DdtError(f"implausible header: {width}x{height}, {mip_count} mips")
    info = DdtInfo(usage, alpha, fmt, mip_count, width, height, 6 if usage & USAGE_CUBE else 1)
    table = HEADER.size
    if info.kind == "palette8":
        if len(data) < table + PALETTE_HEADER.size:
            raise DdtError("palette header truncated")
        entries, *offsets = PALETTE_HEADER.unpack_from(data, table)
        info.palette_entries = entries
        info.palette_offsets = tuple(offsets)
        table += PALETTE_HEADER.size
    count = mip_count * info.faces
    if table + count * MIP_ENTRY.size > len(data):
        raise DdtError("mip table runs past the end of the file")
    for index in range(count):
        offset, length = MIP_ENTRY.unpack_from(data, table + index * MIP_ENTRY.size)
        if offset + length > len(data):
            raise DdtError(f"mip {index} ({offset}+{length}) runs past the end of the file ({len(data)})")
        info.mips.append((offset, length))
    for level in range(mip_count):
        expected = info.expected_length(level)
        for face in range(info.faces):
            length = info.mip(level, face)[1]
            if length < expected and level == 0:
                raise DdtError(f"mip {level} face {face}: {length} bytes, needs {expected}")
            if length < expected:
                info.warnings.append(f"mip {level} face {face}: {length} bytes, needs {expected}")
            if length > expected:
                info.warnings.append(f"mip {level} face {face}: {length} bytes, {expected} needed")
    return info


def rgb565(values):
    return np.stack(
        [((values >> 11) & 31) * 255 // 31, ((values >> 5) & 63) * 255 // 63, (values & 31) * 255 // 31], axis=1
    )


def rgb1555(values):
    return np.stack(
        [((values >> 10) & 31) * 255 // 31, ((values >> 5) & 31) * 255 // 31, (values & 31) * 255 // 31], axis=1
    )


def palette_colors(data, info):
    entries = info.palette_entries
    bgrx, packed565, packed1555 = info.palette_offsets[:3]
    if bgrx:
        raw = np.frombuffer(data, np.uint8, entries * 4, bgrx).reshape(entries, 4)
        return raw[:, [2, 1, 0]]
    if packed565:
        return rgb565(np.frombuffer(data, "<u2", entries, packed565).astype(np.int32)).astype(np.uint8)
    if packed1555:
        return rgb1555(np.frombuffer(data, "<u2", entries, packed1555).astype(np.int32)).astype(np.uint8)
    raise DdtError("palette format has no palette")


def decode_face(data, info, level=0, face=0):
    offset, _ = info.mip(level, face)
    width, height = info.level_size(level)
    length = info.expected_length(level)
    pixels = data[offset:offset + length]
    kind = info.kind
    if kind in BCN_TYPES:
        padded = ((width + 3) // 4 * 4, (height + 3) // 4 * 4)
        image = Image.frombytes("RGBA", padded, pixels, "bcn", BCN_TYPES[kind])
        return image.crop((0, 0, width, height)) if padded != (width, height) else image
    if kind == "bgra":
        return Image.frombytes("RGBA", (width, height), pixels, "raw", "BGRA")
    if kind == "grey8":
        return Image.frombytes("L", (width, height), pixels)
    colors = palette_colors(data, info)
    indices = np.frombuffer(pixels, np.uint8).reshape(height, width)
    if int(indices.max()) >= len(colors):
        raise DdtError(f"palette index {int(indices.max())} out of range ({len(colors)} entries)")
    return Image.fromarray(colors[indices], "RGB")


def decode(data, level=0):
    info = parse(data)
    if level >= info.mip_count:
        raise DdtError(f"level {level} requested, file has {info.mip_count}")
    faces = [decode_face(data, info, level, face) for face in range(info.faces)]
    if len(faces) == 1:
        image = faces[0]
    else:
        width, height = faces[0].size
        image = Image.new(faces[0].mode, (width * len(faces), height))
        for index, face in enumerate(faces):
            image.paste(face, (index * width, 0))
    if image.mode == "RGBA" and image.getextrema()[3][0] == 255:
        image = image.convert("RGB")
    return info, image


def png_path(path):
    return path[:-4] + ".png" if path.lower().endswith(".ddt") else path + ".png"


def is_ddt(path):
    return path.lower().endswith(".ddt")


def loose_files(root):
    return sorted(
        (p for p in Path(root).rglob("*") if p.is_file() and is_ddt(p.name) and REPO not in p.resolve().parents),
        key=lambda p: p.as_posix().lower(),
    )


def write_png(image, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target, "PNG", compress_level=6)


def update_index(out, records):
    index_file = out / "ddt_index.json"
    index = json.loads(index_file.read_text(encoding="utf-8")) if index_file.is_file() else {}
    index.update(records)
    index_file.write_text(json.dumps(dict(sorted(index.items())), indent=1), encoding="utf-8")


def convert_entries(entries, out, force):
    out = out.resolve()
    written = skipped = failed = 0
    records = {}
    for entry in entries:
        target_path = png_path(entry.path)
        target = out.joinpath(*target_path.split("/"))
        if not is_safe(target_path) or out not in target.resolve().parents:
            failed += 1
            print(f"refused unsafe path: {entry.path!r}", file=sys.stderr)
            continue
        data = entry.read()
        try:
            info = parse(data)
        except DdtError as error:
            failed += 1
            print(f"failed: {entry.archive.label}:{entry.path}: {error}", file=sys.stderr)
            continue
        records[target_path] = {"source": entry.path, "archive": entry.archive.label, **info.summary()}
        if not force and target.is_file():
            skipped += 1
            continue
        try:
            _, image = decode(data)
        except DdtError as error:
            failed += 1
            print(f"failed: {entry.archive.label}:{entry.path}: {error}", file=sys.stderr)
            continue
        write_png(image, target)
        written += 1
    if records:
        out.mkdir(parents=True, exist_ok=True)
        update_index(out, records)
    return written, skipped, failed


def cmd_show(root, args):
    with ArchiveSet(root) as archive_set:
        entry = archive_set.get(args.target)
        data = entry.read() if entry else Path(args.target).read_bytes()
    info = parse(data)
    print(json.dumps({**info.summary(), "mip_table": info.mips, "palette_entries": info.palette_entries,
                      "warnings": info.warnings}, indent=1))
    return 0


def cmd_convert(root, args):
    with ArchiveSet(root) as archive_set:
        entries = [entry for entry in archive_set.glob(args.glob) if is_ddt(entry.path)]
        started = time.perf_counter()
        written, skipped, failed = convert_entries(entries, Path(args.out), args.force)
    print(f"{written} written, {skipped} already there, {failed} failed in {time.perf_counter() - started:.1f}s -> {Path(args.out).resolve()}")
    return 1 if failed else 0


def cmd_sample(root, args):
    with ArchiveSet(root) as archive_set:
        pool = sorted((entry for entry in archive_set.files.values() if is_ddt(entry.path)), key=lambda e: e.key)
        pool = [entry for entry in pool if entry.archive.read(entry, 4) == MAGIC]
        picked = random.Random(args.seed).sample(pool, args.count)
        out = Path(args.out)
        written, skipped, failed = convert_entries(picked, out, True)
        for entry in picked:
            print(png_path(entry.path))
    print(f"{written} PNGs from seed {args.seed} -> {out.resolve()}")
    return 1 if failed else 0


def cmd_verify(root, args):
    started = time.perf_counter()
    stats = Counter()
    kinds = Counter()
    pixels = 0
    failures, warnings, skipped = [], [], []

    def check(data, label):
        nonlocal pixels
        if data[:4] != MAGIC:
            skipped.append({"source": label, "reason": "empty file" if not data else f"not a DDT, starts {data[:4].hex()}"})
            return
        try:
            info, image = decode(data)
        except (DdtError, ValueError, OSError) as error:
            failures.append({"source": label, "error": f"{type(error).__name__}: {error}"})
            return
        stats["ok"] += 1
        kinds[(info.kind, info.alpha_type, "cube" if info.faces == 6 else "2d")] += 1
        pixels += image.width * image.height
        for warning in info.warnings:
            warnings.append({"source": label, "warning": warning})

    with ArchiveSet(root, everything=True) as archive_set:
        for archive in archive_set.archives:
            for entry in archive.entries:
                if is_ddt(entry.path):
                    stats["total"] += 1
                    check(entry.read(), f"{archive.label}:{entry.path}")
    for path in loose_files(root):
        stats["total"] += 1
        stats["loose"] += 1
        check(path.read_bytes(), path.relative_to(root).as_posix())

    print(f"{stats['total']} .ddt files ({stats['total'] - stats['loose']} in archives, {stats['loose']} loose on disk)")
    print(f"{stats['ok']} decoded, {len(failures)} failed, {len(skipped)} skipped (not DDT data), "
          f"{pixels / 1e6:.0f} Mpixels in {time.perf_counter() - started:.0f}s")
    print("by format / alpha / layout:")
    for (kind, alpha, layout), count in sorted(kinds.items(), key=lambda item: -item[1]):
        print(f"  {kind:9} {alpha:13} {layout:5} {count:6}")
    for item in skipped:
        print(f"  skipped {item['source']}: {item['reason']}")
    for item in warnings[:10]:
        print(f"  warning {item['source']}: {item['warning']}")
    if len(warnings) > 10:
        print(f"  ... {len(warnings) - 10} more warnings in importer/out/ddt_verify.json")
    for item in failures[:20]:
        print(f"  FAIL {item['source']}: {item['error']}")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    report = {"total": stats["total"], "ok": stats["ok"], "pixels": pixels,
              "kinds": {" / ".join(key): value for key, value in kinds.items()},
              "skipped": skipped, "warnings": warnings, "failures": failures}
    (OUT_DIR / "ddt_verify.json").write_text(json.dumps(report, indent=1), encoding="utf-8")
    return 1 if failures else 0


def build_parser():
    parser = argparse.ArgumentParser(prog="ddt.py")
    parser.add_argument("--install")
    sub = parser.add_subparsers(dest="command", required=True)

    show = sub.add_parser("show")
    show.add_argument("target")

    convert = sub.add_parser("convert")
    convert.add_argument("--glob", default="*")
    convert.add_argument("--out", default=str(DEFAULT_EXTRACT_DIR))
    convert.add_argument("--force", action="store_true")

    sample = sub.add_parser("sample")
    sample.add_argument("--count", type=int, default=10)
    sample.add_argument("--seed", type=int, default=1)
    sample.add_argument("--out", default=str(DEFAULT_EXTRACT_DIR / "_sample"))

    sub.add_parser("verify")
    return parser


COMMANDS = {"show": cmd_show, "convert": cmd_convert, "sample": cmd_sample, "verify": cmd_verify}


def main(argv=None):
    args = build_parser().parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    root = find_install(args.install)
    if root is None:
        print("AoE3 install not found. Pass --install with the folder that contains age3.exe.", file=sys.stderr)
        return 1
    try:
        return COMMANDS[args.command](root, args)
    except (DdtError, BarError, OSError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
