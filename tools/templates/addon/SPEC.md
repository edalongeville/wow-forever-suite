# GFS __NAME__: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

TODO: what the addon does, for whom, in two or three sentences.

## Behaviour

TODO: what the player sees and does, case by case. Say what the addon does not do when the charter rules it out (no automation, no spoilers).

## Options

A page in the game's Settings panel (Options → AddOns → GFS __NAME__), also opened by `/gfs__LOWER__` and by the addon's entry in the game's add-on menu by the minimap (not in combat: the game blocks it). It starts with the suite's header (CHARTER.md §3): **GFS __NAME__ <version>**, a separator, what the addon does, a separator. Then:

TODO: the settings, or "None yet." Saved in `__ADDON__DB` (account-wide).

## Commands

- `/gfs__LOWER__`: opens the options.
- `/gfs__LOWER__ help` (or anything else): shows the help.

## Strings

English and French, in `__ADDON__/Locales.lua`.

## Implementation notes

- `Locales.lua`: strings.
- `Util.lua`: `ns.TITLE`, `ns.Try` (game APIs Forever may block or lack), `ns.Plain` (secret values), `ns.Print`.
- `Options.lua`: the settings page and its header.
- `Core.lua`: events, saved variables, slash command.
