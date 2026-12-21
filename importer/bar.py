import argparse
import fnmatch
import hashlib
import json
import struct
import sys
from collections import Counter, defaultdict
from dataclasses import dataclass, field
from datetime import datetime
from pathlib import Path, PureWindowsPath

import alz4
from locate import FROZEN, HOME, WORK, find_install

REPO = HOME
OUT_DIR = WORK if FROZEN else REPO / "importer" / "out"
DEFAULT_EXTRACT_DIR = WORK / "extracted" if FROZEN else REPO / "extracted"

HEADER = struct.Struct("<4sII264sIIII")
HEADER_MAGIC = b"ESPN"
HEADER_MARKER = 0x44332211
SUPPORTED_VERSIONS = {2, 6}
ENTRY_FIXED = struct.Struct("<III8HI")
HEADER_V6 = struct.Struct("<4sII264sIIIQ")
ENTRY_V6 = struct.Struct("<QIIII")
COMPRESSED_FLAG = 1
UINT32 = struct.Struct("<I")

LOAD_ORDER = [
    "art/art1.bar",
    "art/art2.bar",
    "art/art3.bar",
    "data/data.bar",
    "sound/sound.bar",
    "sound/soundxml.bar",
    "render/render.bar",
    "fonts/fonts.bar",
    "dataP.bar",
    "art/art4.bar",
    "data/data2.bar",
    "sound/sound2.bar",
    "sound/soundxml2.bar",
    "render/render2.bar",
    "dataPX.bar",
    "art/art5.bar",
    "data/data3.bar",
    "sound/sound3.bar",
    "sound/soundxml3.bar",
    "render/render3.bar",
    "fonts/fonts3.bar",
    "dataPY.bar",
]
EXCLUDED_BY_DEFAULT = {"sound/sound1.bar"}

KNOWN_MAGICS = {
    ".ddt": b"RTS3",
    ".gr2": b"\xb8\x67\xb0\xca",
    ".wav": b"RIFF",
    ".xmb": b"X1",
    ".ttf": b"\x00\x01\x00\x00",
}
COMPRESSED_MAGICS = {b"l33t", b"l66t", b"alz4"}


class BarError(Exception):
    pass


def system_time(values):
    year, month, _, day, hour, minute, second, millisecond = values
    try:
        return datetime(year, month, day, hour, minute, second, millisecond * 1000)
    except ValueError:
        return None


def virtual_path(root, name):
    parts = [part for part in PureWindowsPath(root, name).parts if part not in (".", "")]
    return "/".join(parts)


def is_safe(path):
    pure = PureWindowsPath(path)
    return bool(path) and not pure.drive and not pure.root and ".." not in pure.parts


def extension(path):
    name = path.rsplit("/", 1)[-1].lower()
    pieces = name.split(".")
    if len(pieces) == 1:
        return "(none)"
    if pieces[-1] == "xmb" and len(pieces) > 2:
        return "." + ".".join(pieces[-2:])
    return "." + pieces[-1]


@dataclass(eq=False)
class BarEntry:
    archive: "BarArchive" = field(repr=False)
    index: int
    name: str
    path: str
    offset: int
    size: int
    size2: int
    timestamp: datetime | None
    flag: int = 0

    @property
    def key(self):
        return self.path.lower()

    @property
    def extension(self):
        return extension(self.path)

    def read(self):
        return self.archive.read(self)


