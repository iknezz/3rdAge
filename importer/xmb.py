import argparse
import fnmatch
import json
import re
import struct
import sys
import xml.etree.ElementTree as ET
import zlib
from collections import Counter
from pathlib import Path

from bar import DEFAULT_EXTRACT_DIR, OUT_DIR, REPO, ArchiveSet, BarError, is_safe
from locate import find_install

L33T_MAGIC = b"l33t"
XMB_MAGIC = b"X1"
ROOT_MAGIC = b"XR"
NODE_MAGIC = b"XN"
SUPPORTED_HEADERS = {(4, 8)}
INVALID_XML_CHARS = re.compile("[\x00-\x08\x0b\x0c\x0e-\x1f￾￿\ud800-\udfff]")
XML_DECLARATION = '<?xml version="1.0" encoding="utf-8"?>\n'


class XmbError(Exception):
    pass


def unwrap(data):
    if data[:4] != L33T_MAGIC:
        return data, False
    if len(data) < 8:
        raise XmbError("l33t header truncated")
    size = struct.unpack_from("<I", data, 4)[0]
    try:
        raw = zlib.decompress(data[8:])
    except zlib.error as error:
        raise XmbError(f"l33t zlib stream: {error}") from None
    if len(raw) != size:
        raise XmbError(f"l33t says {size} bytes, zlib gave {len(raw)}")
    return raw, True


class Reader:
    def __init__(self, data):
        self.data = data
        self.position = 0

    def take(self, size):
        end = self.position + size
        if end > len(self.data):
            raise XmbError(f"truncated at byte {self.position} (wanted {size} more)")
        chunk = self.data[self.position:end]
        self.position = end
        return chunk

    def u32(self):
        return struct.unpack("<I", self.take(4))[0]

    def string(self):
        chars = self.u32()
        try:
            return self.take(chars * 2).decode("utf-16-le", errors="surrogatepass")
        except UnicodeDecodeError as error:
            raise XmbError(f"bad UTF-16 at byte {self.position}: {error}") from None

    def magic(self, expected):
        found = self.take(len(expected))
        if found != expected:
            raise XmbError(f"expected {expected!r} at byte {self.position - len(expected)}, found {found!r}")


class Document:
    def __init__(self, root, version, compressed, element_names, attribute_names, lines, warnings):
        self.root = root
        self.version = version
        self.compressed = compressed
        self.element_names = element_names
        self.attribute_names = attribute_names
        self.lines = lines
        self.warnings = warnings


def decode(data):
    raw, compressed = unwrap(data)
    reader = Reader(raw)
    reader.magic(XMB_MAGIC)
    length = reader.u32()
    if length != len(raw) - 6:
        raise XmbError(f"X1 length {length} does not match the file ({len(raw) - 6} bytes after it)")
    reader.magic(ROOT_MAGIC)
    header = (reader.u32(), reader.u32())
    if header not in SUPPORTED_HEADERS:
        raise XmbError(f"unsupported XR header {header}")
    element_names = [reader.string() for _ in range(reader.u32())]
    attribute_names = [reader.string() for _ in range(reader.u32())]
    lines = {}
    warnings = []
    root = read_node(reader, element_names, attribute_names, lines, warnings, 0)
    if reader.position != len(raw):
        raise XmbError(f"{len(raw) - reader.position} bytes left after the root node")
    return Document(root, header[1], compressed, element_names, attribute_names, lines, warnings)


def read_node(reader, element_names, attribute_names, lines, warnings, depth):
    if depth > 256:
        raise XmbError("nodes nested deeper than 256 levels")
    reader.magic(NODE_MAGIC)
    length = reader.u32()
    end = reader.position + length
    text = reader.string()
    name_index = reader.u32()
    line = reader.u32()
    if name_index >= len(element_names):
        raise XmbError(f"element name index {name_index} out of range ({len(element_names)} names)")
    element = ET.Element(element_names[name_index])
    lines[element] = line
    for _ in range(reader.u32()):
        attribute_index = reader.u32()
        if attribute_index >= len(attribute_names):
            raise XmbError(f"attribute name index {attribute_index} out of range ({len(attribute_names)} names)")
        name = attribute_names[attribute_index]
        value = reader.string()
        if name in element.attrib:
            kind = "same value" if element.attrib[name] == value else f"{element.attrib[name]!r} replaced by {value!r}"
            warnings.append(f"duplicate attribute {name!r} on <{element.tag}> line {line} ({kind})")
        element.set(name, value)
    if text:
        element.text = text
    for _ in range(reader.u32()):
        element.append(read_node(reader, element_names, attribute_names, lines, warnings, depth + 1))
    if reader.position != end:
        raise XmbError(f"<{element.tag}> (line {line}) declares {length} bytes but spans {reader.position - end + length}")
    return element


