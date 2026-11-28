# 3rdAge World Generator

Turns two (or three) images into a map for 3rdAge:

- `layout.png`: every colour stands for a terrain texture, and some colours also place things
  (see `palette.json`).
- `heightmap.png`: black is low, white is high (8- or 16-bit grayscale).
- `objects.png` (optional): every colour stands for one Age of Empires III object (a tree, mine, bush,
  rock, plant, prop, animal, fish or treasure); black means nothing.

## Every texture and object of the game

Run `python world_generator.py --full-palette` once (or click **All textures and objects** in the window).
It reads your install and adds to `palette.json`:

- all 368 ground textures Age of Empires III's own editor offers (from `terraintypes.xml`, every region:
  New England, Carolina, Great Plains, Texas, Yukon, Andes, Amazon, Deccan, Japan and the rest), on top of
  the 13 colours below, which keep their codes;
- 353 objects for `objects.png`: 57 tree kinds, mines, berry bushes, underbrush, rocks, plants, props,
  44 animals and fish, and the treasures.

Each texture and object gets a **fixed RGB code** made from its name, so the code never changes, also
when the palette is rebuilt. The templates folder then holds `colors.png` (every texture with its colour, RGB and hex),
`colors_preview.png` (the same with a preview of each texture, made from your install and kept out of git), `object_colors.png` (every object with its colour and kind) and
`palette.csv` (all codes in one table, for scripts or your paint program).

On `objects.png` a single painted pixel places exactly one object; a painted area is filled at a density
for its kind (trees 65 %, small scenery 35 %, animals 15 % of the tiles); mines and treasures place one
per painted patch, at its centre. Object colours must be exact (within a few steps), so smoothed edges
never place stray objects. Objects only appear in the game if the importer converted them: run
`python importer/main.py` after building the full palette, and it converts every palette object too.

## Map size

48 to 320 tiles a side (`--tiles`), 1 tile = 1.7 m, so up to 544 x 544 m; the depth follows the image's
aspect ratio within the same limits. For comparison, the largest Age of Empires III maps 3rdAge loads
are 264 x 264 tiles (Honshu Regicide, 449 m).

Blank templates to paint on are in `templates/`: `layout.png` (200 x 200, all grass), `heightmap.png`
(200 x 200, flat dark grey so you can paint both valleys and hills) and `colors.png` (every palette
colour with its RGB and hex value, for your paint program's colour picker). Paint with a hard brush and
no anti-aliasing on the layout (stray in-between colours snap to the nearest palette colour anyway); use
soft brushes on the heightmap. Rebuild the templates with `--templates` (add `--tiles 300` for another
size).

Run `python world_generator.py` for a small window, or use the command line:

```
python world_generator.py --layout layout.png --heightmap heightmap.png --name "My Map"
python world_generator.py --example        (writes examples/ and builds "Example Valley")
python world_generator.py --legend         (prints the colour table)
python world_generator.py --templates      (blank templates/layout.png, heightmap.png, objects.png and the colour sheets)
python world_generator.py --full-palette   (every texture and object of your install, then the templates)
python world_generator.py --layout layout.png --heightmap heightmap.png --objects objects.png --name "My Map"
```

Options: `--tiles` (map width in tiles, 48-320, 1 tile = 1.7 m), `--max-height` (metres for white),
`--water-level` (metres above black; default: just above the water areas), `--water-depth`,
`--palette` (your own colour table), `--install` (your Age of Empires III folder, if it is not found).

The map is written to `%APPDATA%\Godot\app_userdata\3rdAge\custom_maps\<name>\` with the
terrain textures converted from your own install. Start 3rdAge, open Single Player and pick it under
Custom.

## Default colours

| Colour | RGB | Becomes |
| --- | --- | --- |
| Grass | 70, 130, 40 | New England grass |
| Meadow | 120, 170, 60 | lighter grass |
| Dirt | 140, 100, 60 | dirt |
| Forest | 20, 70, 25 | forest floor with New England trees |
| Sand | 220, 200, 140 | sand |
| Rock | 128, 128, 128 | rock |
| Snow | 245, 245, 250 | snow |
| Road | 90, 80, 70 | cobblestone |
| Plains | 190, 170, 90 | prairie |
| Water | 30, 80, 200 | water (the ground is carved below the water level) |
| Gold mine | 255, 210, 0 | a gold mine per patch |
| Berry bushes | 220, 30, 60 | five bushes per patch |
| Player start | 255, 0, 255 | a player start per patch |

Other colours snap to the nearest entry. Land next to water gets the shoreline texture.
Tree and object names are AoE3 proto names; they appear only if the importer converted them
(all trees, mines and bushes used by the campaign maps are converted by default).