class BarArchive:
    def __init__(self, path, label=None):
        self.path = Path(path)
        self.label = label or self.path.name
        self.file_size = self.path.stat().st_size
        self._handle = None
        with self.path.open("rb") as handle:
            raw = handle.read(HEADER.size)
            if len(raw) < HEADER.size:
                raise BarError(f"{self.label}: file is shorter than the {HEADER.size}-byte header")
            magic, version, marker, padding, checksum, count, table_offset, unknown = HEADER.unpack(raw)
            if magic != HEADER_MAGIC:
                raise BarError(f"{self.label}: bad magic {magic!r}")
            if version not in SUPPORTED_VERSIONS:
                raise BarError(f"{self.label}: unsupported BAR version {version}")
            if version == 6:
                handle.seek(0)
                raw = handle.read(HEADER_V6.size)
                if len(raw) < HEADER_V6.size:
                    raise BarError(f"{self.label}: file is shorter than the {HEADER_V6.size}-byte header")
                magic, version, marker, padding, checksum, count, unknown, table_offset = HEADER_V6.unpack(raw)
            if not HEADER.size <= table_offset <= self.file_size:
                raise BarError(f"{self.label}: table offset {table_offset} outside the file")
            handle.seek(table_offset)
            table = handle.read()
        self.version = version
        self.marker = marker
        self.padding_zero = not any(padding)
        self.checksum = checksum
        self.count = count
        self.table_offset = table_offset
        self.header_unknown = unknown
        self.root, self.table_count, self.entries, self.table_leftover = self._parse_table(table, count)

    def _parse_table(self, table, count):
        position = 0

        def take(size):
            nonlocal position
            if position + size > len(table):
                raise BarError(f"{self.label}: file table truncated at byte {position}")
            chunk = table[position:position + size]
            position += size
            return chunk

        root_chars = UINT32.unpack(take(4))[0]
        root = take(root_chars * 2).decode("utf-16-le")
        table_count = UINT32.unpack(take(4))[0]
        entries = []
        if self.version == 6:
            for index in range(count):
                offset, size, stored, padded, name_chars = ENTRY_V6.unpack(take(ENTRY_V6.size))
                name = take(name_chars * 2).decode("utf-16-le")
                flag = UINT32.unpack(take(4))[0]
                entries.append(BarEntry(self, index, name, virtual_path(root, name), offset, stored, size, None, flag))
            return root, table_count, entries, len(table) - position
        for index in range(count):
            offset, size, size2, *rest = ENTRY_FIXED.unpack(take(ENTRY_FIXED.size))
            stamp, name_chars = rest[:8], rest[8]
            name = take(name_chars * 2).decode("utf-16-le")
            entries.append(
                BarEntry(self, index, name, virtual_path(root, name), offset, size, size2, system_time(stamp))
            )
        return root, table_count, entries, len(table) - position

    def _file(self):
        if self._handle is None:
            self._handle = self.path.open("rb")
        return self._handle

    def read(self, entry, limit=None):
        handle = self._file()
        handle.seek(entry.offset)
        size = entry.size if limit is None else min(limit, entry.size)
        data = handle.read(size)
        if len(data) != size:
            raise BarError(f"{self.label}: {entry.path} ends past the end of the archive")
        if limit is None and entry.flag == COMPRESSED_FLAG and alz4.is_alz4(data):
            try:
                return alz4.decompress(data)
            except alz4.Alz4Error as error:
                raise BarError(f"{self.label}: {entry.path}: {error}") from None
        return data

    def close(self):
        if self._handle is not None:
            self._handle.close()
            self._handle = None

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.close()


def discover_archives(root):
    found = {}
    for path in Path(root).rglob("*"):
        if path.is_file() and path.suffix.lower() == ".bar" and REPO not in path.resolve().parents:
            found[path.relative_to(root).as_posix().lower()] = path
    return found


def ordered_archives(root, include=None, everything=False):
    found = discover_archives(root)
    order = [key.lower() for key in LOAD_ORDER]
    known = [key for key in order if key in found]
    unknown = sorted(key for key in found if key not in order)
    keys = known + unknown
    if everything:
        return [(found[key].relative_to(root).as_posix(), found[key]) for key in keys]
    if include is None:
        keys = [key for key in keys if key not in EXCLUDED_BY_DEFAULT]
    else:
        wanted = []
        for item in include:
            matches = match_archive(found, item)
            if not matches:
                raise BarError(f"no archive matches {item!r}")
            wanted += matches
        keys = [key for key in keys if key in wanted]
    return [(found[key].relative_to(root).as_posix(), found[key]) for key in keys]


