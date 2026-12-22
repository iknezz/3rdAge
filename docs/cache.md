# The asset cache (`user://aoe3_cache/`)

`python importer/main.py` writes everything the game loads into one folder on the player's PC. The game reads only this folder, never the AoE3 install. Nothing in it may be committed or shared (rule 1 of the brief).

## Location

Godot's `user://` for a project named **3rdAge** (no custom user dir):

| OS | Folder |
|---|---|
| Windows | `%APPDATA%\Godot\app_userdata\3rdAge\aoe3_cache` |
| Linux | `~/.local/share/godot/app_userdata/3rdAge/aoe3_cache` |
| macOS | `~/Library/Application Support/Godot/app_userdata/3rdAge/aoe3_cache` |

`--cache DIR` or the `AOE3_CACHE` environment variable overrides it. If the Godot project ever sets `application/config/use_custom_user_dir`, the default here must change with it.

## Layout

```
aoe3_cache/
├── manifest.json                 importer version, AoE3 versions, every file with its hash
├── units/<unit>.json             one recipe per unit (lower-case proto name)
├── models/<art path>.gltf/.bin   mesh + skin + skeleton, no animations
├── anims/<art path>.gltf/.bin    one clip each: skeleton + skin, no mesh, one animation
├── textures/<art path>.png       decoded DDT, alpha kept
├── textures/de/<art path>.png    Definitive Edition base colours at 512 px, alpha = player-colour mask (--models de)
├── sounds/music/<category>/<name>.mp3   soundtrack, copied as is (gameplay, battle, interface)
├── sounds/sfx/<file>.wav         sound effects and voice lines, copied as is (PCM WAV)
└── effects/effects.json          AoE3 particle effects the game uses (emitters, sets, impact effects)
```

`<art path>` is the AoE3 archive path without the leading `art/`, lower-cased, extension replaced, e.g. `art/units/explorers/b_explorer.gr2` becomes `models/units/explorers/b_explorer.gltf`. Paths in all JSON files use `/` and are relative to the cache root. Model glTFs reference textures with relative URIs (`../../../textures/units/explorers/b_explorer.png`).

## Conventions inside the glTF files

- glTF axes (+Y up, model faces +Z). Units are AoE3's (1 unit ≈ 1.63 m by the files' own numbers; the Explorer is 2.14 units tall). The game applies one global scale; see `3rdAge.md`.
- Bones are glTF nodes named exactly like the Granny bones (`Bip01 R Thigh`). A model has one skin over all its bones.
- An anim glTF contains the skeleton of the model it was sampled with, plus one animation (named after the clip file) with LINEAR channels for the bones that clip animates, at 30 fps. Bones the clip doesn't touch have no channel.
- **Clips are shared across models.** When a clip is applied to a model whose skeleton lacks some of the clip's bones (e.g. ponytail bones), drop those tracks. Each clip is sampled with whichever of its units' models covers the most of its tracks; `tracks_lost` lists tracks no model had.
- Materials: base color texture only, `metallic 0`, `roughness 1`, alpha mode OPAQUE. The PNG keeps its alpha channel, and the material `extras.aoe3_alpha` says what it means. `player_color` means alpha marks where the team color goes, not transparency.
- Models from the Definitive Edition (`--models de`) use the legacy bone names and rest poses, so the same clips drive them. Their materials have `extras.aoe3_de: true`; `aoe3_alphatest` comes from the DE material definition (cut-outs: alpha 0 is a hole, anything else is the player-colour mask, never below 8/255), and two-sided definitions set glTF `doubleSided` and `extras.aoe3_two_sided`. A DE model's `meta` in `files` adds `model_source` (`de` or `legacy`), `de_fit` or `de_rejected` (the reason), `sampler_bones` (the legacy bones, used to pick clip samplers) and `de_textures`. Props units hold or wear (attachments under `art/units/`) have their mesh turned and moved within the grip bone's frame to sit like the legacy one, when the shapes match closely enough to tell; their `de_fit` then includes `placed like legacy: turned ..., moved (x, y, z)`. The bones keep the DE rest pose, so the game grips them by the same bone.

## `manifest.json`