def invalid_characters(root):
    count = 0
    for element in root.iter():
        for value in [element.text or "", *element.attrib.values()]:
            count += len(INVALID_XML_CHARS.findall(value))
    return count


def to_xml(root):
    ET.indent(root, space="  ")
    return XML_DECLARATION + ET.tostring(root, encoding="unicode") + "\n"


def xml_path(path):
    return path[:-4] if path.lower().endswith(".xmb") else path + ".xml"


def is_xmb(path):
    return path.lower().endswith(".xmb")


def loose_files(root):
    return sorted(
        (p for p in Path(root).rglob("*") if p.is_file() and is_xmb(p.name) and REPO not in p.resolve().parents),
        key=lambda p: p.as_posix().lower(),
    )


def load_source(root, target):
    candidate = Path(target)
    if candidate.is_file():
        return candidate.read_bytes(), str(candidate)
    with ArchiveSet(root) as archive_set:
        entry = archive_set.get(target)
        if entry is None:
            matches = archive_set.glob(target)
            if len(matches) != 1:
                raise XmbError(f"{target!r}: {len(matches)} archive files match; give one path")
            entry = matches[0]
        return entry.read(), f"{entry.archive.label}:{entry.path}"


def cmd_show(root, args):
    data, label = load_source(root, args.target)
    document = decode(data)
    print(f"{label}: XMB v{document.version}{', l33t-compressed' if document.compressed else ''}", file=sys.stderr)
    sys.stdout.write(to_xml(document.root))
    return 0


def cmd_convert(root, args):
    out = Path(args.out).resolve()
    written = skipped = failed = 0
    with ArchiveSet(root) as archive_set:
        entries = [entry for entry in archive_set.glob(args.glob) if is_xmb(entry.path)]
        for entry in entries:
            target_path = xml_path(entry.path)
            target = out.joinpath(*target_path.split("/"))
            if not is_safe(target_path) or out not in target.resolve().parents:
                failed += 1
                print(f"refused unsafe path: {entry.path!r}", file=sys.stderr)
                continue
            if not args.force and target.is_file():
                skipped += 1
                continue
            try:
                text = to_xml(decode(entry.read()).root)
            except XmbError as error:
                failed += 1
                print(f"failed: {entry.archive.label}:{entry.path}: {error}", file=sys.stderr)
                continue
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(text, encoding="utf-8", newline="\n")
            written += 1
    print(f"{written} written, {skipped} already there, {failed} failed -> {out}")
    return 1 if failed else 0


def check(data, label, stats, failures):
    try:
        document = decode(data)
    except XmbError as error:
        failures.append({"source": label, "error": f"decode: {error}"})
        return
    for warning in document.warnings:
        stats["warnings"].append({"source": label, "warning": warning})
    stats["compressed"] += document.compressed
    stats["versions"][document.version] += 1
    stats["nodes"] += sum(1 for _ in document.root.iter())
    stats["invalid_chars"] += invalid_characters(document.root)
    try:
        ET.fromstring(to_xml(document.root).encode("utf-8"))
    except (ET.ParseError, UnicodeEncodeError) as error:
        failures.append({"source": label, "error": f"output is not valid XML: {type(error).__name__}: {error}"})
        return
    stats["ok"] += 1


