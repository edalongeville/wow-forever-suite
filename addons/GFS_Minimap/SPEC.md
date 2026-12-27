# GFS Minimap: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

The game cuts long zone names above the minimap (110 units of text, whatever the name) and leaves empty space around the map. This addon rearranges the game's own widgets: same art, still round, nothing added to the map.

## Behaviour

### The bar

- Fixed width (196; wider only when Edit Mode enlarges the map above 100%, to stay as wide as the ring and the column) and always two lines high, text centred.
- **Region and place** ("Hautes-terres Arathies" / "Refuge de l'Ornière"): region in white, place below it in the game's territory colour (friendly, contested, hostile...) and larger: 14 pixels against 10.
- **Place too long for one line**: it takes both lines, in 12 pixels to stay inside the bar; the region is left to the tooltip.
- **No place inside the region**: the region alone, centred in height, in the territory colour, at the size of a place.
- A region too long for its line, or a place too long for two, ends with "...".
- Names come from the game, in the client's language. Tooltip and click are the game's.

### Around the map

- Tracking on the left of the bar, calendar on its right, level with its top. The add-on counter is under the calendar.
- The day and night disc is on the right of the map's top, slightly over the ring, just under the bar. New mail is on the left, 4 units under the bar (or under the top of the frame with the header underneath).
- **Addons' buttons** are in one column, by name, at the right edge of the frame, under the add-on counter, over the side of the ring: the map stays centred under the bar. The column is never taller than its place, down to the bottom of the frame: at 100%, 8 buttons at full size, up to 13 smaller ones, and beyond that they overlap, each over the next. Only LibDBIcon's buttons (nearly every addon): others stay where their addon puts them. A button in the column cannot be dragged.
- The map has the same size and place whether it rotates or not. The game's north pointer, which sticks out of the ring, is replaced:
  - fixed map: nothing, north is always up;
  - Edit Mode's **rotating minimap**: a bronze marker with an N, on the ring and pointing inwards, that turns (the letter with it) with the map to show north. When north is at the bottom, the clock covers its base, not its tip.
- The map's size is Edit Mode's.
- The clock is on a plate across the bottom of the ring, in 14 pixels, wider for a 12-hour time. The coordinates are on its right, level with it. Click and alarm are the game's.
- The frame (what Edit Mode shows and snaps) is trimmed to the bar with its side buttons, the ring, the column and the coordinates.
- With Edit Mode's **header underneath**, the bar goes under the clock and the coordinates with its side buttons; the add-on counter is then above them, and the disc and new mail are at the top of the frame.

### The group finder's eye

It must be fully visible while the player is queued:

- By default it is at the bottom left of the map, centred on the ring's outer edge: 11 units further out than the game puts it. A place chosen in Edit Mode is kept, and its size is Edit Mode's. The addon never resizes, hides or reparents it.
- It is drawn above the minimap's frame (its strata is higher), whatever is next to it.
- At its default size, nothing the addon moves overlaps that place, at any map size (50 to 200%), header above or underneath. On a small map the clock moves right to leave it room. The specs check it.

## Options

A page in the game's Settings panel (Options → AddOns → GFS Minimap), also opened by `/gfsminimap` and by the addon's entry in the game's add-on menu by the minimap (not in combat: the game blocks it). It starts with the suite's header (CHARTER.md §3). Then:

| Setting | Default | Saved |
|---|---|---|
| Trim the empty space around the minimap | on | `GFS_MinimapDB.tight`, account-wide |
| Show the player's coordinates | the game's | the game's `minimapShowPlayerCoords` |

A note says the rest (size, rotation, icons, header underneath, the eye) is in Edit Mode: Edit Mode saves those itself, and changing them from an addon would taint it.

## Commands

- `/gfsminimap`: opens the options.
- `/gfsminimap help` (or anything else): shows the help.

## Not in this addon

Square map, extra zoom, skins, hiding addons' buttons in a menu. Points of interest belong to GFS Map.

## Strings

English and French, in `GFS_Minimap/Locales.lua`.

## Implementation notes

- `Geometry.lua`: every position, as plain numbers. `ZoneText.lua`: the two lines. `Layout.lua`: moves the game's widgets. `Buttons.lua`: the column of addons' buttons. `Options.lua`, `Core.lua`, `Locales.lua`, `Util.lua`: as in the template.
- Measures come from the client's UI source (1.60.1, `Blizzard_Minimap/Camelot`), except the round frame's: its art has a transparent border, so they are measured on a screenshot and the map is placed by its centre.
- The game places its widgets again on Edit Mode changes: the addon follows with `hooksecurefunc` on `SetHeaderUnderneath` and `Layout`. The eye is placed with its `…Base` methods, the plain ones: its `SetPoint` is Edit Mode's. The addon writes no field on `MinimapCluster` and never calls its `Layout`, which would taint Edit Mode.
- The game itself rotates `MinimapCompassTexture`: the marker is our picture (`Media/north.tga`, drawn by `tools/make_north.py`) in that texture, so it needs no `OnUpdate` and works where the player's facing is unknown.
- An action bar snapped to the minimap makes its frame protected: a resize in combat waits for the end of combat.
