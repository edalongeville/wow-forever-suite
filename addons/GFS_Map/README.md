# GFS Map

Part of [Garzak's Forever Suite](../../README.md). Shows points of interest on the world map, the continent maps and the minimap, in layers that can each be turned on or off. The layers show every boat, zeppelin, skycutter and portal, with where each one goes, and the flight masters; mount vendors and recipe vendors are planned. Place names come from the game, so they show in your client's language; the addon's own text is in English and French.

No timers and no live transport positions, on purpose: just the stops and their destinations.

Standalone: no dependency (the map libraries are included).

## Features

- An icon on every stop: a compass ring in the faction's colour (blue Alliance, red Horde, yellow both) with a simple drawing of the transport
- Tooltip: the place, every destination ("Boat to Auberdine") with its zone, and the next stop on the Auberdine / Menethil Harbor / Southshore circuit
- On the world map, each region's level range beside its name under the mouse, WoW: Forever's new regions included
- Your own notes, saved per character: Alt+click on a regional map to add one, right-click it to rename or delete it
- Buttons on the world map to hide or show the travels, your notes and the flight masters there
- Only your faction's and neutral routes by default; the other faction's and the Skyborne-only routes on request

See [SPEC.md](SPEC.md) for the exact rules.

## Settings

Options → AddOns → GFS Map, `/gfsmap`, or the game's add-on menu by the minimap: markers size and opacity, which kinds of map show them (continent, regional; never the world map), which factions (per character: by default yours and neutral), and the minimap markers with their own size and opacity.

## Commands

| Command | |
| --- | --- |
| `/gfsmap` | settings |
| `/gfsmap transports` | transports on or off |
| `/gfsmap transports skyborne` | Skyborne-only routes on every character |
| `/gfsmap transports boat` (`zeppelin`, `skycutter`, `portal`) | show or hide that kind |
| `/gfsmap reset` | default settings |

## Credits

Map pins by [HereBeDragons](https://github.com/Nevcairiel/HereBeDragons) (Nevcairiel, BSD), with LibStub and CallbackHandler-1.0 (Ace3 team).