def match_archive(found, item):
    text = item.replace("\\", "/").lower()
    candidate = Path(item)
    if candidate.is_file():
        resolved = candidate.resolve()
        return [key for key, path in found.items() if path.resolve() == resolved]
    exact = [key for key in found if key == text]
    if exact:
        return exact
    return [key for key in found if key.rsplit("/", 1)[-1] == text or key.rsplit("/", 1)[-1] == text + ".bar"]


class ArchiveSet:
    def __init__(self, root, include=None, everything=False):
        self.root = Path(root)
        self.archives = [BarArchive(path, label) for label, path in ordered_archives(self.root, include, everything)]
        self.history = defaultdict(list)
        for archive in self.archives:
            for entry in archive.entries:
                self.history[entry.key].append(entry)
        self.files = {key: versions[-1] for key, versions in self.history.items()}

    def get(self, path):
        return self.files.get(path.replace("\\", "/").lower())

    def read(self, path):
        entry = self.get(path)
        if entry is None:
            raise KeyError(path)
        return entry.read()

    def glob(self, pattern):
        pattern = pattern.replace("\\", "/").lower()
        return [self.files[key] for key in sorted(self.files) if fnmatch.fnmatchcase(key, pattern)]

    def close(self):
        for archive in self.archives:
            archive.close()

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.close()


def human(size):
    for unit in ("B", "KB", "MB", "GB"):
        if size < 1024 or unit == "GB":
            return f"{size:.0f} {unit}" if unit == "B" else f"{size:.1f} {unit}"
        size /= 1024


def stamp_text(stamp):
    return stamp.strftime("%Y-%m-%d %H:%M") if stamp else "----------------"


def verify_archive(archive):
    errors, warnings = [], []
    if archive.marker != HEADER_MARKER:
        errors.append(f"header marker 0x{archive.marker:08X}")
    if not archive.padding_zero:
        errors.append("header padding is not zero")
    if archive.table_count != archive.count:
        errors.append(f"table count {archive.table_count} != header count {archive.count}")
    if archive.table_leftover:
        errors.append(f"{archive.table_leftover} unparsed bytes after the file table")

    expected = HEADER.size
    gaps = overlaps = 0
    for entry in sorted(archive.entries, key=lambda e: e.offset):
        if entry.offset > expected:
            gaps += 1
        elif entry.offset < expected:
            overlaps += 1
        expected = max(expected, entry.offset + entry.size)
    if gaps:
        errors.append(f"{gaps} gaps between entries")
    if overlaps:
        errors.append(f"{overlaps} overlapping entries")
    if expected != archive.table_offset:
        errors.append(f"data ends at {expected}, table starts at {archive.table_offset}")

    unsafe = [entry.path for entry in archive.entries if not is_safe(entry.path)]
    if unsafe:
        errors.append(f"{len(unsafe)} unsafe names, e.g. {unsafe[0]!r}")
    groups = defaultdict(list)
    for entry in archive.entries:
        groups[entry.key].append(entry)
    identical, conflicting = [], []
    for key, versions in groups.items():
        if len(versions) > 1:
            same = len({(e.size, hashlib.sha1(e.read()).digest()) for e in versions}) == 1
            (identical if same else conflicting).append(key)
    if conflicting:
        errors.append(f"{len(conflicting)} duplicate names with different content, e.g. {conflicting[0]!r}")
    if identical:
        warnings.append(f"{len(identical)} duplicate names with identical content (case differs), e.g. {identical[0]!r}")

    size_mismatch = sum(1 for entry in archive.entries if entry.size != entry.size2)
    if size_mismatch:
        warnings.append(f"{size_mismatch} entries where size != size2")
    bad_stamps = sum(1 for entry in archive.entries if entry.timestamp is None)
    if bad_stamps:
        warnings.append(f"{bad_stamps} entries with an invalid timestamp")

    magics = defaultdict(Counter)
    mismatched = Counter()
    compressed = Counter()
    for entry in archive.entries:
        head = archive.read(entry, 4)
        magics[entry.extension][head.hex()] += 1
        base = "." + entry.extension.rsplit(".", 1)[-1]
        expected_magic = KNOWN_MAGICS.get(base)
        if expected_magic and not head.startswith(expected_magic[:len(head)]) and entry.size:
            mismatched[entry.extension] += 1
        if head in COMPRESSED_MAGICS:
            compressed[head.decode()] += 1
    if mismatched:
        warnings.append("unexpected magic: " + ", ".join(f"{ext} x{n}" for ext, n in mismatched.items()))
    if compressed:
        warnings.append("compressed entries: " + ", ".join(f"{magic} x{n}" for magic, n in compressed.items()))

    years = Counter(entry.timestamp.year for entry in archive.entries if entry.timestamp)
    return {
        "archive": archive.label,
        "entries": archive.count,
        "root": archive.root,
        "errors": errors,
        "warnings": warnings,
        "years": dict(sorted(years.items())),
        "magics": {ext: dict(counter.most_common()) for ext, counter in sorted(magics.items())},
    }


