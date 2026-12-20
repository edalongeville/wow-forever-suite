# GFS __NAME__: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

TODO: what the addon does, for whom, in two or three sentences.

## Behaviour

TODO: what the player sees and does, case by case. Say what the addon does not do when the charter rules it out (no automation, no spoilers).

## Options

TODO, or "None." Saved in `__ADDON__DB` (account-wide).

## Commands

- `/gfs__LOWER__`: shows the help.

## Strings

English and French, in `__ADDON__/Locales.lua`.

## Implementation notes

- `Locales.lua`: strings.
- `Util.lua`: `ns.Try` (game APIs Forever may block or lack), `ns.Plain` (secret values), `ns.Print`.
- `Core.lua`: events, saved variables, slash command.