| Key | Content |
|---|---|
| `importer_version`, `cache_layout` | bump either and everything is rebuilt |
| `generated` | UTC time of the run (the only non-deterministic value) |
| `aoe3` | install folder, products with registry versions, exe file versions, Granny version |
| `options` | lod, fps, units and texture globs used; `models` (`legacy` or `de`) and `de_install` (the Definitive Edition folder, or null) |
| `model_sources` | how many models came from each source: `{"de": n, "legacy": n}` |
| `de_rejected` | with `--models de`: why DE models were not used, counted by reason (`bind pose moved`, `DE lacks animated bones`, `size changed`, `texture missing`, `unreadable`...) |
| `units` | unit name → `units/<unit>.json` |
| `cultures` | civ (lower-case) → culture, from `data/civs.xml` (`british` → `westerneurope`) |
| `textures` | extra textures requested with `--textures`: terrain (New England grounds, forest floor, shorelines, cliffs, riverbed, underwater) and water frames |
| `props` | decoration models requested with `--props`: art path → `models/…gltf` |
| `maps` | converted campaign scenarios: id → `{json, title, group, size, players, objects, objects_converted}` |
| `ui` | original UI textures (menus, console, icons) as `textures/ui/…png` |
| `fonts` | the install's fonts copied to `fonts/` |
| `music` | `{"gameplay": [...], "battle": [...], "interface": [...]}`: lists of `sounds/music/...mp3` paths. The track title is in that file's `meta.title`. |
| `sounds` | `soundsets`: name → `{volume, maxnum, files: [{path: "sounds/sfx/...wav", volume}]}` for every soundset the units use; `impacts`: `{"gun": {"flesh": [...], "terraingrass": [...]}, "melee": {...}}` (the first soundset of a material is the hit itself); `footsteps` and `near_miss`: the generic soundset names; `hoofsteps`: the horse footstep soundsets (`HorseHoof1`-`4`); `found_in`: the soundset files read |
| `techs` | `techs.json`: the tech tree for the nations in `civs` (see Techs below) |
| `missing` | archive paths referenced by a unit but not found |
| `track_names` | source SHA-1 → track names, so re-runs don't re-read unchanged clips |
| `files` | every output file → `sha1`, `bytes`, `fingerprint` (hash of importer version + inputs' SHA-1 + options), `sources`, `meta` (on the first file of a pair; `.bin` files say `part_of`) |

Re-running skips an output when its fingerprint and file SHA-1 both match; a changed or damaged file is rebuilt. Two clean runs give byte-identical outputs.

## `units/<unit>.json`

| Key | Content |
|---|---|
| `unit`, `proto_id`, `display_name` | from proto and the English string table |
| `proto` | the unit's whole proto entry as JSON (lower-case keys, `@attr` for attributes), e.g. `maxvelocity` 4.5, `maxrunvelocity` 6.5, `initialhitpoints` 400, `obstructionradiusx`, `turnrate`, `tactics` |
| `tactics` | the unit's `data/tactics/*.tactics` as JSON: actions (`MusketAttack` → `anim` `Volley_standing_attack`, `reloadanim`, `damage`, `maxrange`, `rof`, accuracy, spread …) and stances |
| `anim_file`, `defined_bones` | the anim XML and its `definebone` list |
| `body` | list of model variants: `{"when": {"Civ": "british", "LowPoly": "normal"}, "models": [art path], "attach": [...]}`. `when` holds the logic selectors that pick this variant (`Civ`, `Tech`, `LowPoly`, …). With the default `--lod normal`, low-poly variants are left out. |
| `attachments` | name → `{components: {name: {variants: [{when, assets, attach}]}}, anims, include?}` (hats, muskets, tools; `include` is the anim XML it came from) |
| `submodels` | for units whose body picks a submodel (Settler, buildings): name → `{body_component, body, decal, attachments, anims}`, each like a unit of its own. The top-level `body` entries then carry `"submodel": name` instead of models, and the top-level `anims`/`attachments` are empty. `filters` records the Culture/Tech branches that were kept: Culture `westerneurope` and Tech `none` for units, the three European cultures and every Tech branch (one model set per age) for buildings. |
| `anims` | anim name → `{variants: [...], components, attach}`. Each variant: `{when, type, weight, layers: [clip art paths], tags: [{type, time (0–1 fraction of the clip), …}], attach}`. **Variants are alternatives** (pick by `weight`, `null` = equal). **Layers play together** (Walk = lower body + upper body, of different lengths). |
| `attach` entries | `{attachment, from_bone, to_bone, sync_anims}`: place the attachment's `from_bone` on the unit's `to_bone` |
| `models` | art path → `{gltf, rig, bones, textures, vertices, triangles}` for every body and attachment model |
| `clips` | clip art path → `{gltf, duration, tracks, tracks_lost, sampled_with}` |
| `rigs` | the distinct skeletons among body models (bone set + parents, order ignored) |
| `decal` | selection circle and fake shadow texture names, as in the XML |
| `ui` | converted PNGs for the game's UI: `selection` (selection circle; the Explorer's is a star-shaped hero circle), `shadow`, `icon`, `portrait`, plus `decal_size` [width, height] in AoE3 units |
| `sounds` | sound type → `{civ: soundset}` from `Sound/<unit>_snds.xml`: `Select`, `Acknowledge`, `Attack` (the voice for an attack order), `Grunt`, `Death`, and for the Explorer `KnockOut`, `KnockOutRevived`, `Claim`, `Ransomed`. Civ keys are lower-case (`british`); `*` means any civ. `sound_file_found_in` says which file it came from. |
| `missing`, `warnings` | what could not be found or was odd in the XML |

