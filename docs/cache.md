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
├── sounds/music/<category>/<name>.mp3   soundtrack, copied as is (gameplay, battle, interface)
└── sounds/sfx/<file>.wav         sound effects and voice lines, copied as is (PCM WAV)
```

`<art path>` is the AoE3 archive path without the leading `art/`, lower-cased, extension replaced, e.g. `art/units/explorers/b_explorer.gr2` becomes `models/units/explorers/b_explorer.gltf`. Paths in all JSON files use `/` and are relative to the cache root. Model glTFs reference textures with relative URIs (`../../../textures/units/explorers/b_explorer.png`).

## Conventions inside the glTF files

- glTF axes (+Y up, model faces +Z). Units are AoE3's (1 unit ≈ 1.63 m by the files' own numbers; the Explorer is 2.14 units tall). The game applies one global scale; see `3rdAge.md`.
- Bones are glTF nodes named exactly like the Granny bones (`Bip01 R Thigh`). A model has one skin over all its bones.
- An anim glTF contains the skeleton of the model it was sampled with, plus one animation (named after the clip file) with LINEAR channels for the bones that clip animates, at 30 fps. Bones the clip doesn't touch have no channel.
- **Clips are shared across models.** When a clip is applied to a model whose skeleton lacks some of the clip's bones (e.g. ponytail bones), drop those tracks. Each clip is sampled with whichever of its units' models covers the most of its tracks; `tracks_lost` lists tracks no model had.
- Materials: base color texture only, `metallic 0`, `roughness 1`, alpha mode OPAQUE. The PNG keeps its alpha channel, and the material `extras.aoe3_alpha` says what it means. `player_color` means alpha marks where the team color goes, not transparency.

## `manifest.json`

| Key | Content |
|---|---|
| `importer_version`, `cache_layout` | bump either and everything is rebuilt |
| `generated` | UTC time of the run (the only non-deterministic value) |
| `aoe3` | install folder, products with registry versions, exe file versions, Granny version |
| `options` | lod, fps, units and texture globs used |
| `units` | unit name → `units/<unit>.json` |
| `cultures` | civ (lower-case) → culture, from `data/civs.xml` (`british` → `westerneurope`) |
| `textures` | extra textures requested with `--textures` (terrain) |
| `music` | `{"gameplay": [...], "battle": [...], "interface": [...]}`: lists of `sounds/music/...mp3` paths. The track title is in that file's `meta.title`. |
| `sounds` | `soundsets`: name → `{volume, maxnum, files: [{path: "sounds/sfx/...wav", volume}]}` for every soundset the units use; `impacts`: `{"gun": {"flesh": [...], "terraingrass": [...]}, "melee": {...}}` (the first soundset of a material is the hit itself); `footsteps` and `near_miss`: the generic soundset names; `found_in`: the soundset files read |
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
| `submodels` | for units whose body picks a submodel (Settler, buildings): name → `{body_component, body, decal, attachments, anims}`, each like a unit of its own. The top-level `body` entries then carry `"submodel": name` instead of models, and the top-level `anims`/`attachments` are empty. `filters` records the Culture/Tech branches that were kept. |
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