def cmd_verify(archive_set, args):
    results = []
    failed = 0
    for archive in archive_set.archives:
        result = verify_archive(archive)
        results.append(result)
        status = "FAIL" if result["errors"] else "ok"
        failed += bool(result["errors"])
        years = ",".join(str(year) for year in result["years"]) or "-"
        print(f"{status:4}  {archive.label:22} {archive.count:6} entries  root={archive.root!r:10} years={years}")
        for message in result["errors"]:
            print(f"        error: {message}")
        for message in result["warnings"]:
            print(f"        warning: {message}")
    magics = defaultdict(Counter)
    for result in results:
        for ext, counter in result["magics"].items():
            magics[ext].update(counter)
    print()
    print("First 4 bytes by extension (all archives):")
    for ext, counter in sorted(magics.items(), key=lambda item: -sum(item[1].values())):
        shown = ", ".join(f"{bytes.fromhex(h)!r} x{n}" for h, n in counter.most_common(3))
        more = f" (+{len(counter) - 3} other)" if len(counter) > 3 else ""
        print(f"  {ext:22} {sum(counter.values()):6}  {shown}{more}")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "bar_verify.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
    print()
    print(f"{len(results) - failed}/{len(results)} archives passed. Details: importer/out/bar_verify.json")
    return 1 if failed else 0


def cmd_stats(archive_set, args):
    total = Counter()
    for archive in archive_set.archives:
        counts = Counter(entry.extension for entry in archive.entries)
        size = sum(entry.size for entry in archive.entries)
        top = ", ".join(f"{ext} {n}" for ext, n in counts.most_common(args.top))
        print(f"{archive.label:22} {archive.count:6} entries {human(size):>9}  {top}")
    winners = archive_set.files.values()
    total.update(entry.extension for entry in winners)
    overridden = sum(1 for versions in archive_set.history.values() if len(versions) > 1)
    print()
    print(f"Resolved files: {len(archive_set.files)} ({overridden} paths exist in more than one archive; the later archive wins)")
    print("By extension: " + ", ".join(f"{ext} {n}" for ext, n in total.most_common()))
    return 0


def cmd_list(archive_set, args):
    entries = archive_set.glob(args.glob)
    for entry in entries:
        versions = archive_set.history[entry.key]
        print(f"{entry.archive.label:22} {entry.size:>10}  {stamp_text(entry.timestamp)}  {entry.path}")
        if args.history and len(versions) > 1:
            for older in versions[:-1]:
                print(f"{'  overrides ' + older.archive.label:34} {older.size:>10}  {stamp_text(older.timestamp)}")
    print(f"{len(entries)} files", file=sys.stderr)
    return 0