Animation sounds need no extra table: the anims' `tags` already hold `SpecificSoundSet` entries with the soundset name (`RifleShot`, `MusketShot`, `Swoosh`, `RagdollImpact`) and footstep tags.

Not converted yet: particle systems (`HealRays`), attachment animations for `sync_anims` attachments, bump maps, ambient and building sounds.

## Loading in Godot 4.7 (verified)

`game/scripts/core/asset_cache.gd` does this. The rules were found by testing:

- Set `GLTFState.handle_binary_image = HANDLE_BINARY_EMBED_AS_UNCOMPRESSED` before `append_from_file`. The default tries to extract and import textures through the editor and crashes outside it.
- `generate_scene()` returns `ImporterMeshInstance3D` at runtime. Replace each with a `MeshInstance3D` (`mesh = importer_mesh.get_mesh()`, keep `skin` and `skeleton`).
- glTF image `name`s must not look like paths. `Art/units/…/x.ddt` crashed Godot when two primitives shared the material, so the importer writes the bare stem (importer 0.1.1).
- A model scene is `root → Skeleton3D → MeshInstance3D`. An anim scene is `root → Skeleton3D + AnimationPlayer`, with tracks addressed as `Skeleton3D:<bone>`, so clips can be re-pointed at any unit's skeleton. Godot drops constant tracks on import.
- Relative texture URIs with `../` resolve fine from `user://`.

## Maps

