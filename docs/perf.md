# Performance log

Target (brief 5.6): 300 units on screen at 60 fps, 1080p, on a mid-range PC. Logged at the end of every milestone.

Measured with the scripted self-test (`godot --path game -- --autotest=DIR`): 3 s after the scripted walkabout, vsync off.

## M1 — Walkabout (2026-11-27)

| | |
|---|---|
| Machine | NVIDIA GeForce RTX 4070 Ti (high-end, **not** the mid-range target), Godot 4.7.2, Forward+ |
| Scene | 256 × 256 m field, hero (Explorer with hat and musket) + 10 Musketeers (with guns), 1 shadowed sun |
| Resolution | 1280 × 720 window |
| Average | **2,340 fps** (0.43 ms per frame) |
| Worst frame | 66 ms, a one-off hitch; suspected shader compilation on first use, not yet confirmed |
| Draw calls | 23 |
| Objects / primitives | 903 / 2,390 |
| Memory | 63 MB static, 208 MB video |
| Asset loading | each model glTF is loaded once and duplicated per unit; each clip is loaded once and shared |

## M2 — RTS view + switching (2026-11-27)

| | |
|---|---|
| Machine | same RTX 4070 Ti; the user's Godot editor and a game instance were open during some runs, so these numbers are noisy |
| Scene | as M1, plus selection rings on all 11 units, NavigationAgent3D with RVO avoidance per unit, RTS camera at 26 m at the end |
| Resolution | 1280 × 720 to 1920 × 1017 (the test window size varied) |
| Average | 1,300–2,000 fps over runs (vs 2,340 in M1) |
| Worst frame | 87–141 ms, one-off hitches. Suspected: shaders compiling the first time the rings and the RTS view appear. Still to investigate. |
| Draw calls | 117–133 (all units, their rings and shadows in view from above) |
| Memory | 65 MB static, 211–297 MB video |

- Avoidance and navigation run on Godot's NavigationServer. 11 agents cost nothing measurable; 300 will need checking.
- The worst-frame hitches are growing with each new material. Shader warm-up at load time is now worth doing before M3.

## M3 — Combat (2026-11-27)

| | |
|---|---|
| Machine | same RTX 4070 Ti |
| Scene | 19 units (hero, 10 Musketeers, 5 dummies, 3 enemies), team-color shader, combat effects, AnimationTree with action, death and knockout states per unit |
| Resolution | 1280 × 720 |
| Average | ~1,650–1,700 fps |
| Worst frame | ~146 ms, one-off; same suspected cause (shader compilation on first use: team-color shader, smoke, death states) |
| Draw calls | 69–140 depending on view |
| Memory | 90 MB static (up from 65 MB: composed combat animations per unit), 202 MB video |

- Each unit composes its own copy of every combat animation (death, recoil, attack and reload variants). That's the jump in static memory. Sharing composed animations between units of the same type and skeleton is the obvious fix before scaling to hundreds of units.
- AI target scanning loops over all units 5 times a second per unit, which is O(n²). Fine for 19 units; needs a spatial grid before 300.
- Shader warm-up is now overdue: the first-use hitch is ~150 ms.

## M4 — Squad orders (2026-11-27)

| | |
|---|---|
| Machine | same RTX 4070 Ti |
| Scene | 18 units at the end of the m4 test (one Musketeer lost in the charge), all of the squad following the hero |
| Resolution | 1280 × 720 |
| Average | ~1,140 fps |
| Worst frame | ~89 ms, one-off; same suspected cause (shader compilation on first use) |
| Draw calls | 135 |
| Memory | 92 MB static, 205 MB video |

- Squad orders add no per-frame cost of their own beyond the HUD status line (one pass over the squad) and the order wheel while it is open. Followers re-read the leader's transform every tick, which is free.
- Still O(n²): AI target scanning and the nearby-unit search for squad orders (only when an order is given).

## M5 — Economy (2026-11-27)

| | |
|---|---|
| Machine | same RTX 4070 Ti |
| Scene | 24 units (hero, 10 Musketeers, 7 Settlers, dummies, enemies), 3 buildings, 70 trees, 5 berry bushes, a gold mine; baked navmesh with ~530 polygons |
| Resolution | 1280 × 720 |
| Average | ~780 fps (m5 end), 750–1,000 fps in the older scenarios with the town loaded |
| Worst frame | ~48 ms one-off |
| Draw calls | 390–840 (the forest: every tree is its own mesh) |
| Memory | 135 MB static, 224 MB video |

- The forest dominates draw calls. Trees are ideal for MultiMesh instancing (same few meshes, static); worth doing before bigger maps (M7).
- The navmesh bake (256 m field, 0.25 m cells) runs once at start and on a thread afterwards; not yet timed.

## M6 — Enemy AI (2026-11-27)

| | |
|---|---|
| Machine | same RTX 4070 Ti |
| Scene | two towns (6 buildings, 140 trees), up to ~45 units by minute six, battles at a Town Center |
| Notes | the AI thinks once a second (a few loops over the unit and building groups); the m6 self-test ran six game minutes at 8x speed without frame problems |

- Still to measure properly at normal speed during a big battle; the forest draw calls (now two forests) remain the biggest cost.

Notes and next steps:
- Far too few units to say anything about the 300-unit target. M2 has 11 units too; build a 300-unit stress scene during M2 or M3 (see the LOD plan in brief 5.6, and the `lp_` low-poly models the importer can already convert with `--lod all`).
- Each unit has its own AnimationTree. At 300 units that will be the first thing to profile.
- Look into the 66 ms hitch: precompile shaders, or warm them up during loading.
- Re-measure on a mid-range GPU before calling any target met.
