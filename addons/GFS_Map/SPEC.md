# GFS Map: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite ([charter](../../CHARTER.md)).

## Purpose

Points of interest on the world map, the continent maps and the minimap, grouped in **layers**. The first layer is transports: every boat, zeppelin, skycutter and portal stop of WoW: Forever (not the Deeprun Tram), and where each one goes. The second is flight masters. Planned layers: mount vendors, recipe vendors.

No timetable, no timer, no live position of the transports: only where the stops are and their destinations.

## Layers

A layer is one kind of point (transports, flight masters…). Every layer has the same base behaviour, described here; each layer's own rules are in its section below.

### Icons

- One icon per point: the game's compass ring in the faction's colour, its inside a disc in the faction's colour (blue Alliance, red Horde, yellow both factions). When the layer gives art for the point, the disc is darker (35% brightness) and the art sits on it, 40% of the icon, so a band of the darker disc separates it from the ring.
- Size and opacity from the settings: on the maps 28 pixels and 75% by default, on the minimap 30 pixels and 75%.
- On the world map frame, shown on the point's own map and every map above it, by kind of map shown: regional maps (zones, cities, dungeons; on by default) and continent maps (on). Never on the world map of Azeroth. The kind is checked again each time the map shown changes.
- On the minimap (on by default), in the point's zone and its parent zone. Icons out of the minimap's range are not shown (no floating on the edge).

### Overlapping icons

Icons of one layer that would overlap where they are drawn show as one icon. On the world map this is measured on screen at the current zoom: zoomed out, Auberdine's three docks are one icon; zoomed in far enough for their icons to sit apart (more than 1.1 icon widths between centres), they are three again. The grouping is worked out again when the map shown, its zoom or its size changes. On the minimap, it is measured in yards against what an icon covers at the minimap's zoom, worked out again when the minimap zooms. When the map can't be measured (it was never opened), every point keeps its own icon until it is.

Each point joins the first group whose first point it overlaps, in data order. A merged icon sits at its first point, coloured for both factions when its points are not all of one faction. Its tooltip lists every point's lines: the title once when they all have the same title, each title before its lines otherwise. When the game gives no position for a point, it overlaps points of the same zone map less than 3% away.

### Who sees what

- A disabled layer shows nothing.
- Only the factions ticked for this character: by default its own faction and neutral (all three for a character with no faction). The choice is saved per character.
- Then the layer's own filters.

### Buttons on the world map

Three round buttons in the top left corner of the world map, one under the other, below the game's map pin button, in a column shared with the suite's other addons (`Shared/MapBar.lua`: travels, notes, flight masters, then the quests of GFS Quests; no hole when one is missing), in the style of the minimap's buttons. Each hides or shows one kind of marker on the world map frame: a gold anchor (`Media/anchor.tga`) the travels (ships, zeppelins, portals), the notes' gold bubble the personal notes, the game's flight master icon the flight masters. The minimap keeps its own setting. A button's icon is greyed while its markers are hidden. The choices are saved for the account; both the travels and the notes are hidden for a player who had hidden the markers with the single button of version 1.3. The buttons are only there on maps that can have markers: not on the world map of Azeroth, nor on a kind of map unticked in the settings. The travels' and the flight masters' also go when their layer is off; the notes' stays and turns the layer on again. Tooltip: what a click does, large and yellow, then `GFS Map`, small and white.

### Tooltip

