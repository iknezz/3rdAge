import argparse
import json
import math
import os
import random
import re
import struct
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "importer"))

FORMAT = 1
UNIT_SCALE = 0.85
TILE_SIZE = 2.0
MIN_TILES = 48
MAX_TILES = 320
NO_WATER = 0xFF
NO_TEXTURE = 0xFFFF
DEFAULT_MAX_HEIGHT = 12.0
DEFAULT_WATER_DEPTH = 2.5
SHORE_DEPTH = 0.4
BASE_HEIGHT = 4.0
WATER_COLOR = (25, 60, 70, 210)
TEMPLATE_SIZE = 200
TEMPLATE_GROUND = 64


def game_folder():
    if os.environ.get("THIRDAGE_USERDATA"):
        return Path(os.environ["THIRDAGE_USERDATA"])
    base = Path(os.environ.get("APPDATA") or Path.home() / "AppData" / "Roaming") if sys.platform == "win32" else Path.home() / ".local" / "share"
    return base / "Godot" / "app_userdata" / "3rdAge"


def slug(text):
    value = re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")
    return value or "custom_map"


def load_palette(path):
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    entries = data["entries"]
    for entry in entries:
        entry["color"] = tuple(entry["color"][:3])
    return entries, data.get("shore_texture")


def nearest(color, entries):
    best = None
    best_distance = None
    for index, entry in enumerate(entries):
        distance = sum((a - b) ** 2 for a, b in zip(color, entry["color"]))
        if best_distance is None or distance < best_distance:
            best, best_distance = index, distance
    return best


def read_heights(path, width, depth, max_height):
    image = Image.open(path)
    if image.mode in ("I;16", "I;16B", "I"):
        image = image.convert("I")
        scale = 65535.0
    else:
        image = image.convert("L")
        scale = 255.0
    image = image.resize((width + 1, depth + 1), Image.BILINEAR)
    pixels = image.load()
    heights = [[0.0] * (depth + 1) for _ in range(width + 1)]
    for i in range(width + 1):
        for j in range(depth + 1):
            value = pixels[i, depth - j] / scale
            heights[i][j] = BASE_HEIGHT + value * max_height / UNIT_SCALE
    return heights


def read_layout(path, width, depth, entries):
    image = Image.open(path).convert("RGB").resize((width, depth), Image.NEAREST)
    pixels = image.load()
    cache = {}
    tiles = [[0] * depth for _ in range(width)]
    for i in range(width):
        for j in range(depth):
            color = pixels[i, depth - 1 - j]
            if color not in cache:
                cache[color] = nearest(color, entries)
            tiles[i][j] = cache[color]
    return tiles


def blobs(tiles, wanted):
    width, depth = len(tiles), len(tiles[0])
    seen = set()
    found = []
    for i in range(width):
        for j in range(depth):
            if (i, j) in seen or tiles[i][j] not in wanted:
                continue
            stack = [(i, j)]
            seen.add((i, j))
            cells = []
            while stack:
                x, z = stack.pop()
                cells.append((x, z))
                for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, nz = x + dx, z + dz
                    if 0 <= nx < width and 0 <= nz < depth and (nx, nz) not in seen and tiles[nx][nz] == tiles[i][j]:
                        seen.add((nx, nz))
                        stack.append((nx, nz))
            found.append((tiles[i][j], cells))
    return found


def height_at(heights, x, z):
    fx, fz = x / TILE_SIZE, z / TILE_SIZE
    i = max(0, min(len(heights) - 2, int(fx)))
    j = max(0, min(len(heights[0]) - 2, int(fz)))
    tx, tz = fx - i, fz - j
    a = heights[i][j] * (1 - tx) + heights[i + 1][j] * tx
    b = heights[i][j + 1] * (1 - tx) + heights[i + 1][j + 1] * tx
    return a * (1 - tz) + b * tz


