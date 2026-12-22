<div align="center">

# ⚔️ 3rdAge

### Command the colony. Lead from the front.

*A free, non-commercial game in Godot: play the hero of a colony and switch at any moment between first person, third person and a classic top-down RTS view of the same live match.*

[![Latest release](https://img.shields.io/github/v/release/iknezz/3rdAge?label=release&color=d4a017&logo=github)](https://github.com/iknezz/3rdAge/releases/latest)
[![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![Python 3.10+](https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python&logoColor=white)](https://www.python.org)
[![Platform: Windows](https://img.shields.io/badge/Platform-Windows-0078D6?logo=windows&logoColor=white)](#-requirements)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![No game files included](https://img.shields.io/badge/AoE3%20files%20included-none-critical)](#%EF%B8%8F-legal)

**[⬇️ Download](https://github.com/iknezz/3rdAge/releases)** · **[🚀 Quick start](#-quick-start)** · **[🎮 Controls](#-controls)** · **[🗺️ World Generator](#%EF%B8%8F-world-generator)** · **[🧰 Importer](#-importer)**

</div>

---

> [!IMPORTANT]
> 3rdAge ships **no game assets**. It reads the models, textures, animations, effects and sounds from **your own installed copy of Age of Empires III: Complete Collection (2007 / legacy)** and converts them into a local cache on your PC. Without that installation, 3rdAge does not run.

> [!TIP]
> **🆕 New in v0.2.19**
> - ⚡ **Big armies at 60 fps and more:** a squad of 310 units following the hero runs at about 95-105 fps (13-15 before), 300 units fighting at about 65-75 fps (18 before)
>
> **Since v0.2.18**
> - ⚓ **Asian port on the shore:** the Japanese, Chinese and Indians can build their port at the water's edge, like the Dock of the other nations
>
> Full notes: **[v0.2.19 release](https://github.com/iknezz/3rdAge/releases/tag/v0.2.19)** · Updating from v0.2.18? No importer run needed.

## ✨ Highlights

| | |
|---|---|
| 🎥 **Three views, one battle** | Fight as the Explorer in first or third person, then press **Tab** for the RTS view of the same live match. |
| 🏰 **Every nation** | The eight European nations, the Iroquois, Sioux and Aztecs with their Fire Pit dances, and the Japanese, Chinese and Indians with their Wonders, powers and banner armies: units, buildings, techs and ages straight from the game data, with real damage, bonuses and armor. |
| 🧭 **Your own nation** | Name it, give it a flag and pick two nations: it plays with both armies, buildings and tech trees and one Home City with both card trees, and builds with either nation's look. |
| 👑 **Revolution & Consulate** | Revolt in the Industrial Age with one of your nation's two leaders and turn your villagers into militia, or trade Export at the Consulate for allied armies and improvements. |
| 📜 **The campaigns** | Blood, Ice and Steel, Fire and Shadow and The Asian Dynasties from your install, act by act: all 145 scenarios with their triggers, objectives, dialogue and camera cinematics. |
| 🏛️ **Your Home City** | The original deck builder with every nation's card trees, your city in 3D with its customizations, and a **Walk** mode to stroll through it as your explorer. |
| 🪶 **Native allies** | Build a Trading Post in a native village to ally with its tribe and train its warriors, on random and campaign maps alike. |
| 🌐 **Skirmish & online** | Up to 8 players with bots, nations, colours and teams; play over LAN, the internet (UPnP or a relay with room codes), Radmin VPN or Hamachi. Dropped players rejoin, and if the host leaves another player takes over. |
| ⛵ **Naval warfare** | Docks, fishing boats and warships. Side guns only fire to the side, so turn for the broadside. Board a ship with your Explorer and sail it yourself. |
| 💣 **Artillery** | Guns unlimber before they fire; shells hit everything around the impact and batter buildings down. |
| 🔥 **AoE3's own visuals** | The original particle effects, impact sounds, burning and collapsing buildings, sinking wrecks, turning windmills and billowing sails. |
| 🗺️ **Maps galore** | The campaign maps, AoE3's random maps generated from their own scripts, and your own maps from two images, with natural rock cliffs and steep hills. |
| 🌦️ **A living world** | Day and night with sun, moon and stars, random weather with mist on rainy, snowy and some foggy nights, wandering wild game that flees when shot, fog of war, chat and the classic cheat codes. |
| ⚡ **Big battles** | Hundreds of units at once: 300 fighting units run at about 65-75 fps in the RTS view and a squad of 300 follows the hero at about 100 fps, and shaders are prepared while the match loads. |

See [3rdAge.md](3rdAge.md) for the full project brief and milestone status.

## 📋 Requirements

- 🏛️ **Age of Empires III: Complete Collection** (legacy), installed
- ✨ Optional: **Age of Empires III: Definitive Edition**, installed, if you want its unit and building models (everything else still comes from the legacy game)

That is all for the standalone package. To run from source you also need:

- 🐍 **Python 3.10+** (64-bit) for the importer, with `pip install pillow numpy`
- 🛠️ The free **Build Tools for Visual Studio** with the C++ workload (the importer builds its small 32-bit Granny helper with them on the first run)
- 🎮 **Godot 4.7** (free, from [godotengine.org](https://godotengine.org)) for the game

## 🚀 Quick start

### 📦 Standalone (no Python, no Godot)

1. Download **3rdAge-vX.Y.Z-windows.zip** from the [Releases page](https://github.com/iknezz/3rdAge/releases) and extract it anywhere. It holds the game, the importer and no Age of Empires III files.
2. Start **3rdAge.exe**. The setup screen shows the Age of Empires III install it found (and the Definitive Edition, if you have it) and lets you pick **Legacy** or **Definitive Edition** unit and building models. Press **Build the asset cache**: the importer converts your install, a few minutes the first time. The menu opens by itself when it is done. You can switch models later under **Options › Game data**.
3. Play. Windows may say the program is from an unknown publisher: choose **More info › Run anyway**.

### 🛠️ From source

**1. Download** the latest version from the [Releases page](https://github.com/iknezz/3rdAge/releases): grab the source code (zip) and extract it anywhere. It contains only 3rdAge's own code.

**2. Build the asset cache** from your own Age of Empires III installation (a few minutes the first time; re-running only converts what changed):

```
pip install pillow numpy
python importer/main.py
```

**3. Play.** Let Godot index the project once, then run it:

```
godot --headless --path game --import
godot --path game
```

Or open `game/project.godot` in the Godot editor and press **Play**.

> [!NOTE]
> **Updating?** Standalone: extract the new zip over your old folder, and when the release notes ask for it, run `Importer\3rdAge Importer.exe` again. From source: download the new version over your old folder (or `git pull`), then run `python importer/main.py` again. New versions often need new data, and only the new parts are converted.

## 🏁 Playing

The game starts in the main menu.

- **Single Player** offers **Campaign** and **Skirmish**. Campaign plays the original campaigns from your install (the tutorials, Blood, Ice and Steel, Fire and Shadow, The Asian Dynasties) in order, with each act's story and painting; winning a scenario unlocks the next. Skirmish opens the lobby: up to 8 players (you, bots, open or closed slots), each with a nation (or one of your custom factions), one of 14 colours and a team ("-" plays alone), and the map: Twin Fords (the 3rdAge map), AoE3's random maps, or maps made with the World Generator (the campaign maps stay in Campaign).
- **LAN Game** (or the LAN box in the lobby) hosts the lobby on your network and lists other lobbies; players on Radmin VPN or Hamachi find each other the same way, or join by IP. When everyone is in, the host presses Start Game and all players load the same match: the host's PC runs the game, the others see it live and control their own hero, units and town.
  - 🌍 **Over the internet:** hosting asks your router to open the game port (UPnP) and shows the address internet players can join. If the router refuses, use a relay: someone with a reachable PC runs `Godot --headless --path game -- --relay` (UDP port 27462); the host types the relay's address and presses **Host via relay**, and the others join with the room code it shows, as CODE@relay-address.
  - 🔁 **Dropped out?** Join the same game again with the same name to rejoin. If the host drops out mid-match, the player with the lowest id takes over (units keep their orders, bots their attack waves) and the others reconnect to them.
- **Edit Empire** opens your Home City in 3D: cards and decks, customizations, explorer upgrades, and **Walk** to explore the city as your explorer.
- **Custom Faction** makes nations of your own: a name, a flag (any PNG, JPG or WebP, or a blend of the two nations' flags) and two nations. The faction gets both nations' units, buildings and tech trees and one Home City with both card trees merged, every card once; buildings both nations have are built with one nation's look or the other's at random. The first nation leads: its starting units, Home City scene and explorer, and its version of units both nations share. Custom factions appear in the lobby (for bots too) and in Edit Empire, and LAN players see each other's. *The Golden Compass* (Russians + Ottomans) is there from the start.
- **Options** has volumes, display, anti-aliasing, mouse sensitivity, day and night, weather, **Original map lighting**, the **Simulation rate** (60 Hz, or 30 Hz for faster big battles) and every key binding.
- In a match, **F10** or the **Menu** button opens the game menu, with **Resign** in skirmishes and **Game Summary** once the game is decided.

**Winning:** in a skirmish a player is out once their army, villagers, wagons, Town Centers and every building that trains units are gone (houses, walls and unfinished foundations don't count); whatever they have left then falls. The last team standing wins. A bot resigns once it has no Town Center, no wagon to build one and only a handful of soldiers. When a player has no Town Center and 12 or fewer units and buildings left, their enemies see those stragglers as pulsing rings on the minimap. In the Industrial Age, a team that holds more than half of all Trading Post sites (trade routes and native villages) can research **Trade Monopoly** at a Trading Post (500 food, wood and coin): if they still hold more than half when its 5-minute countdown ends, they win. The countdown shows under the resource bar in every view. When the game is decided, the victory or defeat screen shows the reason, the game length and your Home City experience, with tabs of statistics for every player: **Score**, **Military** (units killed and lost, buildings razed and lost, largest army), **Economy** (resources collected, settlers and units trained, buildings built), **Technology** (ages and when they were reached, techs, shipments) and a **Timeline** of everyone's score. The original end-of-game music plays (Niceterium for a win, Gelu Austrinum for a win by revolution or Trade Monopoly, Ludus Perditus for a defeat). Campaign scenarios are won and lost by their own objectives and show the same screen.

The lobby also has **Fog of war** and **Allow cheats** boxes. Every match starts with random weather that keeps changing (clear, cloudy, rain, snow on winter maps), and days pass with sunrise, dusk and night. Mist only rolls in with rain or snow and on some nights; sunny days and sunsets stay clear.

## 🎮 Controls

All keys can be changed under **Options › Controls**.

<table>
<tr><th>🧍 Hero (1st / 3rd person)</th><th>🗺️ RTS view</th></tr>
<tr valign="top"><td>

| Key | Action |
|---|---|
| **WASD** / **Shift** | Move / run |
| **Mouse** | Look |
| **Left-click** | Attack (hold at your unfinished or damaged building: build or repair it); aiming at an enemy building shows its health above the crosshair |
| **Right-click** (hold) | Aim |
| **1** / **2** | Musket / sword |
| **V** | 1st ↔ 3rd person |
| **C** | Swap shoulder |
| **Wheel** | Camera distance |
| **[ ]** | First-person FOV |
| **B** | Build menu |
| **H** | Home City shipments |
| **T** (hold) | Throw torches at a building |
| **G** | Board a ship / go ashore |
| **F** | Climb onto your wall post, or man your watchtower (Outpost, War Hut, Castle: you become the tower and fire its guns); press again to climb down or leave. **G** does it too |
| **3**–**8** | Hero powers (Sharpshooter, Spyglass, War Chief powers...), shown under the hero card |
| **Esc** | Free the mouse |

</td><td>

| Key | Action |
|---|---|
| **Tab** | RTS view ↔ hero |
| **Drag / click** | Select (**Shift** adds) |
| **Right-click** | Move · attack an enemy · follow a friend · build or repair your building · with a building selected: set its gather point |
| **Shift** + right-click | Queue another waypoint: the units walk the points in order |
| **Click** / **Shift**-click a unit button | Train one / train a batch of 5 at once |
| **Cancel** / **Stop all** button | Take the last entry off the queue / empty the whole queue of units and upgrades; costs are refunded |
| **WASD** / screen edges | Pan |
| **Q / E** or middle-drag | Rotate |
| **Wheel** | Zoom |
| **Space** | Jump to the hero |
| **Click** a tree, bush, mine or animal (alive or slain) | See what is left on it |
| **Delete** | Destroy your selected building |
| **B** | Build menu |
| **H** | Home City shipments |

</td></tr>
</table>

| ⛵ Aboard a ship | 🗣️ Squad orders (1st / 3rd person) | 🏛️ Home City walk | 🎵 Other |
|---|---|---|---|
| **W / S** sail and slow down | **Q** (hold) order wheel | **Walk** button to start | **Enter** chat |
| **A / D** turn | **F1** Follow Me | **WASD** walk · **Shift** run | **M** music on / off |
| **Left-click** guns on the side you look at | **F2** Return to Formation | **Right-drag** turn the camera | **N** next track |
| **R** broadside | **F3** Stand your Ground | **Wheel** zoom | **F10** game menu |
| **G** go ashore | **F4** Charge · **F5** Return to Work | **Esc** / **Stop walking** | |

Squad orders go to the units you selected in RTS view; with nothing selected, to your units within 30 m, who then stay your squad until you send them back with **F5**. Charge goes for the enemy under your crosshair (or the nearest one). When someone attacks you, your followers fight back on their own and keep fighting until you order **Return to Formation** or **Follow Me**.

<details>
<summary><b>🏗️ Economy, ages and the build menu</b></summary>

<br>

**B** opens the build menu in any view: your nation's buildings with their cost; buildings of a later age show the age they need. Under them, your Explorer's row puts down a torch or a campfire within 14 m of him, to light the ground at night. Buildings can't be placed on a Mill's or Farm's field. Advance to the next age from the Town Center (select it in RTS view and press the Advance button): Colonial Age 800 food, Fortress Age 1200 food and 1000 coin, and so on. Barracks and Musketeers need the Colonial Age. A finished Mill (food) or Plantation (coin) can be worked by settlers forever; the settlers who built it start farming it right away.

**Training:** click a unit button to queue one unit, **Shift**-click to queue a batch of 5 that trains together (in 80 % of five single training times) and comes out at once, side by side. Some units train too: select a Japanese Daimyo or Shogun, a Monk, a War Chief or a Galleon, Fluyt or Asian warship, and its units appear in the panel. A building queues up to 25 units, as far as your resources and houses allow.

**Gathering:** your starting settlers open the crates beside the Town Center first. Every bush, tree, mine, carcass and field has its own free work spots; settlers each take one, spread around a cluster, pick reachable trees at a forest's edge, and move on to the next resource when one is full. A settler who finishes a building walks on to the nearest unfinished one.

**Hunting:** wild animals graze and wander around their spot, keep away from water, and bolt when shot (the rest of the herd runs too). Settlers walk up to about 9 m, raise their musket and shoot (a settler's shot does 12 damage to game, so a guanaco needs two); a wounded animal runs and the settler follows, then butchers the carcass. Your Explorer's and soldiers' shots hurt animals too. Click a slain animal to see the food left, or right-click it to send settlers back to it.

**Repair and garrison:** settlers (right-click) and your Explorer (hold left-click) repair your damaged buildings for free. The Town Center's **Garrison** button (the town bell) sends every villager within 60 m running inside, where nothing can hurt them; **Release** brings them out again, back to the work they were doing. If the Town Center falls, everyone inside comes out. Idle settlers fight back when attacked, and any settler can be ordered to attack.

**Building spots:** buildings sit flush on slopes (the downhill side no longer floats) and can't be placed on or right beside trade routes. Deep water can't be waded; units cross rivers at the shallow fords, and a unit that ends up in deep water or below the ground is put back on dry land. On random maps, native villages, forests, mines and treasures keep their distance from cliffs and from each other as the map scripts ask, and treasures stay clear of every player's starting town.

In RTS view the bottom console shows the minimap (it turns with the camera; click to move the camera; it marks trade routes, Trading Post sites, native villages and treasures you have seen, and a ring flashes where your units or buildings come under attack), population, idle settlers (click to select one), the game clock, the build or train buttons for your selection, your resources and the selected unit or building (the Explorer's abilities sit as buttons under his portrait, with their recharge time).

**Improvements:** select a finished building to see its techs next to what it trains, with AoE3's own icons, costs and descriptions: gathering techs at the Market, Mill and Plantation, Veteran, Guard and Imperial upgrades at the Barracks, Stable and Artillery Foundry, ship techs at the Dock, the Church (Mosque) and Arsenal techs, Imperial techs at the Capitol. Techs of a later age are dimmed with the age they need; upgrades also change the units you already have (and their uniforms). Each nation keeps its own rules from the game data: the British Manor brings a Settler when built, the Ottoman Town Center makes Settlers by itself, Dutch Settlers cost coin and Banks produce coin, Russians train in batches. Buildings have AoE3's build limits (one Church, 20 houses, extra Town Centers from the Fortress Age).

**Home City and shipments:** everything earns experience, as in AoE3: killing enemies, finishing buildings, a slow trickle, treasures and Trading Posts. Each time the XP bar on your nation's flag (middle of the console) fills, a shipment is ready: press **H** or click the flag and pick a card from your deck (Settlers, crates, soldiers, wagons, upgrades); it arrives at your Town Center 40 seconds later, and a TEAM card reaches every ally too. You can send another while one is on its way: they arrive one after another. Shipments on the way are listed in the menu: click one to call it back and get the shipment to spend again. Every card does what its text says. Wagons build their building for free (a Covered Wagon builds a Town Center); if you send one away, right-click its foundation to send it back. After the match, the XP you earned raises your Home City level.

**Home City** (main menu Edit Empire): your nation's Home City in 3D as in the original, with its buildings, lighting and harbour, citizens strolling the streets and, in the native cities, the chief, elders and craftsmen at their work. Right-drag turns, middle-drag or W A S D moves, the wheel zooms; click a building to see its cards. Customize adds the city's decorations and lighting (one per Home City level), Explorer the explorer upgrades (sharing the points with cards; they apply in every match). **Walk** puts your explorer (or War Chief, or monk) in the city: walk its streets and harbour with W A S D, Shift runs, and Walk again or Esc brings the city view back.

**Edit Empire** (the deck builder, from the Home City): choose your nation, colour, explorer name and city name, and build your decks in the original deck builder. The inventory shows your nation's card buildings (New World Trading Company, Military Academy, Cathedral, Manufacturing Plant, Harbor for the Europeans; Chief, War Leader, Shaman, Wise Woman, Messenger for the Sioux; each nation its own) with their card trees by level, or your cards By Age. Your Home City starts with its basic cards; every Home City level you earn in skirmish, multiplayer or campaign games gives one new card: click a glowing card to add it. Click a card you own to put it in your deck, click a deck card to take it out; the deck grows from 20 cards to more at levels 10, 20 and up.

**Revolution, Consulate and Wonders:** a European nation can revolt from its Town Center in the Industrial Age with one of its two leaders (the British with Washington or Louverture, and so on): your Settlers become Colonial Militia, your deck turns into the revolution cards, and the Imperial Age is off the table. Asian nations gather Export while their villagers work and spend it at the Consulate on allied units, armies and improvements; they advance by building a Wonder, which also gives its own power. Native nations dance at their Fire Pit, and many buildings have modes (Shrines, Rice Paddies, Factories, Dojos...).

**Treasures, trade routes and natives:** treasures guarded by bears, wolves, outlaws and pirates lie around the map; defeat the guardians and walk up with your Explorer or a soldier to collect food, wood, coin, XP or new units. On random maps, trade routes cross the land with a Travois that turns into a Stagecoach and later a train; build a Trading Post on a route socket to earn XP or coin each time it passes. Native villages stand on the maps too, with their settlers at work: a Trading Post on their socket lets you train their warriors and research their techs. Sockets and the Silk Road waystations lie beside the road or rails. The Saloon hires outlaws.

</details>

<details>
<summary><b>⛵ Ships and artillery</b></summary>

<br>

Build a Dock on the shore and train ships there. Walk your Explorer up to one of your ships and press **G** to board it, then **W/S** sail and slow down, **A/D** turn, **left-click** fires the guns on the side you look at (side guns only fire to the side, so turn the ship), **R** fires a broadside, **G** goes ashore. Bots on water maps build Docks, fish, and send warships after your ships and coastal buildings.

Artillery unlimbers before it fires and its shells hurt everything around the impact. Smoke, explosions, muzzle flashes, fires and impact sounds are AoE3's own effects, converted by the importer.

</details>

<details>
<summary><b>🧭 A first game on Twin Fords</b></summary>

<br>

The red Musketeers 18 m ahead are training dummies that never fight back and respawn. The three red Musketeers further away attack anything that comes close. If the Explorer drops to 0 HP he is knocked out: the game switches to the RTS view, and a friendly unit next to him revives him (or he gets up after 30 s). You can also ransom him at your Town Center for coin, and he gets up beside it.

**Economy:** your town (Town Center, a Manor, five Settlers) is to the left behind you, with berry bushes, a gold mine and a forest. In RTS view select Settlers and right-click a tree, bush or mine to gather (food, wood and coin show at the top), or use the build buttons under the selection to place a Manor (135 wood, +10 population) or a Town Center; right-click an unfinished building to help build it. Click the Town Center to train Settlers (100 food). In 1st/3rd person press **B** to put a building ghost at your crosshair (B again for the next one), left-click to place it: nearby Settlers come to build it.

**Enemy:** a red AI town lies across the field ahead of you. It gathers, builds, trains Musketeers and attacks your buildings after about four minutes. Build a Barracks (200 wood) to train your own Musketeers (75 food, 25 coin), defend, and right-click its buildings to burn them down. You win when it has no army, Settlers, Town Center or other building that trains units left, or when it resigns (it gives up once its Town Center is gone and it can't build another), and lose the same way.

</details>

<details>
<summary><b>🕹️ Cheats</b></summary>

<br>

Press **Enter** to chat; with "Allow cheats" ticked in the lobby these cheats work:

| Cheat | Effect |
| --- | --- |
| *medium rare please* | 10,000 food |
| *&lt;censored&gt;* | 10,000 wood |
| *give me liberty or give me coin* | 10,000 coin |
| *nova & orion* | 10,000 XP |
| *a whole lot of love* | 10,000 food, wood, coin and export |
| *speed always wins* | building, training and ages 100x faster (type again to turn off) |
| *nowaybro* | 25 Home City shipments ready to send and the Imperial Age at once |
| *make it day* / *make it sunset* / *make it night* | clear weather at noon, at sunset or at night; the day and the weather then carry on as usual |
| *sudden death* | every hit by a hero or by a bot has a 50% chance to kill or destroy at once (type again to turn off) |
| *x marks the spot* or *no fog* | reveals the map and all enemy units |
| *this is too hard* or *blah blah blah* | immediate victory |

</details>

<details>
<summary><b>🔊 Sound</b></summary>

<br>

AoE3's own gunshots, cannon fire and impacts, sword swings, hits, grunts, death cries and footsteps, timed by the animations, and the units' voice lines when you select them or give orders (also squad orders). The Explorer calls out when he is knocked out and when he gets back up. Re-run the importer once after updating so the sounds are in your cache.

</details>

## 🗺️ World Generator

Make your own maps from two images: `layout.png` (each colour is a terrain texture; some colours also place forests, water, gold mines, berry bushes or player starts) and `heightmap.png` (black low, white high). See [World Generator/README.md](World%20Generator/README.md).

```
python "World Generator/world_generator.py"
python "World Generator/world_generator.py" --example
```

## 🧰 Importer

The importer builds the asset cache the game loads: units, buildings, trees and props, terrain textures, the campaign maps, the random maps, menu and HUD art, fonts, music, sounds and particle effects.

```
pip install pillow numpy
python importer/main.py
```

SciPy (`pip install scipy`) is optional; with it the random maps generate much faster, especially large and 8-player ones.

It writes to Godot's user folder for 3rdAge (`%APPDATA%\Godot\app_userdata\3rdAge\aoe3_cache` on Windows) and logs to `importer/out/import.log`. Re-running skips everything that hasn't changed. After updating 3rdAge, re-run it: a new version may need new data (for example the tech tree in `techs.json`), and only the new parts are converted.

| Option | Effect |
|---|---|
| `--units` | Pick units by their AoE3 name |
| `--maps` | Pick scenarios (default: all campaign scenarios) |
| `--random-maps` | Pick random-map scripts (default: every RM3 map); `--no-random-maps` skips them, `--random-players 2-8` and `--random-seed` change the generated layout |
| `--models legacy` / `--models de` | Unit and building models from the legacy game (default) or from the Definitive Edition; the choice is remembered for later runs |
| `--de-install` | The Definitive Edition folder, if it is not found in your Steam libraries |
| `--no-music` / `--no-sounds` | Leave out the soundtrack or the sound effects and voices |
| `--clean` | Start over |
| `-v` | Show every step |

With `--models de` every unit and building model is taken from the Definitive Edition when it fits the legacy animations: the same skeleton in the same pose, the same size and place, and all its textures present. The rest stays legacy, for example the DE horses and many animals (new skeletons) and a few files in a compression the importer cannot read; `importer/out/import.log` says why for each one ("legacy kept"), and the manifest counts them. Weapons and other props units hold are turned and moved to sit in the hand the way the legacy ones do, since DE re-made some of them turned (the British and French explorer muskets, strelet axes, katanas) or a few centimetres off ("DE placed like legacy" in the log). Rules, maps, animations, sounds and the interface always come from the legacy game.

The cache layout is described in [docs/cache.md](docs/cache.md).

<details>
<summary><b>🔧 The individual tools</b></summary>

<br>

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

</details>

<details>
<summary><b>📦 Building the standalone package</b></summary>

<br>

```
pip install pyinstaller
python tools/package_release.py
```

This exports the game with Godot's Windows preset (install the Godot 4.7.2 export templates first: Editor › Manage Export Templates), packs the importer with its own Python into `3rdAge Importer.exe` (with the compiled Granny helper, so players need no Visual Studio), adds the readme and legal notice, and writes `build/3rdAge-vX.Y.Z-windows.zip`. The package contains no Age of Empires III files.

</details>

## ⚖️ Legal

The full notice is in [legaldisclaimer.txt](legaldisclaimer.txt).

3rdAge was created under Microsoft's "Game Content Usage Rules" using assets from Age of Empires III, and it is not endorsed by or affiliated with Microsoft.

Rules: https://www.xbox.com/en-US/developers/rules

3rdAge is free. It is not sold, has no ads, and accepts no donations.

---

<div align="center">

Made with ❤️ and [Godot](https://godotengine.org) · [MIT License](LICENSE)

</div>
