# 3rdAge World Generator

Turns two images into a map for 3rdAge:

- `layout.png`: every colour stands for a terrain texture, and some colours also place things
  (see `palette.json`).
- `heightmap.png`: black is low, white is high (8- or 16-bit grayscale).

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
python world_generator.py --templates      (blank templates/layout.png, heightmap.png, colors.png)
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
