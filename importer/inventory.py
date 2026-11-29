import argparse
import json
import re
import struct
import sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

from locate import FROZEN, HOME, WORK, detect_content, find_install, registry_info

REPO = HOME
OUT_DIR = WORK if FROZEN else REPO / "importer" / "out"
FORMATS_MD = REPO / "docs" / "formats.md"
INVENTORY_HEADING = "## 1. Install inventory"

PE_MACHINES = {0x14C: "x86 (32-bit)", 0x8664: "x64 (64-bit)", 0x1C0: "ARM", 0xAA64: "ARM64"}
PE_FILES = ["granny2.dll", "age3.exe", "age3x.exe", "age3y.exe", "deformerdll.dll", "binkw32.dll"]
GRANNY_KEY_EXPORTS = [
    "GrannyGetVersionString",
    "GrannyReadEntireFile",
    "GrannyReadEntireFileFromMemory",
    "GrannyGetFileInfo",
    "GrannyFreeFile",
    "GrannyConvertFileInfoToRaw",
    "GrannyDecompressData",
    "GrannyGetMeshVertexCount",
    "GrannyCopyMeshVertices",
    "GrannyGetMeshIndexCount",
    "GrannyCopyMeshIndices",
]

BAR_HEADER = struct.Struct("<4sII264sIIII")
BAR_MAGIC = b"ESPN"
BAR_MARKER = 0x44332211


def human(size):
    for unit in ("B", "KB", "MB", "GB"):
        if size < 1024 or unit == "GB":
            return f"{size:.0f} {unit}" if unit == "B" else f"{size:.1f} {unit}"
        size /= 1024


def scan_folder(path):
    files = [p for p in path.rglob("*") if p.is_file()]
    return len(files), sum(p.stat().st_size for p in files)


def top_level_folders(root):
    folders = []
    for entry in sorted(root.iterdir(), key=lambda p: p.name.lower()):
        if not entry.is_dir() or entry.resolve() == REPO:
            continue
        count, size = scan_folder(entry)
        folders.append({"name": entry.name, "files": count, "bytes": size})
    return folders


def read_bar_header(path):
    size = path.stat().st_size
    with path.open("rb") as handle:
        raw = handle.read(BAR_HEADER.size)
    result = {"path": path.as_posix(), "bytes": size, "valid": False}
    if len(raw) < BAR_HEADER.size:
        result["error"] = "shorter than header"
        return result
    magic, version, marker, padding, checksum, count, table_offset, unknown = BAR_HEADER.unpack(raw)
    result.update(
        magic=magic.decode("ascii", "replace"),
        version=version,
        marker=f"0x{marker:08X}",
        padding_zero=not any(padding),
        checksum=f"0x{checksum:08X}",
        entries=count,
        table_offset=table_offset,
        table_bytes=size - table_offset,
        field_0x120=unknown,
    )
    result["valid"] = (
        magic == BAR_MAGIC
        and marker == BAR_MARKER
        and not any(padding)
        and BAR_HEADER.size <= table_offset <= size
    )
    return result


def bar_files(root):
    bars = []
    for path in sorted(root.rglob("*"), key=lambda p: p.relative_to(root).as_posix().lower()):
        if path.is_file() and path.suffix.lower() == ".bar" and REPO not in path.resolve().parents:
            entry = read_bar_header(path)
            entry["path"] = path.relative_to(root).as_posix()
            bars.append(entry)
    return bars