def cmd_extract(archive_set, args):
    out = Path(args.out).resolve()
    entries = archive_set.glob(args.glob)
    written = skipped = refused = 0
    total_bytes = 0
    for number, entry in enumerate(entries, 1):
        if not is_safe(entry.path):
            refused += 1
            print(f"refused unsafe path: {entry.path!r}", file=sys.stderr)
            continue
        target = out.joinpath(*entry.path.split("/"))
        if out not in target.resolve().parents:
            refused += 1
            print(f"refused path outside output folder: {entry.path!r}", file=sys.stderr)
            continue
        if not args.force and target.is_file() and target.stat().st_size == entry.size:
            skipped += 1
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        data = entry.read()
        target.write_bytes(data)
        written += 1
        total_bytes += len(data)
        if number % 2000 == 0:
            print(f"  {number}/{len(entries)}", file=sys.stderr)
    print(f"{written} written ({human(total_bytes)}), {skipped} unchanged, {refused} refused -> {out}")
    return 1 if refused else 0


def digest(entry):
    return hashlib.sha1(entry.read()).hexdigest()


def cmd_diff(archive_set, args):
    if len(archive_set.archives) != 2:
        print("diff needs exactly two archives", file=sys.stderr)
        return 2
    first, second = archive_set.archives
    a = {entry.key: entry for entry in first.entries}
    b = {entry.key: entry for entry in second.entries}
    only_a = sorted(set(a) - set(b))
    only_b = sorted(set(b) - set(a))
    changed = []
    same = 0
    for key in sorted(set(a) & set(b)):
        if a[key].size != b[key].size or digest(a[key]) != digest(b[key]):
            changed.append(key)
        else:
            same += 1
    limit = None if args.full else 40
    print(f"{first.label} vs {second.label}: {same} identical, {len(changed)} different, "
          f"{len(only_a)} only in {first.label}, {len(only_b)} only in {second.label}")
    for title, keys in ((f"only in {first.label}", only_a), (f"only in {second.label}", only_b), ("different", changed)):
        if keys:
            print(f"\n{title}:")
            for key in keys[:limit]:
                left = a.get(key)
                right = b.get(key)
                sizes = " -> ".join(str(e.size) for e in (left, right) if e)
                print(f"  {(left or right).path}  ({sizes})")
            if limit and len(keys) > limit:
                print(f"  ... {len(keys) - limit} more (use --full)")
    return 0


def build_parser():
    parser = argparse.ArgumentParser(prog="bar.py")
    parser.add_argument("--install")
    sub = parser.add_subparsers(dest="command", required=True)

    verify = sub.add_parser("verify")
    verify.add_argument("archives", nargs="*")

    stats = sub.add_parser("stats")
    stats.add_argument("archives", nargs="*")
    stats.add_argument("--top", type=int, default=6)

    listing = sub.add_parser("list")
    listing.add_argument("archives", nargs="*")
    listing.add_argument("--glob", default="*")
    listing.add_argument("--history", action="store_true")

    extract = sub.add_parser("extract")
    extract.add_argument("archives", nargs="*")
    extract.add_argument("--glob", default="*")
    extract.add_argument("--out", default=str(DEFAULT_EXTRACT_DIR))
    extract.add_argument("--force", action="store_true")

    diff = sub.add_parser("diff")
    diff.add_argument("archives", nargs=2)
    diff.add_argument("--full", action="store_true")
    return parser


COMMANDS = {"verify": cmd_verify, "stats": cmd_stats, "list": cmd_list, "extract": cmd_extract, "diff": cmd_diff}


def main(argv=None):
    args = build_parser().parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    root = find_install(args.install)
    if root is None:
        print("AoE3 install not found. Pass --install with the folder that contains age3.exe.", file=sys.stderr)
        return 1
    try:
        everything = args.command == "verify" and not args.archives
        archive_set = ArchiveSet(root, args.archives or None, everything)
    except BarError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    with archive_set:
        return COMMANDS[args.command](archive_set, args)


if __name__ == "__main__":
    sys.exit(main())