Short on purpose: the layer's title for the point, then the layer's own lines (for a merged icon, see above). No faction line (the icon's colour says it), no zone or coordinates, no click action.

### Settings

Set on one page of the game's Settings panel (Options → AddOns → GFS Map), opened by `/gfsmap` and by the game's add-on menu by the minimap (the `.toc`'s `AddonCompartmentFunc`), not in combat: the game blocks it, a chat message says so. The page opens with the suite's header (CHARTER.md §3: name and version, separator, what the addon does, separator), then:

| Setting | Default | Saved |
| --- | --- | --- |
| Markers size | 28 px (12–48) | account |
| Markers opacity | 75% (10–100%, steps of 5) | account |
| Show on continent maps | on | account |
| Show on regional maps | on | account |
| Markers on the minimap | on | account |
| Minimap markers size | 30 px (12–48) | account |
| Minimap markers opacity | 75% | account |
| Markers frame (bottom of the page): factions shown (Alliance, Horde, Neutral) | the character's faction and neutral | character |
| Markers frame, under Data: Ships (the transports layer: boats, zeppelins, skycutters, portals) | on | account |
| Markers frame, under Data: Flight masters | on | account |

Every change shows on the maps at once.

Saved as `GFS_MapDB.settings` = `{ map = { size, alpha, continent, zone, shown }, minimap = { enabled, size, alpha }, layers = { [layer id] = { enabled, <layer's own> } } }` and `GFS_MapCharDB.factions` = `{ A, H, N }`. Missing, invalid or out-of-range values are replaced by their defaults at login; settings from the test builds (`scale`, `map.world`, per-layer `minimap`, `continent`, `otherFaction`) are dropped. Settings of a layer that no longer exists are kept, unused.

### Commands

| Command | |
| --- | --- |
| `/gfsmap` | the settings page |
| `/gfsmap <layer>` | that layer on or off |
| `/gfsmap <layer> <word>` | the layer's own commands; an unknown word prints the layer's help |
| `/gfsmap reset` | default settings, the account's and this character's |
| `/gfsmap <anything else>` | help, listing the layers |

## Layer: transports

Id `transports`. Points: `Data/Transports.lua`.

- One point per stop. A stop with several routes leaving from the same spot (a zeppelin tower) is one point listing every destination.
- Art: a white drawing per kind (boat: anchor; zeppelin: blimp with a propeller; skycutter: boat on a cloud; portal: four-armed spiral), drawn for this addon (`Media/<kind>.tga`, made by `tools/icons/make_icons.py`, candidates in `tools/icons/`).
- Own filters: each kind (boat, zeppelin, skycutter, portal) can be hidden. Skyborne-only stops (the Skyborne portal in the Violet Citadel) show only on Skyborne characters, or on every character when `skyborneAll` is on.
- Title: the place, from the game (`C_Map.GetAreaInfo`), so in the client's language; "X zeppelin tower" for a tower.
- Own tooltip lines: "Skyborne only" when it applies; one line per destination ("Boat to <place>", the destination's zone on the right); for the circuit boat (Auberdine, Menethil Harbor, Southshore) "After <destination>: <the stop after>", naming the destination so it is not read as the next stop.
- Own settings: `skyborneAll` (off), `kinds` (all on).
- Own commands: `/gfsmap transports skyborne`, `/gfsmap transports boat|zeppelin|skycutter|portal`.

### Data

Each stop: zone map ID, position in percent, kind, faction, the place's AreaTable ID with an English fallback name, the destinations. Positions of the routes the original game had agree between independent public sources and the game's own transport paths; routes new in WoW: Forever (`new = true`, not shown in game: it only marks the positions to check) are checked in game, and a PR changing one says how.

To check in game: stand on the dock and compare with `/run local m=C_Map.GetBestMapForUnit("player") local p=C_Map.GetPlayerMapPosition(m,"player") print(m, p.x*100, p.y*100)`.

## Layer: flight masters

Id `flights`. No data file: `C_TaxiMap.GetTaxiNodesForMap` on every zone of Azeroth (and the zones transports stop in) gives each flight master's position, name, faction and whether the character has discovered it. Read at login, and again on `TAXI_NODE_STATUS_CHANGED` and `TAXIMAP_OPENED`. A node listed by several maps is kept once, on the map at its position.

- On the world map only, never on the minimap: the game already shows them there.
- Drawn under the other layers' icons (the game's flight point frame level).
- Shown discovered or not, for the factions ticked (faction of the node: Alliance, Horde, neutral).
- Icon: the game's own flight point icon alone (the node's `atlasName`, so it follows the faction and discovered state), without ring, disc or outline, at half the marker size; the minimap flight master icon if the client has no such atlas.
- Tooltip: the game's node name, `Flight master`, then `Not discovered yet` when it isn't.
- Command: `/gfsmap flights` (show or hide).

Not verified in game on the Forever client: that the game lists the nodes of zone maps away from a flight master.

## Layer: personal notes

Called notes in game, `markers` in the code and the saved data. Id `markers`. The character's own points, saved in `GFS_MapCharDB.markers` = `{ { map, x, y, side = "N", name }, ... }` (written by the game at logout or `/reload`).

- Add: Alt+left click on a regional map (not a continent or the world map: such a point would have no minimap position), then type a name in the game's popup (60 letters; `Note` when empty). Also works while the map button hides the notes: adding one shows them again (cancelling does not). Not offered while regional maps are unticked.
- Hint: `Alt+click: add a note`, in the map's bottom right corner, left of the game's button that opens the quest log, on the maps where adding works.
- Icon: a gold speech bubble with three dots and a dark outline (`Media/bubble.tga`, made by `tools/make_bubble.py`; the game's own bubble is 16 pixels wide and blurs when enlarged), without ring or disc, at 85% of the marker size. On continent maps, a small gold dot with a black outline instead (`Media/dot.tga`), at 40%. Never merged with another icon.
- Tooltip: the name, then `Right-click to edit`.
- Right-click (on the map or the minimap): a popup to rename it, with a Delete button that asks for confirmation.
- Shown to any faction choice; hidden by `/gfsmap markers` (adding one shows them again). `/gfsmap reset` keeps the notes.

## Region levels

Not a layer: no marker, no setting. Where the game shows a region's name at the top of the world map (the mouse over a region, mostly on the continent maps), its level range follows on the right, `(36-44)`, in the same font.

- Coloured for the character as the game colours such ranges: yellow inside the range, else the quest colour of its nearest end (two levels off the top once outgrown).
- Nothing beside cities, Moonglade, places inside a region, or any other text the game shows there.
- The game's label has a place for these ranges but no numbers on Forever (`C_Map.GetMapLevels` answers 0). Should it get them, its text no longer is the bare name and ours stays away.
- Our own text beside the game's (`ZoneLevels.lua`): the game's label is read and post-hooked, never written.

Data: `Data/ZoneLevels.lua`, by map ID. Blizzard publishes no list. The ranges are our choice, by comparing what several public Forever guides report with the levels of Forever's quests in each region, not Classic's list:

| New region | Range | Why |
| --- | --- | --- |
| Zephras Isle | 1-12 | Blizzard's own range |
| Riverglades | 36-44 | reported exploration levels of the Forever client; Blizzard says "mid-30s to mid-40s"; most quests 38 to 44 |
| Shen'dralas | 38-45 | its quests; no range in the client |
| Mount Hyjal | 55-60 | the game's Group Finder, as reported; its quests agree |

## Adding a layer

1. `Data/<Name>.lua`: the points in `ns.DATA.<id>`. Every point has `map`, `x`, `y` (percent) and `side`. Our own data only (see `CLAUDE.md`), or read from the game at run time.
2. `Layers/<Name>.lua`: the layer table (see the comment at the top of `Layers.lua`), then `ns.RegisterLayer(layer)`.
3. Both files in `GFS_Map.toc`, data before layer, before `Pins.lua`.
4. Its label (and help, if it has commands) in `Locales.lua`, English and French.
5. Specs in `spec/<name>_spec.lua`, and a section in this file.

## Implementation notes

| File | Job |
| --- | --- |
| `Locales.lua` | English and French strings |
| `Util.lua` | `ns.Try` (calls a game function that may be blocked), `ns.Print` |
| `Layers.lua` | the layer registry, shared visibility rules, grouping overlapping points, the tooltip, place and map names (no frames: tested in `spec/`) |
| `Data/<Name>.lua` | a layer's points |
| `Layers/<Name>.lua` | a layer's own filters, art, title, tooltip lines, settings and commands |
| `Pins.lua` | the icon frames, measuring overlaps on the world map and minimap, HereBeDragons-Pins placement, tooltip display |
| `ZoneLevels.lua` | the region's level range beside its name (`Data/ZoneLevels.lua`) |
| `MapButton.lua` | the three buttons on the world map |
| `Shared/MapBar.lua` | the column of buttons, the same file in every addon that uses it (source: `shared/` at the root) |
| `MarkerEditor.lua` | adding, renaming and deleting personal notes, and the hint |
| `Options.lua` | the settings page |
| `Core.lua` | settings, the player's faction and race, events, `/gfsmap`, the add-on menu entry |
| `Media/` | `anchor.tga`, the travels button's icon (`tools/icons/make_icons.py`); `bubble.tga`, the personal notes' icon, on their button too (`tools/make_bubble.py`); `disc.tga`, the white disc tinted in the faction's colour (`tools/make_disc.py`); `<kind>.tga`, the transport drawings (`tools/icons/make_icons.py`); 64×64 TGA |
| `Libs/` | LibStub, CallbackHandler-1.0, HereBeDragons-2.0 and -Pins-2.0, vendored (see `Libs/README.md`) |

Standalone: no other addon needed.