`maps/<id>.json` holds the title, campaign, size in tiles, tile size, the texture palette (cache paths,
`null` when a texture is missing), water type names, the scenario's player numbers and every placed
object (`proto`, `player`, `at` in AoE3 units, `facing` as the x/z of the object's forward axis).
When the map has cliffs or a cliff type can be guessed, `cliff_type` names it (data/clifftypes.xml)
and `cliff_texture` is the cache path of that type's piece texture.
`trade_routes` lists each route as `{"points": [[x, y, z], ...], "terrain": "dirt"}` (AoE3 units, the
route type from traderoutes.xml): random maps get them from the generator, campaign scenarios from
their `Tr` chunks (the editor's waypoints; 38 scenarios have routes).
Scenario maps also carry `camera_tracks` (`name`, `duration` in ms, `points` of `t` in ms, `at` in
AoE3 units and `quat` x/y/z/w turning +Z into the view direction), `camera_start` (`at`, `dir`, `up`)
and `player_ai` (per player number: `script`, the AI loader, and `params`, the values it sets).
Objects carry their scenario `id`.
`maps/<id>.bin` holds, little-endian: vertex heights (float32, (w+1)·(h+1), x-major), water surface
heights (same), water colour (RGBA8 per vertex), texture palette index (uint16 per tile, 65535 none)
and water type (uint8 per tile, 255 dry).

Random maps generated from the install's random-map scripts (`RM3/*.xs`, see `importer/randommap.py`)
are written the same way as `maps/rm_<script>.json` + `.bin`, with `group` `Random Maps`, the map's
`description` from its `.xml`, `players` 1..N and a `starts` list with one `[x, y, z]` (AoE3 units) per
player, which `MapData.start_spots()` uses instead of guessing from player-owned objects. Their objects
are only player-0 Mother Nature (trees, mines, berry bushes, animals, fish, nuggets, sockets); the towns
are built by the game. The default run makes every RM3 map for 2 players with seed 1; `--random-maps`,
`--no-random-maps`, `--random-players 2-8` and `--random-seed` change that. The generator keeps each
result in `importer/out/randommaps/` (outside the cache) and reuses it while the script, player count,
seed and generator version are unchanged.

Maps made with the World Generator use the same two files, in
`%APPDATA%/Godot/app_userdata/3rdAge/custom_maps/<id>/map.json` and `map.bin`, with their textures in
`textures/` next to them and an extra `starts` list. They are outside `aoe3_cache`, so rebuilding the
cache keeps them.

## Home City (`homecity.json`)

Written by `importer/homecity.py`; the manifest's `homecity` field holds the file name.
`{"format": 3, "levels": {"max_level", "xp_bonus", "levels": [{"xp", "max_deck"}]}, "civs": {...}}`.
Each nation (`british`, `xpsioux`, `japanese` ...) has `city_name`, `hero_name`, `cards` (`tech`,
`max_count` with -1 for no limit, `level` 0/10/25/40, `prereq` the card above it in the tree, `age`,
`unit_count` the number printed on the card, `infinite_in_last_age`), `decks` (`name`, `default`,
`cards`) and, since format 2, `buildings`: the Home City buildings that hold cards, in the file's
order, each with `name`, `title`, `rollover`, `portrait`, `unlock_level`, `cards` (`tech`, `x` the
column 0-7.7, `y` the row 1-7, `extra` for cards the importer placed) and `starting` (the cards a new
Home City owns there). Format 3 adds `scene`: `city`, `water`, `background` (unit names of data-only
units in `units/`), `camera` (`at`, `forward`, `up`, `fov` in radians), `lightset_name`, `lightset`
(the .lgt values), `buildings` (`name`, `title`, `rollover`, `unit`, `bone`, `camera`, `customization`)
and `props` (`name`, `type`, `title`, `description`, `level`, `unit`, `bone`, `building`, `icon`,
`variation`, `lightset`, `lightset_values`, `active`). Cards have `revolt` for revolution cards.
The top level also has `walker_groups` (culture group name: the cultures it covers) and `walkers`
(`unit` the data-only `HCWalker_<group>_<name>` unit, `group`, `min`, `max`, `speed`): the citizens
who stroll between the city skeleton's path nodes.
Format 4 adds to each `scene` a `pathdata` (the art path of the city's walkable-area model, converted as a
loose prop listed in the manifest's `props`) and `waypoints` (`bone`, and `exit`, `performance`, `vendor`,
`shipment_end`, `shipment_start` when set): citizens path over the walkable area between these waypoints.

The manifest's `personalities` section lists the AI personalities per nation (`{civ: [{name, file,
tooltip, icon, chatset}]}`); lobby bots are named after them.

## Campaigns (`campaigns.json`)

Written by `importer/campaigns.py`; the manifest's `campaigns` field holds the file name.
`{"format": 1, "campaigns": [{"id", "title", "rollover", "folder", "nodes": [...]}]}`, one entry per
`Campaign/*/*.xml` file, its nodes in the file's order: `map` (the scenario's map id), `title`, `act`,
`cinematic`, `visible`, `converted`, `story` (the loading-screen text), `image` (the loading-screen
painting in `textures/`, or null) and `no_home_city`. The game keeps the player's progress outside the
cache, in `user://campaigns.cfg`.

## Effects

`effects/effects.json` holds the converted AoE3 particle effects (importer/effects.py), and `manifest.json` points to it under `"effects": {"file": ..., "particles": n, "sets": n, "impacts": [...]}`.

- `particles`: one entry per `.particle` emitter, keyed by its lower-case art path: emitter, shape, appearance, opacity/scale/speed/colour stages and forces, and `textures` (PNG paths in `textures/`).
- `sets`: particle sets by lower-case name (from `particlesets*.xml`), each a list of `{particle, bone}`; single files used as attachments appear as `file:<path>`.
- `impacts`: impact effects by name (`cannon`, `mortar`, `gun`, `arrow`, `melee`, `torch`...), each surface (`terraingrass`, `terrainwater`, `wood`, `flesh`...) a list of weighted `{sets, secondary, sounds}`.
- `attachments`: particle files named by unit and building animation attachments, mapped to their set key.


## Techs (`techs.json`)

Written by `importer/techs.py`; the manifest's `techs` field holds the file name. The game's `Techs` autoload reads it.

```json
{
  "format": 2,
  "source": "loose:data/techtreey.xml.XMB",
  "techs": {
    "VeteranMusketeers": {
      "name": "VeteranMusketeers",
      "display_name": "Veteran Musketeers",
      "rollover": "Musketeer attack and hitpoints increased.",
      "status": "unobtainable",
      "flags": ["UpgradeTech", "CountsTowardMilitaryScore"],
      "points": 30.0,
      "cost": {"Wood": 200.0, "Gold": 200.0},
      "prereqs": [],
      "age_prereqs": ["Fortressize"],
      "age": 2,
      "icon": "textures/ui/techs/veteran_infantry/veteran_infantry.png",
      "effects": [
        {"type": "Data", "subtype": "Hitpoints", "amount": 1.2, "relativity": "BasePercent", "target_type": "ProtoUnit", "target": "Musketeer"},
        {"type": "SetName", "proto": "Musketeer", "newname": "36175", "name": "Veteran Musketeer"}
      ]
    }
  },
  "civs": {
    "russians": {
      "age_techs": ["Age0Russian", "ColonializeRussian", "FortressizeRussian", "IndustrializeRussian", "ImperializeRussian"],
      "blocktrain": [{"building": "TownCenter", "unit": "Settler", "count": 3}],
      "starting_units": ["Explorer"],
      "town_starting_units": ["Settler", "..."],
      "building_efficiency": 0.3,
      "armies": []
    },
    "chinese": {
      "armies": [{"building": "ypWarAcademy", "army": "ypStandardArmy", "units": [["ypChuKoNu", 3], ["ypSteppeRider", 2]]}]
    }
  },
  "natives": {
    "Caribs": {"age_tech": "NativeCarib", "display_name": "Caribs", "culture": "Grass", "portrait": "textures/ui/native_allies/carib.png"}
  },
  "wonders": {"ypWCWhitePagoda2": "YPWonderChineseWhitePagoda2"},
  "commands": {
    "Tactic14": {"tactic": "FertilityDance", "icon": "textures/ui/fire_pit/fertility.png", "active_icon": "textures/ui/fire_pit/fertility_on.png",
                 "rollover": "Perform a Fertility Dance to speed unit production."}
  },
  "abilities": {"ypwitajmahal2": [{"power": "ypPowerCeaseFire", "rof": 450.0, "cast_on_self": true}]},
  "powers": {
    "ypPowerCeaseFire": {"type": "CeaseFire", "display_name": "Cease Fire", "rollover": "...", "icon": "textures/ui/abilities/ability_ceasefire.png",
                         "effects": [], "activetime": "20"}
  }
}
```

- Format 2 (M9) adds `armies` per civ (civs.xml's multipleblocktrain: a banner army trained at a building arrives as these units), `natives` (every native tribe's civ from civs.xml; its Age0 tech is the alliance a Trading Post on its socket grants), `wonders` (each Asian Wonder building and the tech it grants when built, matched by name), `commands` (icons and tooltips of building modes, by command name, from protounitcommands.xml), and `abilities` / `powers` (abilities.xml and powers.xml whole).

- The exported techs are every nation's age techs, every tech in the `<Tech>` list of a building a nation can build, and everything they reach through prerequisites and `TechStatus` effects (477 on the Complete Collection).
- `status` is the tech's starting status; nations change it with `TechStatus` effects (`Age0British` makes `VeteranMusketeers` obtainable).
- `points` is AoE3's ResearchPoints (seconds). `age` comes from a prerequisite on Colonialize (1), Fortressize (2), Industrialize (3) or Imperialize (4).
- An effect keeps every attribute of the XML (lower-case keys); `<Target>` becomes `target_type` and `target`, and an effect without one (TechStatus, SetAge) has its text as `target`. `TextOutput` effects are dropped.
- Which buildings research which techs is not repeated here: it is the `tech` list of the building's proto in `units/<building>.json` (with `@page`, `@row`, `@column`).
- Tech icons are converted into `textures/ui/techs/...png` like every other texture.