def generate(layout_path, heightmap_path, title, tiles_wide=None, max_height=DEFAULT_MAX_HEIGHT, water_level=None,
             water_depth=DEFAULT_WATER_DEPTH, palette_path=None, install=None, out_root=None, seed=1, log=print):
    entries, shore_texture = load_palette(palette_path or HERE / "palette.json")
    layout_image = Image.open(layout_path)
    aspect = layout_image.height / layout_image.width
    width = int(tiles_wide or max(MIN_TILES, min(MAX_TILES, layout_image.width)))
    width = max(MIN_TILES, min(MAX_TILES, width))
    depth = max(MIN_TILES, min(MAX_TILES, int(round(width * aspect))))
    log(f"map {title}: {width} x {depth} tiles ({width * TILE_SIZE * UNIT_SCALE:.0f} x {depth * TILE_SIZE * UNIT_SCALE:.0f} m)")
    tiles = read_layout(layout_path, width, depth, entries)
    heights = read_heights(heightmap_path, width, depth, max_height)
    wet = [[bool(entries[tiles[i][j]].get("water")) for j in range(depth)] for i in range(width)]
    water_vertices = [heights[i][j] for i in range(width + 1) for j in range(depth + 1)
                      if any(0 <= i - a < width and 0 <= j - b < depth and wet[i - a][j - b] for a in (0, 1) for b in (0, 1))]
    if water_level is None:
        level = (sorted(water_vertices)[len(water_vertices) // 2] if water_vertices else BASE_HEIGHT) + 0.3 / UNIT_SCALE
    else:
        level = BASE_HEIGHT + water_level / UNIT_SCALE
    water_heights = [[level] * (depth + 1) for _ in range(width + 1)]
    for i in range(width + 1):
        for j in range(depth + 1):
            around = [wet[i - a][j - b] for a in (0, 1) for b in (0, 1) if 0 <= i - a < width and 0 <= j - b < depth]
            if around and all(around):
                heights[i][j] = min(heights[i][j], level - water_depth / UNIT_SCALE)
            elif any(around):
                heights[i][j] = min(heights[i][j], level - SHORE_DEPTH / UNIT_SCALE)
    textures = []
    texture_index = {}
    tile_texture = [[NO_TEXTURE] * depth for _ in range(width)]
    shore_tiles = 0
    for i in range(width):
        for j in range(depth):
            name = entries[tiles[i][j]]["texture"]
            if shore_texture and not wet[i][j] and any(0 <= i + a < width and 0 <= j + b < depth and wet[i + a][j + b]
                                                         for a in (-1, 0, 1) for b in (-1, 0, 1)):
                name = shore_texture
                shore_tiles += 1
            if name not in texture_index:
                texture_index[name] = len(textures)
                textures.append(name)
            tile_texture[i][j] = texture_index[name]
    random.seed(seed)
    objects = []
    starts = []
    for i in range(width):
        for j in range(depth):
            entry = entries[tiles[i][j]]
            if entry.get("trees") and random.random() < float(entry.get("density", 0.5)):
                x = (i + random.uniform(0.15, 0.85)) * TILE_SIZE
                z = (j + random.uniform(0.15, 0.85)) * TILE_SIZE
                angle = random.uniform(0, math.tau)
                objects.append({"proto": entry["trees"], "player": 0, "at": [round(x, 3), round(height_at(heights, x, z), 3), round(z, 3)],
                                "facing": [round(math.sin(angle), 4), round(math.cos(angle), 4)]})
    special = {index for index, entry in enumerate(entries) if entry.get("object") or entry.get("start")}
    for index, cells in blobs(tiles, special):
        entry = entries[index]
        cx = (sum(c[0] for c in cells) / len(cells) + 0.5) * TILE_SIZE
        cz = (sum(c[1] for c in cells) / len(cells) + 0.5) * TILE_SIZE
        if entry.get("start"):
            starts.append([round(cx, 3), round(height_at(heights, cx, cz), 3), round(cz, 3)])
            continue
        count = int(entry.get("cluster", 1))
        for k in range(count):
            angle = math.tau * k / count
            radius = 0.0 if count == 1 else 2.2
            x, z = cx + math.cos(angle) * radius, cz + math.sin(angle) * radius
            objects.append({"proto": entry["object"], "player": 0, "at": [round(x, 3), round(height_at(heights, x, z), 3), round(z, 3)],
                            "facing": [0.0, 1.0]})
    key = slug(title)
    out_root = Path(out_root) if out_root else game_folder() / "custom_maps"
    folder = out_root / key
    (folder / "textures").mkdir(parents=True, exist_ok=True)
    paths = convert_textures(textures, folder, install, log)
    vertices = (width + 1) * (depth + 1)
    payload = bytearray()
    payload += struct.pack(f"<{vertices}f", *[heights[i][j] for i in range(width + 1) for j in range(depth + 1)])
    payload += struct.pack(f"<{vertices}f", *[water_heights[i][j] for i in range(width + 1) for j in range(depth + 1)])
    payload += bytes(WATER_COLOR) * vertices
    payload += struct.pack(f"<{width * depth}H", *[tile_texture[i][j] for i in range(width) for j in range(depth)])
    payload += bytes(0 if wet[i][j] else NO_WATER for i in range(width) for j in range(depth))
    (folder / "map.bin").write_bytes(bytes(payload))
    document = {
        "format": FORMAT, "id": key, "title": title, "group": "Custom", "source": "World Generator",
        "width": width, "depth": depth, "tile_size": TILE_SIZE, "base_height": BASE_HEIGHT,
        "textures": paths, "water_types": ["Custom water"], "data": "map.bin",
        "players": list(range(1, len(starts) + 1)), "starts": starts, "objects": objects,
    }
    (folder / "map.json").write_text(json.dumps(document, separators=(",", ":")), encoding="utf-8")
    log(f"{len(textures)} textures, {shore_tiles} shore tiles, {sum(map(sum, wet))} water tiles, {len(objects)} objects, {len(starts)} player starts")
    log(f"written to {folder}")
    return folder


def convert_textures(names, folder, install, log):
    try:
        import ddt
        from bar import ArchiveSet
        from locate import find_install
    except ImportError as error:
        log(f"importer modules not found ({error}); textures will fall back to the game's cache")
        return [f"textures/{name.lower()}.png" for name in names]
    root = find_install(install)
    if root is None:
        log("AoE3 install not found; pass --install. Textures will fall back to the game's cache")
        return [f"textures/{name.lower()}.png" for name in names]
    paths = []
    with ArchiveSet(root) as archives:
        for name in names:
            entry = archives.get("art/" + name.lower() + ".ddt")
            relative = "textures/" + name.lower().replace("/", "_") + ".png"
            if entry is None:
                log(f"texture not in the install: {name}")
                paths.append(None)
                continue
            target = folder / relative
            if not target.is_file():
                _, image = ddt.decode(entry.read())
                image.save(target, "PNG")
            paths.append(relative)
    return paths


def make_example(folder):
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    size = 160
    random.seed(4)
    height = Image.new("L", (size, size), 70)
    draw = ImageDraw.Draw(height)
    for _ in range(14):
        x, y, r = random.randint(0, size), random.randint(0, size), random.randint(12, 40)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=random.randint(90, 200))
    draw.line([(0, 70), (40, 80), (80, 72), (120, 90), (160, 84)], fill=10, width=14)
    height = height.filter(ImageFilter.GaussianBlur(7))
    height.save(folder / "heightmap.png")
    layout = Image.new("RGB", (size, size), (70, 130, 40))
    draw = ImageDraw.Draw(layout)
    for _ in range(9):
        x, y, r = random.randint(0, size), random.randint(0, size), random.randint(8, 18)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=(20, 70, 25))
    for _ in range(6):
        x, y, r = random.randint(0, size), random.randint(0, size), random.randint(10, 22)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=(120, 170, 60))
    draw.line([(0, 70), (40, 80), (80, 72), (120, 90), (160, 84)], fill=(30, 80, 200), width=10)
    for cx, cy in ((40, 30), (120, 130)):
        draw.ellipse((cx - 9, cy - 9, cx + 9, cy + 9), fill=(140, 100, 60))
        draw.rectangle((cx - 1, cy - 1, cx + 1, cy + 1), fill=(255, 0, 255))
        draw.rectangle((cx + 14, cy - 2, cx + 16, cy), fill=(255, 210, 0))
        draw.rectangle((cx - 16, cy + 6, cx - 14, cy + 8), fill=(220, 30, 60))
    layout.save(folder / "layout.png")
    return folder


