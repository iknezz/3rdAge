# 3rdAge — Project Brief

> Read this whole file before doing anything in this repo. It is the source of truth for what we're building and how.

## 1. What we're building

**3rdAge** is a standalone game, built from scratch in Godot, that uses the **3D models, textures, animations and sounds of Age of Empires III: Complete Collection (2007 / legacy)**, loaded from the **player's own installed copy**. Without AoE3 installed, 3rdAge does not run.

The player is a **hero (the AoE3 Explorer)** who leads a colony. At any moment the player can switch between three views of the same live match:

| Mode | What you do |
|---|---|
| **1st person** | You *are* the hero: aim, shoot, fight, give orders to nearby troops |
| **3rd person** | Same as 1st, camera over the shoulder |
| **RTS** | Classic top-down AoE: select units, build, manage the economy |

Reference: **Overreign** (first-person AoE2 fan game, https://www.moddb.com/mods/overreign). We want the same idea, done better:
- AoE3 has real 3D models with skeletons and animations (AoE2 is 2D sprites).
- Overreign was very RAM-heavy and froze late-game with many units → performance is a design goal from day one.
- Overreign stalled and was abandoned → build in small playable milestones.

---

## 2. Hard rules (never break these)

1. **Never commit, upload or ship any AoE3 file** — not raw, not converted. No `.bar`, `.gr2`, `.ddt`, `.xmb`, `.wav` from the game, and no PNG/glTF/XML made from them.
2. The **importer runs on the player's PC** and writes converted files to a local cache (`user://aoe3_cache/`). That cache is gitignored.
3. Free and **non-commercial**: no sales, no donations tied to the game, no ads.
4. The name must **not contain "Age of Empires"**. "3rdAge" is fine.
5. README and in-game credits must include this notice and a link to https://www.xbox.com/en-US/developers/rules:
   > 3rdAge was created under Microsoft's "Game Content Usage Rules" using assets from Age of Empires III, and it is not endorsed by or affiliated with Microsoft.
6. Legal note: extracting files from the game is a grey area under those rules. Keep the project low-key and strictly non-commercial.

---

## 3. Tech stack

- **Game:** Godot 4.x (latest stable), GDScript. glTF is loaded **at runtime** with `GLTFDocument` + `GLTFState` → `generate_scene()` (assets are never imported in the editor, since the repo has none).
- **Importer:** Python 3 (64-bit) CLI, plus a possible **32-bit helper** for Granny decoding (see 4.5).
- **Version control:** git. The `.gitignore` must include:
  ```
  # Never commit game files or anything converted from them
  *.bar
  *.gr2
  *.grn
  *.ddt
  *.xmb
  aoe3_cache/
  extracted/
  importer/out/
  ```

### Repo layout
```
3rdAge/
├── 3rdAge.md          # this file
├── README.md          # includes the Microsoft notice
├── importer/          # Python: finds the AoE3 install and converts assets into the cache
│   ├── locate.py      # find the install folder
│   ├── bar.py         # .bar archive reader
│   ├── xmb.py         # .xmb (binary XML) → XML
│   ├── ddt.py         # .ddt texture → PNG
│   ├── granny/        # .gr2 → glTF (mesh, skeleton, skin, animations)
│   ├── units.py       # builds unit manifests from the anim XML files
│   └── main.py        # runs the full import, writes manifest.json
├── game/              # Godot project
└── docs/
    └── formats.md     # everything we learn about the file formats
```

---

## 4. Importer (Milestone 0 — do this first)

### 4.1 Find the install
- A Steam install of the legacy game is usually somewhere like `C:\Program Files (x86)\Steam\steamapps\common\Age Of Empires 3\bin\` — **verify on the actual PC** instead of assuming.
- Also let the user pick the folder manually (the first-launch screen in the game does the same).
- Detect TAD/WarChiefs content by which `.bar` files and exes exist.

### 4.2 Inventory (first task)
Write `importer/inventory.py` and run it. It should list:
- every top-level folder,
- every `.bar` file with its size,
- whether `granny2.dll` exists and whether it is 32- or 64-bit (read the PE header),
- the game exe architecture.

Save the results to `docs/formats.md`. **Do not guess the folder layout. Look first.**

### 4.3 BAR archives, XMB and DDT
- BAR → files, XMB → XML, DDT → PNG are already solved by the open-source **Resource Manager** (GitHub: `AOE3-Modding-Council/Resource-Manager`, C#, supports AoE3 2007). Use it as the **format reference**. Check its license before copying any code; prefer writing our own Python readers and documenting the formats in `docs/formats.md`.
- Test by converting the whole install: 0 crashes, and spot-check 10 random PNGs by eye.

### 4.4 Unit manifests
AoE3 builds units from pieces: an anim XML says which model, which attachments (weapon, hat, head…) and which animations make up a unit. `units.py` turns that into one JSON file per unit, for example:
```json
{
  "unit": "Explorer",
  "base_model": "models/explorer_body.gltf",
  "attachments": [{"model": "models/sword.gltf", "bone": "hand_r"}],
  "animations": {"idle": "...", "walk": "...", "run": "...", "attack": "...", "death": "..."}
}
```
(The field names are a sketch. The real structure comes from what the XML actually contains.)

### 4.5 Granny models (.gr2) — the risky part
Granny is RAD Game Tools' proprietary format, often compressed. Plan:
- **A (preferred):** use the game's own `granny2.dll` from the player's install to decode files. If the DLL is 32-bit (likely, since the game is from 2005), call it from a small 32-bit helper (32-bit Python or a tiny C program) that dumps mesh, skeleton, skin weights and animation curves to an intermediate JSON or binary file. The 64-bit importer then writes glTF from that.
- **B (cross-check):** community tools — Granny Viewer, grnreader98, Noesis with a gr2 script — to compare results by hand.
- **Watch out for:** axis/rotation differences (Granny vs glTF Y-up), bind pose vs rest pose, and the 32-bones-per-mesh-chunk limit.

**M0 is done when:** the Explorer and the Musketeer open in Blender as glTF with the correct skeleton, textures, and a working walk + attack animation.

### 4.6 Cache output
```
user://aoe3_cache/
├── manifest.json      # importer version, AoE3 version detected, file hashes
├── textures/  models/  anims/  units/  sounds/
```
Re-running the importer skips files that haven't changed (compare hashes).

---

## 5. Game design

### 5.1 Core principle: one simulation, three views
The world simulation knows nothing about cameras. Every unit (including the hero) is driven by a **controller**:
- `AIController` — follows queued commands (move, attack, gather, build, follow, hold).
- `DirectController` — reads the player's WASD/mouse input. Only the unit the player is "in" has this.

**Commands are data** (`MoveTo`, `Attack`, `Gather`, `Build`, `Follow`, `Hold`, `Charge`). RTS clicks and 1st/3rd-person squad orders create the *same* command objects. This also makes multiplayer possible later.

### 5.2 Perspectives and switching

| | 1st person | 3rd person | RTS |
|---|---|---|---|
| **Camera** | At the hero's head bone + 0.1 m forward, FOV 80° (adjustable 70–100°), near plane 0.05 m | SpringArm 3.5 m behind (scroll 2–6 m), 1.7 m up, 0.5 m shoulder offset (key swaps shoulder), FOV 70°, collides with terrain and buildings | Pitch 50°, height 40 m (zoom 20–80 m), rotatable, edge-pan + WASD pan |
| **Hero** | `DirectController` | `DirectController` | `AIController`, selectable like any unit (gold ring) |
| **Movement** | WASD + mouse look, Shift = run | WASD + mouse look, Shift = run | Right-click orders |
| **Model** | Hide head and hat meshes with a render layer; body stays visible ("full-body awareness") | Full model | Full model |
| **HUD** | Crosshair, HP, ammo/reload, squad status, minimap | Same as 1st | Classic RTS: resources, selection panel, build menu, minimap |

**Controls:**
- `V` switches between 1st and 3rd person.
- `Tab` switches between RTS and the last direct mode (1st or 3rd).
- Transitions are a 0.35 s camera blend. Going RTS → direct flies the camera down to the hero; direct → RTS pulls up from the hero's position.
- Switching never pauses the simulation (so it works in multiplayer).
- Fog of war is the same in every mode.

**Stretch — possession:** in RTS, select any one of your own units and press `F` to take direct control of it. The hero then goes back to AI.

### 5.3 Hero rules
- When the Explorer runs out of HP he is **knocked out**, not killed, like in AoE3. A friendly unit can revive him, or he gets back up by himself after 30 s at the Town Center.
- While knocked out, the player is forced into RTS view.

### 5.4 Combat (first pass)
- **Musket:** aim with the mouse in 1st/3rd; hitscan with some spread; long reload (tune it, start around 3 s); damage falls off with distance.
- **Melee:** left-click attack using AoE3's attack animations; simple hit detection with a capsule on the weapon swing.
- AI units use the same damage numbers, so the hero isn't overpowered by default.

### 5.5 Squad orders in 1st/3rd person
Hotkeys or a radial menu (hold `Q`): **Follow me**, **Hold here**, **Attack my target** (whatever the crosshair is on), **Charge**, **Return to work**. They apply to units in a 30 m radius or to the current squad.

### 5.6 Performance targets
- **300 units on screen at 60 fps, 1080p**, on a mid-range PC.
- Animation LOD: full skeleton updates within 40 m; lower update rate from 40–150 m; beyond 150 m use cheap impostors or MultiMesh.
- AI decisions run at 5 Hz, staggered across units. Movement and physics run at 60 Hz.
- Navigation: Godot NavigationServer first; flow fields for big groups later.
- Profile at the end of every milestone and keep a short log in `docs/perf.md`.

---

## 6. Milestones (each one must be playable)

| # | Milestone | Done when |
|---|---|---|
| **M0** | Importer proof | Inventory written; whole install converts (BAR/XMB/DDT); Explorer + Musketeer as glTF with skeleton and animations in Blender |
| **M1** | Walkabout | Godot loads the cache at runtime; Explorer on a flat 256 × 256 m field with AoE3 grass; 3rd person WASD + mouse; idle/walk/run blending; `V` switches to 1st person |
| **M2** | RTS view + switching | `Tab` to RTS; box-select the hero + 10 Musketeers; right-click move; switch back to 3rd person at any time without glitches |
| **M3** | Combat | Musket + melee against dummy targets; HP, hit reactions, death animations; knockout/revive for the hero |
| **M4** | Squad orders | Follow / Hold / Attack target / Charge from 1st/3rd person |
| **M5** | Economy | Villagers gather food/wood/coin; Town Center + Houses; build placement in RTS, and from 3rd person with a ghost preview at the crosshair |
| **M6** | Enemy AI | One AI opponent that gathers, builds, trains and attacks |
| **M7** | Terrain & map | Heightmap terrain with AoE3 terrain textures, trees, cliffs, water; one handmade map |
| **M8** | Multiplayer | 2 players over LAN/internet, host-authoritative, built on the command system |
| **Stretch** | — | Possession (`F`), horse riding (AoE3 cavalry), more civs, sound pass with AoE3 sounds |

---

## 7. How to work in this repo (instructions for Claude Code)

- **Look before you guess.** For file formats, write small probe scripts, dump bytes and headers, and record what you find in `docs/formats.md`.
- Work in **small steps**. Run and test after each one. At the end of a session, update the milestone status in this file (section 8).
- Converted assets live **only** in the local cache. Before every commit, check that `git status` shows no game files or anything converted from them.
- Keep the importer **deterministic and re-runnable**, with clear logs (`importer/out/import.log`).
- When something is uncertain (format details, which unit XML field means what), say so and test it on the real files instead of inventing an answer.
- Ask before big architecture changes to sections 5.1–5.2.

---

## 8. Status

- [x] M0 Importer proof — done 2026-11-27 (all three "done when" items met; see below)
  - [x] Repo skeleton, `.gitignore`, README with the Microsoft notice
  - [x] `importer/locate.py` (registry → Steam → parent folders; manual path argument)
  - [x] `importer/inventory.py` run; results in `docs/formats.md` §1
  - [x] BAR v2 header verified on all 23 archives; file table layout observed in one
  - [x] `importer/bar.py`: verify / stats / list / extract / diff; merged view in load order (46,197 files). All 23 archives verify cleanly, nothing is compressed, and a full extraction ran with 0 errors (300 random files matched byte for byte)
  - [x] `importer/xmb.py`: all 8,950 XMB files decode to valid XML (0 failures); all 10 loose XML/XMB twins match; l33t wrapper handled
  - [x] `importer/ddt.py`: all 16,609 real textures decode (0 failures; 6 formats incl. DXT1/3/5, BGRA, 8-bit palette, grey, cube maps); 10 random PNGs + rare formats checked by eye
  - [x] Whole install converts: BAR ✓, XMB ✓, DDT ✓ (0 crashes)
  - [x] 32-bit Granny helper (`importer/granny/grn_helper.c`, built with MSVC) using the game's `granny2.dll`; `importer/gr2.py` writes glTF
  - [x] Explorer (British) and Musketeer as glTF: correct skeleton, texture, walk + attack (plus idle, run, reload, death). Imported and rendered in Blender 5.3 (headless); `.blend` files saved next to the glTFs in `extracted/gltf/`
  - [x] `importer/units.py`: unit name → proto → anim XML → manifest (model variants by Civ/Tech/LowPoly, attachments with from/to bones, anim variants with weights, layers and timed tags, plus the proto entry and tactics). See `docs/cache.md`.
  - [x] `importer/main.py`: writes `user://aoe3_cache/` (`%APPDATA%\Godot\app_userdata\3rdAge\aoe3_cache`) with `manifest.json` (importer version, AoE3 and Granny versions, SHA-1 and fingerprint per file) and `importer/out/import.log`. Explorer + Musketeer + grass textures: 39 models, 108 shared clips, 34 textures, 330 files, about 19 MB, 8.6 s. A re-run skips everything (0.9 s), two clean runs are byte-identical, and a damaged file gets rebuilt.
- [x] M1 Walkabout — done 2026-11-27 (Godot 4.7.2; scripted self-test with screenshots, then played by hand: "feels good")
  - [x] Godot loads the cache at runtime (`AssetCache`: glTF via `GLTFDocument`, shared templates and clips); shows the importer command if the cache is missing
  - [x] Explorer (British, with hat and musket attached by bone) on a flat 256 × 256 m field with AoE3 grass (`carolinas/grass1`), sun and shadows; 10 Musketeers holding position as scenery for M2
  - [x] 3rd person: WASD + mouse, Shift run, 3.5 m camera (wheel 2–6 m), 1.7 m up, 0.5 m shoulder offset (C swaps it), FOV 70, collides with the world
  - [x] Idle/walk/run blending by speed (BlendSpace1D), speeds from proto (walk 3.8 m/s, run 5.5 m/s)
  - [x] V switches to 1st person and back with a 0.35 s camera blend: camera at the head bone + 0.1 m, FOV 80 (70–100 with [ ]), near 0.05 m, head collapsed and hat hidden so the body stays visible
  - [x] Architecture per §5.1: `Unit` + `DirectController` / `AIController`, `Command` data objects; the camera rig is view-only
  - Decided: **game scale 0.85** (1 AoE3 unit = 0.85 m; the Explorer is about 1.8 m). One constant in `GameConfig`.
  - Perf baseline in `docs/perf.md` (2,340 fps with 11 units on an RTX 4070 Ti; not yet meaningful for the 300-unit target)
- [x] M2 RTS view + switching — done 2026-11-27 (scripted self-test with screenshots, then played by hand with the music: "feels good")
  - [x] Tab to RTS and back: pitch 50°, height 40 m (wheel 20–80 m), rotatable (Q/E, middle-drag), edge-pan + WASD pan, Space jumps to the hero; 0.35 s blends that pull up from the hero and fly back down to the last direct mode (1st or 3rd)
  - [x] The hero becomes AI-driven and selectable in RTS, with AoE3's own gold star-shaped hero circle; Musketeers get blue AoE3 selection circles
  - [x] Box-select and click-select (Shift adds), selection panel with AoE3 portraits ("Explorer", "Musketeer ×10")
  - [x] Right-click move in formation (farthest unit picks the nearest slot first), right-click on your own unit to follow, Shift queues; green order marker
  - [x] Units steer with Godot's NavigationServer (navmesh over the field, RVO avoidance); idle units make way gently; units count as arrived if blocked near their slot
  - [x] Switching back while units are walking: the hero stops under the player's control and the others keep walking (the simulation never pauses)
  - [x] Extra: the AoE3 soundtrack (26 tracks: gameplay shuffled in game, plus battle and interface sets in the cache); M mutes, N skips, the track name shows briefly
  - Not done: minimap, resources panel and build menu (brief §5.2 RTS HUD) — they belong with M5 (economy) and M7 (map); fog of war (no enemies yet)
- [x] M3 Combat — done 2026-11-27 (scripted self-test with screenshots; not yet played by hand)
  - [x] Weapons read from the game data (proto ProtoAction + tactics + anim "Attack" tags), not hard-coded: Explorer musket 12 dmg, 13.6 m, 3 s; sword 6 dmg; Musketeer musket 23 dmg, 10.2 m, 3 s; bayonet 13
  - [x] Musket: aim with the crosshair in 1st/3rd person, hitscan from the eye with spread (more when moving, less when aiming with right-click), ~3 s reload with AoE3's reload animation (upper body while walking), damage falls off past the weapon's range; muzzle flash, smoke, impact puffs
  - [x] Melee: key 2 / left-click, AoE3's HandAttack animation with the sword attachment appearing for the swing, capsule hit test along the swing at the anim's attack moment
  - [x] HP and armor from proto (AoE3 formula damage × (1 − armor)); hit reactions (Recoil variants); death animations by damage type (Death_by_range / Death_by_melee, random variant); corpses removed after 8 s
  - [x] Hero knockout/revive: knocked out at 0 HP (Knockout → KnockoutIdle), forced RTS view, revived by a friendly unit within 2.5 m or after 30 s (Recover animation, 50 % HP). "At the Town Center" from §5.3 waits for M5 (no Town Center yet); he gets up where he fell.
  - [x] AI uses the same combat code and numbers: auto-attack enemies in line of sight (5 Hz staggered thinking), Hold shoots without chasing, RTS right-click on an enemy = attack order
  - [x] Team colors (AoE3 player-color mask in texture alpha → shader): you blue, enemies red
  - [x] Practice range: 5 red dummies that never fight back and respawn; 3 aggressive red Musketeers further off
  - HUD: hero HP bar, weapon/reload state and bar, red hit marker, floating health bars, knockout notice and countdown
  - Not done: damage bonuses vs unit types (proto damagebonus), shader warm-up for the first-use hitch
  - [x] Sounds (added 2026-11-27, after M4): AoE3's soundsets imported per unit; gunshots, sword swings and body falls from the anim tags, bullet and melee hits from the impact effects, grunts and death cries, footsteps, a zing for bullets passing close to you, and civ voice lines on selection, orders and squad orders, plus the Explorer's knockout and revive lines
  - Fixed after the first hand play: no animations at all (the tree's life state was never set), two muskets at once (attachment holders visible by default), no first-person arms. First person and right-click aiming now hold the weapon ready (the musket raised at its firing frame; the sword in CombatIdle), the chest follows the camera's pitch and yaw, and the camera sits at eye height so it no longer clips into the collar and arm. The musket was lying on its side (its grip bone is its root bone, not `Bip01_AttachRt`), and it now sits in the shoulder while raised. Shots from the raised pose fire at once.
  - The sword swing no longer clips in first person: during whole-body moves the camera follows only 30 % of the head's dip, and the slash stays in view.
- [x] M4 Squad orders — done 2026-11-27 (scripted self-test with screenshots; not yet played by hand)
  - [x] Follow me (rows behind the hero; followers near their place shoot enemies in range), Hold here (a line on the hero, facing where you look), Attack my target (the enemy under the crosshair, or the nearest within 4° of it), Charge (run in and fight with bayonet/sword only, then the next enemy in sight), Return to work (back to where they stood and to their earlier orders; gathering comes with M5)
  - [x] Hold Q for an order wheel, or F1–F5; the squad is your RTS selection, else whoever you ordered last, else your units within 30 m
  - [x] The orders build the same Command objects as RTS clicks (formation slots shared with RTS moves)
  - [x] HUD: squad line (how many, and what they are doing), order notices, markers on the hold point or target
  - [x] Squad portraits with health bars under the hero card; charging units use their Charge_idle/walk/run clips — done 2026-11-28
- [x] M5 Economy — done 2026-11-27 (scripted self-test with screenshots; not yet played by hand)
  - [x] Importer: AoE3 submodels (villager bodies per culture, building construction stages and styles), Culture/Variation/BuildingCompletion/Destruction selectors, civ → culture table; Settler, Town Center, Manor, New England trees, berry bushes, gold mine converted
  - [x] Settlers gather food (berries), wood (trees) and coin (gold mine) at the proto's rates with AoE3's gather anims and tools; no drop-off, as in AoE3; empty resources disappear and gatherers move to the next one nearby
  - [x] Town Center and Manors: placement with a green/red ghost in RTS view, and from 1st/3rd person at the crosshair (B); construction stages swap as settlers build; population cap from finished buildings
  - [x] Town Center trains Settlers (cost, train time, population check, queue of 5, cancel with refund)
  - [x] Baked navmesh: units walk around buildings, trees and the mine; rebaked when buildings appear or resources run out
  - [x] HUD: resource bar, build buttons, building panel with progress and queue
  - Not done: farms, hunting, markets and other buildings; gather point for trained units; buildings can't be attacked or destroyed yet; only British (Western Europe, first age) assets are imported
- [x] M6 Enemy AI — done 2026-11-27 (scripted self-test at 8x speed with screenshots; not yet played by hand)
  - [x] An enemy town (red) that gathers by need, builds Manors and Barracks where they fit, trains Settlers and Musketeers, defends its town, and sends attack waves (first after 4 minutes) at your nearest building, building after building
  - [x] Buildings can be attacked and destroyed (AoE3's torch attack with each unit's Raze anim and Siege damage); destroyed buildings collapse and free the path; Town Centers shoot back (9 damage, x2 against villagers)
  - [x] Barracks (200 wood) for you and the AI; trains Musketeers (75 food, 25 coin)
  - [x] Victory and defeat (no buildings and no Settlers left); notices for incoming waves and buildings under attack
  - [x] Difficulty levels (Easy, Moderate, Hard, Expert) per bot in the lobby; the AI scouts with its fastest soldier, only attacks what it has seen and retreats beaten waves — done 2026-11-28
- [x] M7 Terrain & map — done 2026-11-27 (self-tests with screenshots on the handmade map, three campaign maps and a generated map; not yet played by hand)
  - [x] Twin Fords, our handmade map: hills, a cliff plateau with a ramp, a river with two fords, AoE3 New England textures blended by a splat shader, animated AoE3 water normals, HeightMapShape3D collision, a navmesh that keeps AI units to the fords
  - [x] All 145 campaign scenarios of the install (vanilla, The WarChiefs, The Asian Dynasties) converted: per-tile AoE3 terrain textures, heights, water with its colour, and the Mother Nature objects (trees, mines, berry bushes, underbrush, rocks, plants, ruins: 88 protos, 388 models)
  - [x] Skirmish on any of them: towns are placed on open ground near the scenario's player areas, with berries, a gold mine and a forest added only where the map has none
  - [x] Everything uses the ground height (spawns, buildings, formation slots, markers, the build ghost, placement); the hero can't walk into deep water
  - [x] Random maps — 2026-11-27: the importer runs the install's random-map scripts (`RM3/*.xs`) with its own XS interpreter (`importer/xs.py`) and a reimplementation of the `rm*` map calls (`importer/randommap.py`: areas, constraints, terrain mixes, water and rivers, cliffs, forests, mines, berry bushes, herds, player placement). All 46 RM3 maps with a map description generate (2 players, seed 1 by default; `--random-players 2-8`, `--random-seed`) and are listed in the lobby under Random Maps with one start per player; self-tested on New England, Great Plains, Texas, Carolina, Bayou, Deccan and Honshu
  - [x] Cliffs as meshes — done 2026-11-28: AoE3's three cliff pieces (straight, outer and inner corner) placed tile by tile along every cliff edge, stretched from the ground to the cliff top, in the map's cliff rock texture; random-map cliffs are one-tile steps like AoE3's; Twin Fords' plateau has a rock wall
  - [x] The scenarios' own units, triggers and objectives — done 2026-11-28 (see Campaign scenarios below)
- [x] Main menu, lobby and in-game UI — done 2026-11-27
  - [x] Main menu on the original art (loading-screen painting, pregame frame and red buttons, our title instead of the AoE3 logo): Single Player, LAN Game, Options, Help, Credits, Exit Game
  - [x] Skirmish lobby: 8 slots (you, bots, open, closed), nation, colour and team per slot, map list (Twin Fords, campaign maps by campaign, custom maps), LAN box
  - [x] LAN lobby: host, discovery over LAN and VPNs (Radmin VPN, Hamachi), join by IP, synced slots, chat; starting with remote players waits for M8
  - [x] Options: volumes (master, music, effects, voices), fullscreen, vsync, anti-aliasing, mouse sensitivity, player name, FPS display (saved in `user://settings.cfg`)
  - [x] In-game: the original bottom console in RTS view (minimap, population, idle settlers, clock, 6x3 command grid with unit icons, resources, selection panel), a resource bar with the original icons in the hero views, game menu on F10 (pauses)
  - [x] Teams and up to 8 players in the simulation (one AI per bot)
- [x] World Generator — done 2026-11-27: `World Generator/world_generator.py` turns `layout.png` (colour = texture, forest, water, mine, berries, player start) and `heightmap.png` into a map in `custom_maps/` that the lobby lists
- [x] Ages, build menu, nations' buildings — done 2026-11-27
  - [x] Five ages; advancing at the Town Center costs and takes what the install's politician techs say; buildings and units unlock by their AllowedAge (Barracks and Musketeers need the Colonial Age)
  - [x] B opens the build menu in every view: the player's nation's buildings from the data (houses per nation, Market, Mill, Outpost, Barracks, Church, Saloon, Stable, Arsenal, Artillery Foundry, Plantation, Capitol), locked ones show the age they need
  - [x] Mills and Plantations are endless food and coin fields; the AI builds a Mill, saves up and advances before it arms
  - [x] First person keeps the musket at rest until the right mouse button is held
  - [x] HUD text in the game's own framed panels, hero card, no controls text on screen; Options > Controls rebinds every key
  - Not done: most new buildings are placeable and constructible but have no function yet (Market techs, Church techs, Stable/Artillery units, Capitol); walls, docks and trading posts
- [x] M8 Multiplayer — done 2026-11-27 (self-test with two game instances on one PC; not yet played across two PCs)
  - [x] LAN lobby (also Radmin VPN / Hamachi), host-authoritative match: the host simulates, clients show puppets from 20 Hz snapshots plus events, client heroes and orders go to the host
  - [x] Everything the UI does works for clients: hero movement, aiming and fire, RTS and squad orders, building placement, training, age-up; notices per player
  - [x] Internet hosting through the router (UPnP opens the port and the lobby shows the address), rejoining a running match with the same name after losing the connection, client-side prediction for the hero — done 2026-11-28
  - [x] Relay and host takeover — done 2026-11-29: a relay (the game headless with --relay) with room codes for players behind routers; if the host drops, the player with the lowest id takes over the match and the others reconnect
  - Not done: NAT punch-through; takeover state the clients never saw (unit orders and paths, bot plans) starts fresh
- [x] M9 Every nation — done 2026-11-28 (self-tests for every piece; not yet played by hand) (the user's goal: all units, buildings and logic of every nation, data-driven from the install)
  - [x] Every European nation's buildings and units listed from its Age0<Civ> tech; buildings train the nation's units; real AoE3 damage, damage bonuses against unit types and armor; the AI builds Stables and Artillery Foundries and trains mixed armies
  - [x] Converted so far: Musketeer, Pikeman, Halberdier, Grenadier, Rodelero, Dopplesoldner, Janissary, Cuirassier, Uhlan, War Dog, Falconet, Horse Artillery, Organ Gun, Settler Wagon, Imam
  - [x] Every unit of the eight nations converts, including the 21 in Ensemble's packed vertex format (Hussar, Dragoon, Longbowman, Crossbowman, Skirmisher, Coureur, Priest, Culverin, Mortar, Lancer, Ruyter, Cossack, Strelet, Cavalry Archer, Spahi, Oprichnik, Abus Gun, War Wagon, Missionary, Envoy, Cacadore); the Skirmisher and the Cacadore came last (an empty hat/pack file in the install no longer fails the unit)
  - [x] Artillery — done 2026-11-27: the five guns fire shells with area damage and building damage, unlimber before firing and limber before moving, with their own clips
  - [x] AoE3 effects — done 2026-11-27: 137 particle emitters, 88 sets and 8 impact effects converted; cannon and musket impacts by surface, muzzle flashes from animation tags, ship and building death smoke; Mill sails turn, ship sails billow under way
  - [x] Building damage and collapse — done 2026-11-27: damaged models below 99% health, AoE3 fires and smoke at the impact bones under 75%, and the collapse clip on each building's debris model; ships break apart on their wreck model
  - [x] Tech tree — done 2026-11-28: `importer/techs.py` exports the 477 techs the eight nations can reach (cost, research time, prerequisites, effects, names, descriptions, icons) and civs.xml's age techs and batch rules into `techs.json`; the `Techs` autoload applies them per player like AoE3 (Age0 and age techs, TechStatus chains, BasePercent/Percent/Absolute/Assign on hit points, damage, damage bonuses, ranges, speed, LOS, gather rates, train/build time, costs, population, build limits, allowed age, enables and actions). Every building researches its own techs from a shared queue (Market, Mill, Plantation, Barracks/Blockhouse, Stable, Artillery Foundry, Dock, Church/Mosque, Arsenal, Capitol, Outpost); upgrades refresh existing units and swap in their Veteran/Guard models; renamed units (Veteran Musketeer, Mosque)
  - [x] Nations' own logic from the data — done 2026-11-28: British Manor spawns a Settler when built; Ottoman Town Center produces free Settlers (limit 25, no manual training); Dutch Settlers cost coin, Banks give 2.75 coin/s, Settler limit 50; Russian batch training (Settlers x3, Strelets x10, Halberdiers x4, Musketeers x5); build limits (one Town Center, two more from Fortress age, one Church/Capitol, 20 houses); the AI builds a Market and the Russian Blockhouse and researches economy techs and upgrades for its army; LAN clients can build every building of their nation (before, only Manor, Barracks and Town Center)
  - [x] Home City — done 2026-11-28: XP from kills, buildings, the XP trickle, techs and treasures; shipments from each nation's deck at rising XP costs (40 s to arrive at the Town Center); wagons from cards build for free; the console's flag plate with the original XP bar; the shipment menu (H); Edit Empire in the main menu (nation, colour, explorer and city name, Home City level from homecitylevels.xml, decks of the level's size, cards locked by level); match XP added to the career
  - [x] Treasures, trade routes, natives — done 2026-11-28: treasures from nuggets.xml by map type and distance with their guardians and AoE3's reward types; random-map trade routes drawn with the original road blocks along a smoothed path, the AoE3 rail model swept along train routes, Travois -> Stagecoach -> train travelling them (cars spaced as in traderoutes.xml, engine leading, following the curves on the rails), Trading Posts on sockets earning XP or coin and upgrading the route; native villages placed from the groupings, Trading Posts on native sockets unlocking the tribe's warriors and techs; bots build Trading Posts and send shipments; Saloon outlaws and map mercenaries; every resource object on the maps converted and harvestable (animals hunted and butchered, crates, whales, campaign mines)
  - [x] Buildings per nation and age — done 2026-11-28: every building shows its owner's culture (West European, East European, Mediterranean; churches per nation) and changes model when the player reaches the Colonial and Industrial Ages (Outposts and Blockhouses with their upgrades), as AoE3's art files define
  - [x] Unit mechanics — done 2026-11-28: healing (units with AoE3's Heal action tend wounded units nearby; units regenerate where the nation's rules say so), herding livestock and fattening it at a livestock pen, Market buying and selling with AoE3's price steps, choosing what a Factory produces, nations' starting units and crates from civs.xml, walls drawn post by post
  - [x] The WarChiefs and The Asian Dynasties nations — done 2026-11-28: Iroquois, Sioux, Aztecs, Japanese, Chinese and Indians are playable with their own villagers and heroes and their TechStatus chains; the Asian nations advance by building a Wonder
  - [x] Credits screen with the legal notice (main menu and in-game menu), trade-route end pieces (road ends and the rail buffer stop) — done 2026-11-28
  - [x] Campaign trade routes and native villages — done 2026-11-28: the importer reads the routes from the scenarios' own route chunks (38 scenarios), so campaign maps get their roads, travellers and route sockets; every Mother Nature object on the maps is converted, so native villages have their palisades, campfires, lean-tos and tanning racks and the Asian Dynasties settlements their sockets and temples
  - [x] Natives as their own civs — done 2026-11-28: each tribe is the civ civs.xml defines for it, with its alliance tech, name and culture; Trading Posts grant the right alliance for all 26 tribes (Caribs, Aztecs, Incas, Seminoles and the six Asian settlements were broken before), and campaign players who own a tribe's village play as that tribe
  - [x] Building modes from the tactics files — done 2026-11-28: the Fire Pit with all 18 dances (villagers dance on the pit's dancer spots; training speed, XP, gathering, population, healing, building and unit strength, warriors, travois and heroes spawned, each with AoE3's formula over the number of dancers and each nation's own dances), the Shrine (food, wood or coin, more with animals nearby, set on every Shrine at once), the Rice Paddy (food or coin), the Dojo, Summer Palace and Confucian Academy spawning units and armies, the Golden Pavilion, Karni Mata, Teepee and Torii Gates boosts, and the Factory with its cannon mode; mode buttons use the install's icons and tooltips
  - [x] Banner armies — done 2026-11-28: armies from civs.xml (Chinese War Academy and Summer Palace armies, Dojo armies, Consulate armies) arrive as their units, from training, shipments and spawns
  - [x] Asian Wonder powers — done 2026-11-28: a finished Wonder grants its own tech (shipment, resources, bonuses such as the White Pagoda's monk bonus or the Shogunate's cheaper soldiers); Informers, Cease Fire, Inspiration and Transcendence are cast from the Wonder with their durations and recharge times from powers.xml and abilities.xml
  - [x] Found on the way: units now keep every culture's model (native, East European, Mediterranean and Asian villagers wore the West European one), villagers no longer roll a variation of another culture, and buildings show their attachments (the Fire Pit's fire and poles, campfires)
  - [x] Hero and monk powers — done 2026-11-28: every hero power abilities.xml lists whose action the data defines (Explorer: Sharpshooter Attack on guardians, Eye of the Assassin, Spyglass, Swashbuckler, Hot Air Balloon; War Chiefs: Eagle Eye and others once their techs enable them; monks' stuns), on keys 3-8 in the hero views and as buttons in RTS view, with the data's damage, range, duration and recharge
  - [x] Bots build their Fire Pit, keep a fifth of their villagers dancing, pick dances by situation and cast Wonder powers — done 2026-11-28
  - [x] Gather points: right-click with a building selected sets where its trained units go (villagers start gathering a clicked resource) — done 2026-11-28
  - [x] Fixed: the Aztec War Chief (and 52 other materials) lost body parts to a wrong cut-out rule; the War Chiefs' aura star draws as a glow and no longer under your own hero in first and third person — done 2026-11-28
  - [x] Home City cards as in the original — done 2026-11-28: Edit Empire is the original deck builder with its own art (Available Decks, Current Deck rows I-IV, View Card Inventory By Building / By Age, building tabs in each culture's art); every nation's five card buildings with their card trees at the data's places, tiers by level 0/10/25/40 and the green lines between cards; each Home City starts with its starting cards and gets one new card per level, added through the parchment dialog; card frames for infinite, twice and TEAM cards; decks only take owned cards up to the level's deck size. Fixed: a card's tree link was treated as an in-game rule (3 Settlers could not be sent in Age I)
  - [x] Export and the Consulate — done 2026-11-29: Export from gathering villagers (100 to start), the Consulate's allies, tax modes, armies, improvements and sequester
  - [x] Remaining hero powers — done 2026-11-29: unit auras (Daimyo, Shogun, Mansabdars, War Chiefs, monks), Critical Strike and disciples, Divine Strike, Stomp, Dodge, Sabotage on buildings, Smoke Screen, Roundhouse area; the hero card names the real weapon (Shinran Shonin: Bow / Sword)
  - [x] 3D Home City — done 2026-11-29: each nation's city with its buildings, lightsets and cameras, clickable buildings opening the deck builder, customizations by level, the cut explorer upgrades from sst269.xml; cards no tree placed are placed
  - Not done: dance spawn rates and the Shrine's animal bonus use our reading of the data; Home City walkers (performers and citizens) and water shader; the Dodge chance (engine value) is our choice
  - [x] Naval — done 2026-11-27: Docks on the shore train ships onto the water; ships sail on a water grid (water bodies labelled, so boats only go where they can), turn at their proto rate, keep their hulls apart, plan around other ships and make way for friendly ones; side guns fire only abeam (broadside rule), long-range and mortar attacks in any direction, R broadside x3 with a 30 s wait; fishing boats fish; the Explorer boards with G, sails with W/S/A/D, fires the side he looks at, goes ashore with G. Bots build a Dock on the nearest good water, fish with boats, train warships by age, defend their water, hunt enemy ships and shell the coast during attacks (done 2026-11-27)
- [x] Sky, weather, fog of war, chat and cheats — done 2026-11-27: day and night with sun, moon and stars, clouds, rain, snow and fog; fog of war in every view (lobby option); Enter chat with the AoE3 cheat codes; torches on T; settler voices per order

- [x] Campaign scenarios — done 2026-11-28 (self-tests on Breakout, the first WarChiefs and the first Asian Dynasties scenario; not yet played through)
  - [x] The importer reads each scenario's triggers (11 172 in 145 files), objectives, player names and teams; texts come from the string table; the campaign units (Morgan Black, fort walls, tents and more) are converted
  - [x] Campaign maps start from the scenario: every player's units and buildings as placed, the scenario's teams and names, player 1's hero under your control
  - [x] Triggers run like AoE3's: timers, deaths, areas, distances, armies, quest variables; effects create and move units and armies, give orders, convert, damage, grant resources, set ages, discover and complete objectives and end the scenario in victory or defeat; dialogue shows as subtitles and the objectives in a framed panel
  - [x] Campaign menu — done 2026-11-28: Single Player > Campaign lists the install's campaigns (campaign files), their acts, story nodes with their text and painting, and plays the scenarios in order, unlocking the next on victory
  - [x] More triggers — done 2026-11-28: tech status (by the scenario's own tech table), protounit hit points/speed/sight, unit enables, revealers, map reveal and blackmap, facing, animations, flashing units, minimap flares, fades, sound and music, Home City access, trade-route levels and AI defend plans; new conditions (object worked, building, percent complete, pop cap, shipments, XP, treasures collected)
  - [x] Campaign polish — done 2026-11-29: camera tracks (604 in 137 scenarios), Camera Cut, Cinematic Mode letterbox, User Controls lock, camera shake; opponents' AI scripts (max age, rush or boom, attacks held until goAheadAndAttack, handicap); fixed variations by scenario id; every Modify Protounit field the scenarios use; 183 dropped custom-proto objects and the player names of 134 scenarios recovered
  - Not done: scenario opponents without a Town Center still have no AI of their own beyond defend plans; the XS AI scripts themselves are not run

- [x] World and models polish — done 2026-11-28
  - [x] Ground grass from the install's grass models on every grassland texture (instanced, drawn near the camera), mountains and ocean beyond the edge of every map, wall posts the hero can stand on to shoot down from, and watchtowers you man yourself (third-person tower view, its guns fire where you aim)
  - [x] Model fixes: bone shear kept (125 skewed models), every model and clip converted to one unit (giant inch-scale Arquebusiers and Sohei, Musketeers stretched while firing volleys), corrupt collapse-clip samples held, campaign flagpoles at their short variant
  - [x] World Generator paints with all 381 ground textures and 353 objects of the install, each with a fixed RGB code, on layout.png and the new objects.png
  - [x] Frame rate: map titles cached (the console rebuilt the map list every frame), console and fog of war updates lighter, idle props no longer processed, draw distances for scenery, resources and units; Great Plains RTS view 47 -> 123 fps, hero view 94 -> 132 fps
  - [x] Our own natural cliffs and hills — done 2026-11-29: cliff tiles become seamless rocky walls (8 x 8 meshes shaped steeper, with noise bulges and ledges) instead of AoE3's cliff pieces; steep hills show rock
  - [x] Shader warm-up at match start; big battles 2.7x faster in RTS view; the WarChiefs revolution; AI for scenario opponents without a Town Center; Home City citizens and water; host takeover keeps orders and bot waves; leaves at their real size — done 2026-11-29
  - [x] Feet on the ground for units with borrowed clips; War Chief emblem on the ground, RTS view only; corner label shows the view and FPS; Home City people animate; Walk button to roam the Home City with the explorer — done 2026-11-29
  - [x] The hero builds unfinished buildings; Asian and native villager voices; native villages off the trade routes and route sockets beside them; treasure walls, messages and loot that fades after 15 s; routes, treasures and caravans under the fog of war; shipment panel with AoE3's ready and arrival sounds — done 2026-11-29
  - [x] Smooth natural cliffs without zigzag; Home City citizens on each city's walkable area; Unlock All; skirmish starts without a squad; objects moved off trails, water and cliffs; bots path around cliffs; lobby map preview, player filter, flags and nation leaders; squad fights back with the new Q wheel; inspecting resources, explorer ransom, Delete key; tidy Edit Empire — done 2026-11-29
  - Not done: NAT punch-through (Godot's ENet cannot open a second connection from the relay socket; untestable without real routers); XS AI scripts are not run; AoE3's engine-only values (Dodge chance, dance spawn rates, Shrine animal bonus, its own variation choice) remain our choice
  - [x] Collapse clips: debris bones whose sampled motion runs away are hidden from that frame (they fly out of sight in the original too); the Aztec and every other Fire Pit fire burns orange — done 2026-11-29

**Learned after M9:**
- Scenario files keep their camera tracks in a CT chunk after the world (J1) and each player's AI loader in its BP record; Modify Protounit's field numbers exist only in the exe's code (decoded from age3y.exe).
- AoE3 cut an explorer-upgrade feature: 22 Hero techs bought with skill points survive in data/sst269.xml with icons but no strings; the Tower of London kept its "Explorer upgrades" rollover.
- A card's prereqtech in the homecity files is its place in the Home City tree (3 Settlers, an Age I card, hangs under 4 Settlers, an Age II card), not a shipping rule. The buildings' activetechs are the cards a new Home City starts with, and the y rows 1-7 of the trees are the level tiers 0, 0, 10, 10, 25, 25, 40.
- 300 units: standing armies cost almost nothing once idle units skip move_and_slide, the AI scans a grid instead of every unit, and far units animate at a lower rate (300 standing Musketeers 6 -> 60 fps on an RTX 4070 Ti). Fighting armies are still heavy (11 fps in RTS view, 18 in third person with 300 fighting): moving 300 bodies through physics and avoidance every step, and a slow frame triggers extra physics steps. Jolt physics doubled the fight frame rate.
- AoE3 hides the meaning of a texture's alpha in two places: the DDT header ("transparency" or "player color") and the material (standard, alpha). On a standard unit material a "transparency" alpha is ignored; cutting it made the Aztec War Chief lose his legs.
- Scenarios name techs by an index into their own tech table, not the game's: positions in today's techtreey.xml point at the wrong techs for older scenarios.

**Learned in M9:**
- AoE3 treats every native tribe as a hidden civ in civs.xml; its Age0 tech is the alliance a Trading Post grants. Guessing the tech from the socket ("Native" + subciv) missed seven tribes (NativeCarib for Caribs, ypNativeZen for Zen).
- Building behaviour lives in the tactics files: a building's modes are its tactics, each a list of actions (DanceBonus, AutoGather, ModifyGather, AutoRangedModify, Maintain...). protounitcommands.xml gives each mode its icon and tooltip; mode names repeat across files, the building's own command list does not.
- The Fire Pit's own model is empty except for 25 bones named for the dancers; the pit, fire and poles are attachments. Buildings never showed attachments before.
- Nothing in the data links a Wonder building to the tech it grants; the names do (ypWCWhitePagoda2 -> YPWonderChineseWhitePagoda2).

**Learned in the campaign work:**
- AoE3 scenarios keep their triggers self-contained: every condition and effect carries its own parameters and the XS template the editor generated, so the game never needs trigger3/typetest.xml.
- Triggers name objects by a string stored at the start of each object's unit chunk (its number when placed), not by the object's position in the file; resolving by position made settlers "work" on bushes.
- Editor helpers (cinematic blocks, path blocks, revealers, AI start points) are real protos with models, flagged OnlyInEditor; they must stay invisible but keep their positions, because triggers use them as waypoints.
- Granny stores each bone's scale as a 3x3 scale/shear matrix; keeping only its diagonal skewed 125 models in their rest pose. Approximating a bone from its own matrix and rebuilding the inverse binds from that approximation makes the rest pose and every animation with constant stretch exact.

**Learned in the tech tree work:**
- AoE3 keeps per-nation rules in three places: each nation's Age0 tech (what it can build and train, stat changes, enabled actions like the Manor's Spawn), its age techs in civs.xml (ColonializeBritish activates Colonialize), and civs.xml's blocktrain list (Russian batches). The tactics files hold actions that are off until a tech enables them.
- BasePercent adds a share of the original value: Veteran (1.2), Guard (1.3), Imperial (1.5) Musketeers reach 150 + 30 + 45 + 75 = 300 hit points, the real game's number.
- The Shadow flag only hides a tech from the tech-tree screen; German Doppelsoldner upgrades carry it and are researched at the Barracks.

**Learned in M8:**
- Loading a world blocks the main thread for seconds; with ENet's default timeouts the client dropped right after the match began. Spawning puppets a dozen per frame and 20-60 s peer timeouts fixed it.
- An RPC named `_input` silently overrides Node._input's signature check and stops the script compiling; RPC names must not collide with engine callbacks.
- Sending a unit's whole order queue on every change (instead of single commands) keeps the existing squad code, which edits queues directly, working unchanged for clients.

**Learned in M7:**
- AoE3 scenarios are zlib ("l33t") chunk trees. Terrain grids are x-major with 2-unit tiles; heights, water surface and water colour are per vertex, textures and water types per tile. The Asian Dynasties scenarios (version 7) store the texture index as 16 bits; reading it as 8 bits gave a snow checkerboard on Delhi.
- AoE3's world is left-handed: the converted models already are right-handed, so map positions flip z and objects use their stored forward axis.
- Underbrush and plant cards flag their alpha as "player color" although it is a cut-out; for nature objects under `art/terrain` the game cuts it out.
- Water drawn per tile shows the tile steps; drawing one more flat tile around the water and letting the ground cover it gives a natural shore.
- Radmin VPN and Hamachi show up as their own /8 networks (26.x, 25.x); discovery broadcasts go to every local network's broadcast address, not only 255.255.255.255.

**Open questions to answer in M0:**
- ~~Exact folder layout and `.bar` file names of the installed Complete Collection~~ — answered 2026-11-27: retail install at `E:\Age of Empires III - Complete Collection` (not Steam, no `bin\`), 23 BAR v2 archives, 2.6 GB. See `docs/formats.md` §1.
- ~~Is `granny2.dll` present, and is it 32-bit?~~ — answered 2026-11-27: yes, in the install root; 32-bit (x86), Granny 2.5.0.10, stdcall exports, all plan-A functions present. No 32-bit Python on the dev PC, but MSVC Build Tools 2022 with the x86 compiler is installed.
- ~~Which anim XML files define the Explorer and the Musketeer?~~ — answered 2026-11-27, confirmed by decoding: `art/units/explorers/explorer.xml.xmb` (model per civ, 33 anims incl. Walk/Run/HandAttack/RangedAttack/Reload/Death/Knockout) and `art/units/infantry_ranged/musketeer/musketeer.xml.xmb` (model per age upgrade; anims grouped by stance: `Volley_*`, `Defend_*`, `Charge_*`, `Cover_*`). See `docs/formats.md` §2.5 and §4.

**Learned in M0 that affects later milestones:**
- Walk animations can be layered: two clips, a lower body and an upper body (Explorer `Walk`). The M1 animation player has to handle that.
- Anims carry timed event tags (footsteps, presumably attack and fire moments). Useful for M3 hit timing and sounds.
- Every unit has a low-poly (`lp_`) model twin. That's a ready-made LOD for the 300-unit performance goal (§5.6).
- Bone names for attach points differ per skeleton (`Bip01 Head` vs `HEAD`). Read them from the XML, never hard-code them.
- Unit textures are tiny (the Explorer's body is 64×64). First-person close-ups will look soft; decide in M1 whether to filter or upscale locally.
- Bump maps are DXT5nm (X in alpha, Y in green). Swizzle them for Godot in the cache step.
- Unit textures use alpha as a player-color mask, not transparency. The material needs a team-color shader.
- Every `.gr2` has its own coordinate system and units. Animations are converted per file before they're applied, so the importer handles this and the game never sees it.
- Scale: 1 AoE3 unit ≈ 1.63 m by the files' own numbers, but the Explorer is 2.14 units tall. Pick one global scale factor in M1 so humans are about 1.8 m.
- Players need the 32-bit helper. v0.1.0 (2026-11-27, the first public release, source only) requires the free C++ Build Tools and builds it on the first import; shipping a prebuilt `grn_helper.exe` (our own code) is still an option for later releases.

**Learned in M1:**
- AoE3 bodies are a single mesh, so "hide the head mesh" (§5.2) is done by collapsing the head bone in first person (`HeadHider`). The hat is a separate attachment and is hidden by render layer.
- Layered anims (Walk = lower + upper body) are merged into one clip with the upper layer time-scaled. Real per-layer playback is possible later with AnimationTree layers if it looks off.
- Godot 4.7 runtime glTF needs embedded-uncompressed images and an ImporterMesh → Mesh conversion (`docs/cache.md`).
- Team color: the white coat areas are the player-color mask (texture alpha). A team-color shader is still to do (M5, or M6 when there is an enemy to tell apart).

**Learned in M2:**
- Formation moves in a crowd need avoidance (RVO) plus a "close enough" rule. Straight-line moves with nearest-slot assignment jam: early arrivals wall off late ones.
- My command sandbox can't put files into the user's real `%APPDATA%`. After any importer change, `python importer/main.py` must also run in the user's own terminal.
- AoE3's proto entry gives each unit a selection decal (`selection_hero_64x64` for heroes), icon and portrait. The importer now converts them per unit.

**Learned in M3:**
- Combat numbers live in the proto's `ProtoAction`, which beats the tactics file (Musketeer tactics: 13 ranged damage; proto: 23, the real AoE3 value). Animation timing lives in the anim XML's `Attack` tags.
- Unit texture alpha = player-color mask: alpha 0 means team color (verified on the textures). Godot keeps the importer's material `extras` at runtime, so team color only goes where AoE3 intends it.
- The legal notice is not on the HUD (your request). It's in `legaldisclaimer.txt`, to be shown on a future credits screen (rule 5).
- Self-tests must check poses, not just positions: the first M3 screenshots showed every unit in its rest pose and I missed it. The `pose` scenario now prints the tree state and visible attachments, and takes side views.
- AoE3 clips turn the whole body with the root bone (`Bip01`). An upper-body-only blend leaves that out, so shots fired while walking pointed sideways until the upper body was re-aligned to the clip's own root rotation.
- Skeleton modifiers' results are thrown away after each frame, so anything that reads bones afterwards (the first-person camera, the muzzle) has to apply the aim rotation itself.

**Learned in M4:**
- "The enemy under the crosshair" needs an aim assist in 3rd person: the camera sits behind and to the side, so at 25 m the crosshair ray often passes just beside the target. A 4° cone around the crosshair works at any distance; a radius around the ray's ground hit did not (it landed 140 m away).
- An interrupted standing order is worth keeping: attacks and charges go in front of the queue, so units go back to following or holding afterwards instead of standing where the fight ended.

**Learned in M6:**
- AoE3 infantry don't shoot buildings: every unit has a separate BuildingAttack (torches, Raze anims, Siege damage, 3 s). Using it made sieges look and balance right without inventing numbers.
- Let the AI's economy grow before it arms: training soldiers from the 7th Settler kept it at 8 Settlers with no food; from the 10th it reached 12 and still fielded waves.
- In Godot 4 `freed is Building` and `freed as Unit` raise errors: commands must check `is_instance_valid` before looking at their target.

**Learned in M5:**
- Villagers and buildings use AoE3's submodel system: a top-level component chooses a whole sub-file by Culture, Variation, Tech and BuildingCompletion, with `pNN` thresholds for construction stages. The Explorer and Musketeer never needed it.
- AoE3 keeps per-material alpha intent in the textures: leaves and bushes are cut-outs ("transparency"), unit textures are team-color masks. Treating every alpha as team color turned trees into squares.
- Godot timers count game time: speeding a test up with `Engine.time_scale` keeps the waits in game seconds.

**Learned in the sound pass:**
- AoE3 wires sound in four places: per-unit `_snds.xml` (voices, grunts, deaths per civ), the soundset table, anim tags (shots, swings, body falls, footsteps) and impact effects (hits per material). All WAVs are plain PCM, so the cache keeps them as they are.
- AoE3 mixes for a camera 40 m up; footsteps at its volume are inaudible next to the unit. Ours are 25x louder, still well under the shots (measured from a recording of the game's output in the `audio` self-test).