def cmd_verify(root, args):
    stats = {"ok": 0, "compressed": 0, "nodes": 0, "invalid_chars": 0, "versions": Counter(), "warnings": []}
    failures = []
    total = 0
    with ArchiveSet(root, everything=True) as archive_set:
        for archive in archive_set.archives:
            for entry in archive.entries:
                if is_xmb(entry.path) and fnmatch.fnmatchcase(entry.key, args.glob.lower()):
                    total += 1
                    check(entry.read(), f"{archive.label}:{entry.path}", stats, failures)
    loose = loose_files(root)
    for path in loose:
        total += 1
        check(path.read_bytes(), path.relative_to(root).as_posix(), stats, failures)
    print(f"{total} XMB files ({total - len(loose)} in archives, {len(loose)} loose on disk)")
    print(f"{stats['ok']} decoded and re-parsed as XML, {len(failures)} failed")
    print(f"versions: {dict(stats['versions'])}; l33t-compressed: {stats['compressed']}; nodes: {stats['nodes']}")
    print(f"characters not allowed in XML 1.0: {stats['invalid_chars']}")
    for warning in stats["warnings"][:20]:
        print(f"  warning {warning['source']}: {warning['warning']}")
    for failure in failures[:20]:
        print(f"  FAIL {failure['source']}: {failure['error']}")
    if len(failures) > 20:
        print(f"  ... {len(failures) - 20} more in importer/out/xmb_verify.json")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    report = {**stats, "versions": dict(stats["versions"]), "total": total, "failures": failures}
    (OUT_DIR / "xmb_verify.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    return 1 if failures else 0


def squeeze(text):
    return re.sub(r"\s+", "", text or "")


def compare_trees(source, decoded, path, differences, limit, whitespace):
    if len(differences) >= limit:
        return
    here = f"{path}/{source.tag}"
    if source.tag.lower() != decoded.tag.lower():
        differences.append(f"{here}: tag {source.tag!r} vs {decoded.tag!r}")
        return
    source_attrib = {key.lower(): value for key, value in source.attrib.items()}
    decoded_attrib = {key.lower(): value for key, value in decoded.attrib.items()}
    if source_attrib != decoded_attrib:
        keys = sorted(set(source_attrib) | set(decoded_attrib))
        changed = [k for k in keys if source_attrib.get(k) != decoded_attrib.get(k)]
        differences.append(f"{here}: attributes differ: " + ", ".join(
            f"{k}={source_attrib.get(k)!r}/{decoded_attrib.get(k)!r}" for k in changed[:3]))
    if (source.text or "").strip() != (decoded.text or "").strip():
        if squeeze(source.text) == squeeze(decoded.text):
            whitespace[0] += 1
        else:
            differences.append(f"{here}: text {(source.text or '').strip()!r} vs {(decoded.text or '').strip()!r}")
    source_children = list(source)
    decoded_children = list(decoded)
    if len(source_children) != len(decoded_children):
        differences.append(f"{here}: {len(source_children)} children vs {len(decoded_children)}")
    for index, (a, b) in enumerate(zip(source_children, decoded_children)):
        compare_trees(a, b, f"{here}[{index}]", differences, limit, whitespace)


def cmd_compare(root, args):
    pairs = []
    for path in loose_files(root):
        twin = path.with_name(path.name[:-4])
        if twin.is_file():
            pairs.append((twin, path))
    failed = 0
    for xml_file, xmb_file in pairs:
        label = xml_file.relative_to(root).as_posix()
        try:
            source = ET.parse(xml_file).getroot()
        except ET.ParseError as error:
            print(f"skip  {label}: the plain XML does not parse ({error})")
            continue
        decoded = decode(xmb_file.read_bytes()).root
        differences = []
        whitespace = [0]
        compare_trees(source, decoded, "", differences, args.limit, whitespace)
        nodes = sum(1 for _ in decoded.iter())
        note = f", {whitespace[0]} texts differ only in whitespace" if whitespace[0] else ""
        if differences:
            failed += 1
            print(f"DIFF  {label}: {nodes} nodes{note}, first differences:")
            for difference in differences:
                print(f"        {difference}")
        else:
            print(f"same  {label}: {nodes} nodes{note}")
    print(f"{len(pairs) - failed}/{len(pairs)} XML/XMB pairs match "
          "(tag and attribute names compared case-insensitively, whitespace-only text differences allowed)")
    return 1 if failed else 0


def build_parser():
    parser = argparse.ArgumentParser(prog="xmb.py")
    parser.add_argument("--install")
    sub = parser.add_subparsers(dest="command", required=True)

    show = sub.add_parser("show")
    show.add_argument("target")

    convert = sub.add_parser("convert")
    convert.add_argument("--glob", default="*")
    convert.add_argument("--out", default=str(DEFAULT_EXTRACT_DIR))
    convert.add_argument("--force", action="store_true")

    verify = sub.add_parser("verify")
    verify.add_argument("--glob", default="*")

    compare = sub.add_parser("compare")
    compare.add_argument("--limit", type=int, default=5)
    return parser


COMMANDS = {"show": cmd_show, "convert": cmd_convert, "verify": cmd_verify, "compare": cmd_compare}


def main(argv=None):
    args = build_parser().parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    root = find_install(args.install)
    if root is None:
        print("AoE3 install not found. Pass --install with the folder that contains age3.exe.", file=sys.stderr)
        return 1
    try:
        return COMMANDS[args.command](root, args)
    except (XmbError, BarError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