def make_templates(folder, size=TEMPLATE_SIZE, palette_path=None):
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    entries, _ = load_palette(palette_path or HERE / "palette.json")
    Image.new("RGB", (size, size), entries[0]["color"]).save(folder / "layout.png")
    Image.new("L", (size, size), TEMPLATE_GROUND).save(folder / "heightmap.png")
    row = 34
    sheet = Image.new("RGB", (420, row * len(entries) + 16), (32, 28, 24))
    draw = ImageDraw.Draw(sheet)
    for index, entry in enumerate(entries):
        top = 8 + index * row
        draw.rectangle((10, top, 70, top + row - 8), fill=entry["color"], outline=(0, 0, 0))
        r, g, b = entry["color"]
        draw.text((82, top + 2), entry["name"], fill=(240, 228, 200))
        draw.text((82, top + 14), f"RGB {r}, {g}, {b}   #{r:02X}{g:02X}{b:02X}", fill=(200, 190, 160))
    sheet.save(folder / "colors.png")
    return folder


def legend(palette_path=None):
    entries, shore = load_palette(palette_path or HERE / "palette.json")
    lines = []
    for entry in entries:
        extra = []
        if entry.get("water"):
            extra.append("water")
        if entry.get("trees"):
            extra.append(f"trees {entry['trees']}")
        if entry.get("object"):
            extra.append(f"object {entry['object']}")
        if entry.get("start"):
            extra.append("player start")
        lines.append(f"{entry['name']:<14} RGB {entry['color']}  {entry['texture']}" + (f"  ({', '.join(extra)})" if extra else ""))
    if shore:
        lines.append(f"land next to water uses {shore}")
    return "\n".join(lines)