def read_pe(path):
    data = path.read_bytes()
    if data[:2] != b"MZ":
        return {"error": "not a PE file"}
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe:pe + 4] != b"PE\0\0":
        return {"error": "missing PE signature"}
    machine, section_count, timestamp, _, _, optional_size, _ = struct.unpack_from("<HHIIIHH", data, pe + 4)
    optional = pe + 24
    optional_magic = struct.unpack_from("<H", data, optional)[0]
    data_dirs = optional + (96 if optional_magic == 0x10B else 112)
    export_rva = struct.unpack_from("<I", data, data_dirs)[0]
    sections = []
    for index in range(section_count):
        name, virtual_size, virtual_address, raw_size, raw_pointer = struct.unpack_from(
            "<8sIIII", data, optional + optional_size + index * 40
        )
        sections.append((name.rstrip(b"\0").decode("ascii", "replace"), virtual_address, max(virtual_size, raw_size), raw_pointer, raw_size))

    def file_offset(rva):
        for _, virtual_address, span, raw_pointer, _ in sections:
            if virtual_address <= rva < virtual_address + span:
                return rva - virtual_address + raw_pointer
        return None

    exports = []
    if export_rva and file_offset(export_rva) is not None:
        base = file_offset(export_rva)
        _, _, _, name_count, _, names_rva, _ = struct.unpack_from("<7I", data, base + 12)
        names = file_offset(names_rva)
        for index in range(name_count):
            start = file_offset(struct.unpack_from("<I", data, names + index * 4)[0])
            exports.append(data[start:data.index(b"\0", start)].decode("ascii", "replace"))

    file_version = None
    for name, _, _, raw_pointer, raw_size in sections:
        if name == ".rsrc":
            found = data.find(struct.pack("<I", 0xFEEF04BD), raw_pointer, raw_pointer + raw_size)
            if found >= 0:
                high, low = struct.unpack_from("<II", data, found + 8)
                file_version = f"{high >> 16}.{high & 0xFFFF}.{low >> 16}.{low & 0xFFFF}"

    return {
        "machine": PE_MACHINES.get(machine, f"0x{machine:04X}"),
        "machine_code": f"0x{machine:04X}",
        "pe_type": "PE32" if optional_magic == 0x10B else "PE32+",
        "link_time": datetime.fromtimestamp(timestamp, timezone.utc).strftime("%Y-%m-%d"),
        "file_version": file_version,
        "exports": exports,
        "data": data,
    }


def undecorate(name):
    match = re.fullmatch(r"_?([A-Za-z0-9_]+?)(@\d+)?", name)
    return match.group(1) if match else name


def pe_report(root):
    report = {}
    for filename in PE_FILES:
        path = root / filename
        if not path.is_file():
            report[filename] = {"present": False}
            continue
        info = read_pe(path)
        data = info.pop("data", b"")
        exports = info.pop("exports", [])
        entry = {"present": True, "bytes": path.stat().st_size, **info, "export_count": len(exports)}
        if filename == "granny2.dll":
            plain = {undecorate(name) for name in exports}
            entry["key_exports"] = {name: name in plain for name in GRANNY_KEY_EXPORTS}
            entry["version_strings"] = sorted(
                {m.group(1).decode() for m in re.finditer(rb"\0(\d+\.\d+\.\d+\.\d+)\0", data)}
            )
            entry["calling_convention"] = "stdcall (decorated _Name@N)" if any("@" in n for n in exports) else "undecorated"
        report[filename] = entry
    return report


def extension_counts(root):
    counts = Counter()
    for path in root.rglob("*"):
        if path.is_file() and REPO not in path.resolve().parents:
            suffix = "".join(path.suffixes[-2:]).lower() if path.name.lower().endswith(".xml.xmb") else path.suffix.lower()
            counts[suffix or "(none)"] += 1
    return dict(sorted(counts.items(), key=lambda item: (-item[1], item[0])))


def build_inventory(root):
    registry = registry_info()
    return {
        "generated": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "install_root": str(root),
        "registry": {product: {k: v for k, v in entry.items() if k != "setup_path"} for product, entry in registry.items()},
        "content": detect_content(root),
        "folders": top_level_folders(root),
        "bars": bar_files(root),
        "pe": pe_report(root),
        "loose_extensions": extension_counts(root),
    }


