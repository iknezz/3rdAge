# 3rdAge

A free, non-commercial game built in Godot. You play as the hero of a colony and can switch at any moment between first person, third person and a classic top-down RTS view of the same live match.

3rdAge ships **no game assets**. It reads the models, textures, animations and sounds from **your own installed copy of Age of Empires III: Complete Collection (2007 / legacy)** and converts them into a local cache on your PC. Without that installation, 3rdAge does not run.

See [3rdAge.md](3rdAge.md) for the full project brief and milestone status.

## Requirements

- Age of Empires III: Complete Collection (legacy), installed
- Python 3.10+ (64-bit) for the importer
- Godot 4.x for the game

## Playing (M6: walkabout, RTS view, combat, squad orders, economy, enemy AI)

1. Build the asset cache once with `python importer/main.py` (see below).
2. Install Godot 4.7, then let it index the project once and run it:

```
godot --headless --path game --import
godot --path game
```

(Or open `game/project.godot` in the Godot editor and press Play.)

Controls in 1st/3rd person: **WASD** move, **Shift** run, **mouse** look, **left-click** attack, **right-click** (hold) aim, **1** musket, **2** sword, **V** 1st/3rd person, **C** swap shoulder, **mouse wheel** camera distance, **[ ]** first-person FOV, **Esc** free the mouse.

Squad orders in 1st/3rd person: hold **Q** for the order wheel (move the mouse to pick, release Q), or **F1** follow me, **F2** hold here, **F3** attack my target (the enemy under the crosshair), **F4** charge, **F5** return to work. They go to the units you selected in RTS view; with nothing selected, to your units within 30 m, who then stay your squad until you send them back with F5.

**Tab** switches to the RTS view and back. In RTS view: drag or click to select (**Shift** adds), **right-click** to move (on an enemy: attack; on one of your units: follow), **WASD** or screen edges to pan, **Q/E** or middle-drag to rotate, **wheel** to zoom, **Space** to jump to the hero.

The red Musketeers 18 m ahead are training dummies that never fight back and respawn. The three red Musketeers further away attack anything that comes close. If the Explorer drops to 0 HP he is knocked out: the game switches to the RTS view, and a friendly unit next to him revives him (or he gets up after 30 s).

Economy: your town (Town Center, a Manor, five Settlers) is to the left behind you, with berry bushes, a gold mine and a forest. In RTS view select Settlers and right-click a tree, bush or mine to gather (food, wood and coin show at the top), or use the build buttons under the selection to place a Manor (135 wood, +10 population) or a Town Center; right-click an unfinished building to help build it. Click the Town Center to train Settlers (100 food). In 1st/3rd person press **B** to put a building ghost at your crosshair (B again for the next one), left-click to place it: nearby Settlers come to build it.

Enemy: a red AI town lies across the field ahead of you. It gathers, builds, trains Musketeers and attacks your buildings after about four minutes. Build a Barracks (200 wood) to train your own Musketeers (75 food, 25 coin), defend, and right-click its buildings to burn them down. You win when it has no buildings and no Settlers left, and lose the same way.

Music: **M** on/off, **N** next track.

Sound: AoE3's own gunshots, sword swings, hits, grunts, death cries and footsteps, timed by the animations, and the units' voice lines when you select them or give orders (also squad orders). The Explorer calls out when he is knocked out and when he gets back up. Re-run the importer once after updating so the sounds are in your cache.

## Importer

To build the asset cache the game loads (the Explorer, the Musketeer and some terrain textures for now):

```
pip install pillow numpy
python importer/main.py
```

It writes to Godot's user folder for 3rdAge (`%APPDATA%\Godot\app_userdata\3rdAge\aoe3_cache` on Windows) and logs to `importer/out/import.log`. Re-running skips everything that hasn't changed. `--units` picks units by their AoE3 name, `--no-music` / `--no-sounds` leave out the soundtrack or the sound effects and voices, `--clean` starts over, and `-v` shows every step. The cache layout is described in [docs/cache.md](docs/cache.md).

The individual tools:

```
python importer/locate.py
python importer/inventory.py
python importer/units.py Explorer Musketeer
```

`locate.py` prints the install folder it found (registry, Steam libraries, or a parent folder of this repo). Pass a path to either script to choose the folder yourself.

`inventory.py` lists the install's folders, `.bar` archives and executables. `--docs` also writes the result into [docs/formats.md](docs/formats.md).

`bar.py` reads the game's `.bar` archives:

```
python importer/bar.py verify
python importer/bar.py list --glob "art/units/explorers/*" --history
python importer/bar.py extract --glob "art/units/explorers/*"
```

`xmb.py` decodes AoE3's binary XML (`.xmb`):

```
python importer/xmb.py verify
python importer/xmb.py show art/units/explorers/explorer.xml.xmb
python importer/xmb.py convert --glob "art/units/explorers/*"
```

`ddt.py` decodes AoE3 textures (`.ddt`) to PNG. It needs Pillow and numpy (`pip install pillow numpy`):

```
python importer/ddt.py verify
python importer/ddt.py convert --glob "art/units/explorers/*"
python importer/ddt.py sample --count 10
```

`gr2.py` converts Granny models and animations (`.gr2`) to glTF. Granny files can only be read by the game's own `granny2.dll`, which is 32-bit. So a small 32-bit helper (`importer/granny/grn_helper.c`) is built automatically the first time; that needs the free **Build Tools for Visual Studio** with the C++ workload.

```
python importer/gr2.py info units/explorers/b_explorer
python importer/gr2.py gltf --model units/explorers/b_explorer --name explorer_british --anim "Walk=animation_library/shared/walk_generic_lower,animation_library/explorer/walk_explorer_upper" --anim "HandAttack=animation_library/explorer/melee_attack"
```

Extracted and converted files go to `extracted/`, which git ignores. Never commit them.

## Legal

The full notice is in [legaldisclaimer.txt](legaldisclaimer.txt).

3rdAge was created under Microsoft's "Game Content Usage Rules" using assets from Age of Empires III, and it is not endorsed by or affiliated with Microsoft.

Rules: https://www.xbox.com/en-US/developers/rules

3rdAge is free. It is not sold, has no ads, and accepts no donations.