def run_gui():
    import tkinter as tk
    from tkinter import filedialog, messagebox, scrolledtext

    window = tk.Tk()
    window.title("3rdAge World Generator")
    fields = {}

    def row(label, key, default, browse=False):
        frame = tk.Frame(window)
        frame.pack(fill="x", padx=10, pady=3)
        tk.Label(frame, text=label, width=18, anchor="w").pack(side="left")
        var = tk.StringVar(value=default)
        tk.Entry(frame, textvariable=var, width=56).pack(side="left", fill="x", expand=True)
        if browse:
            tk.Button(frame, text="...", command=lambda: var.set(filedialog.askopenfilename(filetypes=[("PNG", "*.png"), ("All", "*.*")]) or var.get())).pack(side="left")
        fields[key] = var

    row("layout.png", "layout", "", True)
    row("heightmap.png", "heightmap", "", True)
    row("Map name", "title", "My Map")
    row("Width in tiles", "tiles", "")
    row("Highest hill (m)", "height", str(DEFAULT_MAX_HEIGHT))
    row("Water level (m)", "water", "")
    row("AoE3 install", "install", "")
    output = scrolledtext.ScrolledText(window, height=14, width=90)
    output.pack(fill="both", expand=True, padx=10, pady=6)
    output.insert("end", "Colours in layout.png:\n" + legend() + "\n\n")

    def log(text):
        output.insert("end", text + "\n")
        output.see("end")
        window.update()

    def go():
        try:
            generate(fields["layout"].get(), fields["heightmap"].get(), fields["title"].get() or "My Map",
                     int(fields["tiles"].get()) if fields["tiles"].get().strip() else None, float(fields["height"].get() or DEFAULT_MAX_HEIGHT),
                     float(fields["water"].get()) if fields["water"].get().strip() else None, install=fields["install"].get() or None, log=log)
            messagebox.showinfo("World Generator", "Map written. Start 3rdAge and pick it under Custom in the Single Player lobby.")
        except Exception as error:
            log(f"error: {error}")
            messagebox.showerror("World Generator", str(error))

    def example():
        folder = make_example(HERE / "examples")
        fields["layout"].set(str(folder / "layout.png"))
        fields["heightmap"].set(str(folder / "heightmap.png"))
        fields["title"].set("Example Valley")
        log(f"example images written to {folder}")

    buttons = tk.Frame(window)
    buttons.pack(pady=6)
    def templates():
        folder = make_templates(HERE / "templates")
        fields["layout"].set(str(folder / "layout.png"))
        fields["heightmap"].set(str(folder / "heightmap.png"))
        log(f"blank templates written to {folder} (colors.png shows the palette)")
        if sys.platform == "win32":
            os.startfile(str(folder))

    tk.Button(buttons, text="Blank templates", command=templates).pack(side="left", padx=6)
    tk.Button(buttons, text="Make example images", command=example).pack(side="left", padx=6)
    tk.Button(buttons, text="Generate map", command=go).pack(side="left", padx=6)
    tk.Button(buttons, text="Open maps folder", command=lambda: os.startfile(str(game_folder() / "custom_maps")) if sys.platform == "win32" else None).pack(side="left", padx=6)
    window.mainloop()


def main(argv=None):
    parser = argparse.ArgumentParser(description="Turn layout.png + heightmap.png into a 3rdAge map.")
    parser.add_argument("--layout")
    parser.add_argument("--heightmap")
    parser.add_argument("--name", default="My Map")
    parser.add_argument("--tiles", type=int)
    parser.add_argument("--max-height", type=float, default=DEFAULT_MAX_HEIGHT)
    parser.add_argument("--water-level", type=float)
    parser.add_argument("--water-depth", type=float, default=DEFAULT_WATER_DEPTH)
    parser.add_argument("--palette")
    parser.add_argument("--install")
    parser.add_argument("--out")
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--example", action="store_true")
    parser.add_argument("--legend", action="store_true")
    parser.add_argument("--templates", action="store_true")
    args = parser.parse_args(argv)
    if args.legend:
        print(legend(args.palette))
        return 0
    if args.templates:
        folder = make_templates(HERE / "templates", args.tiles or TEMPLATE_SIZE, args.palette)
        print(f"blank layout.png, heightmap.png and colors.png written to {folder}")
        return 0
    if args.example:
        folder = make_example(HERE / "examples")
        print(f"example images written to {folder}")
        if not args.layout:
            args.layout, args.heightmap, args.name = str(folder / "layout.png"), str(folder / "heightmap.png"), "Example Valley"
    if not args.layout or not args.heightmap:
        run_gui()
        return 0
    generate(args.layout, args.heightmap, args.name, args.tiles, args.max_height, args.water_level, args.water_depth,
             args.palette, args.install, args.out, args.seed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