def to_markdown(inv):
    lines = [INVENTORY_HEADING, ""]
    lines.append("Generated by `python importer/inventory.py --docs`. Re-run it to refresh this section.")
    lines.append("")
    kind = "Steam install" if "steamapps" in inv["install_root"].lower() else "standalone install, not Steam"
    lines.append(f"- Install root: `{inv['install_root']}` ({kind})")
    for product, entry in inv["content"].items():
        reg = inv["registry"].get(product, {})
        markers = ", ".join(f"`{m}`" + ("" if ok else " (missing)") for m, ok in entry["markers"].items())
        version = f", registry version {reg['version']}" if reg.get("version") else ""
        lines.append(f"- {product}: {'installed' if entry['installed'] else 'not installed'}{version} — markers {markers}")
    lines.append("")

    lines.append("### 1.1 Executables and DLLs")
    lines.append("")
    lines.append("| File | Size | Machine | PE | Link date | File version | Exports |")
    lines.append("|---|---:|---|---|---|---|---:|")
    for name, entry in inv["pe"].items():
        if not entry.get("present"):
            lines.append(f"| `{name}` | — | missing | | | | |")
            continue
        lines.append(
            f"| `{name}` | {human(entry['bytes'])} | {entry['machine']} ({entry['machine_code']}) | {entry['pe_type']} "
            f"| {entry['link_time']} | {entry['file_version'] or '—'} | {entry['export_count']} |"
        )
    granny = inv["pe"].get("granny2.dll", {})
    if granny.get("present"):
        lines.append("")
        lines.append(f"`granny2.dll`: version strings found in the binary: {', '.join(granny['version_strings']) or 'none'}; "
                     f"exports are {granny['calling_convention']}.")
        lines.append("")
        lines.append("| Granny export | Present |")
        lines.append("|---|---|")
        for name, ok in granny["key_exports"].items():
            lines.append(f"| `{name}` | {'yes' if ok else 'no'} |")
    lines.append("")

    lines.append("### 1.2 BAR archives")
    lines.append("")
    lines.append("| Archive | Size | Magic | Version | Entries | Table offset | Table size | Header OK |")
    lines.append("|---|---:|---|---:|---:|---:|---:|---|")
    for bar in inv["bars"]:
        lines.append(
            f"| `{bar['path']}` | {human(bar['bytes'])} | {bar.get('magic', '?')} | {bar.get('version', '?')} "
            f"| {bar.get('entries', '?')} | {bar.get('table_offset', '?')} | {human(bar['table_bytes']) if 'table_bytes' in bar else '?'} "
            f"| {'yes' if bar['valid'] else 'NO'} |"
        )
    total = sum(bar["bytes"] for bar in inv["bars"])
    lines.append("")
    lines.append(f"{len(inv['bars'])} archives, {human(total)} total, {sum(bar.get('entries', 0) for bar in inv['bars'])} entries.")
    lines.append("")

    lines.append("### 1.3 Top-level folders")
    lines.append("")
    language = [f for f in inv["folders"] if f["name"].isdigit()]
    lines.append("| Folder | Files | Size |")
    lines.append("|---|---:|---:|")
    for folder in inv["folders"]:
        if not folder["name"].isdigit():
            lines.append(f"| `{folder['name']}/` | {folder['files']} | {human(folder['bytes'])} |")
    if language:
        names = ", ".join(f["name"] for f in language)
        lines.append(
            f"| {len(language)} language folders (LCIDs) | {sum(f['files'] for f in language)} "
            f"| {human(sum(f['bytes'] for f in language))} |"
        )
        lines.append("")
        lines.append(f"Language folders: {names}.")
    lines.append("")

    lines.append("### 1.4 Loose files by extension (outside BARs)")
    lines.append("")
    lines.append(", ".join(f"`{ext}` {count}" for ext, count in inv["loose_extensions"].items()))
    lines.append("")
    return "\n".join(lines)


def write_docs(markdown):
    text = FORMATS_MD.read_text(encoding="utf-8") if FORMATS_MD.is_file() else "# AoE3 file formats\n\n"
    start = text.find(INVENTORY_HEADING)
    if start < 0:
        text = text.rstrip("\n") + "\n\n" + markdown + "\n"
    else:
        following = text.find("\n## ", start + len(INVENTORY_HEADING))
        tail = text[following + 1:] if following >= 0 else ""
        text = text[:start] + markdown + ("\n" + tail if tail else "")
    FORMATS_MD.write_text(text, encoding="utf-8", newline="\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("install", nargs="?")
    parser.add_argument("--docs", action="store_true")
    args = parser.parse_args()

    root = find_install(args.install)
    if root is None:
        print("AoE3 install not found. Pass the folder that contains age3.exe.", file=sys.stderr)
        return 1

    inventory = build_inventory(root)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "inventory.json").write_text(json.dumps(inventory, indent=2), encoding="utf-8")
    markdown = to_markdown(inventory)
    (OUT_DIR / "inventory.md").write_text(markdown, encoding="utf-8")
    if args.docs:
        write_docs(markdown)
    sys.stdout.reconfigure(encoding="utf-8")
    print(markdown)
    bad = [bar["path"] for bar in inventory["bars"] if not bar["valid"]]
    if bad:
        print(f"Invalid BAR headers: {', '.join(bad)}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
