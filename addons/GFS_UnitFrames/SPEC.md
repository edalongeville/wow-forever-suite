# GFS UnitFrames: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

It lets a player heal and dispel by clicking the game's own unit frames: the player's frame and the four party frames with portraits. The frames keep the game's look, position (Edit Mode) and behaviour; the addon only puts buttons over them.

## Behaviour

### Bars
- One button covers the health and mana bars. Left, right and middle clicks each cast the spell chosen in the options on that frame's unit, on release.
- A click with no spell does what the game does: left targets, right opens the unit's menu, middle does nothing. This is the case of all three when the addon is installed.
- A spell is cast at the highest rank known, or at an exact rank when one was picked.

### Portrait
Unchanged: every click outside the bars and the badge is the game's.

### Badge
- A small round button on the portrait's top left corner. It is always there, for a character that knows a dispel; hidden for the others.
- When its unit has a debuff the player can remove, the symbol of the debuff's type (magic, curse, disease, poison) and a halo of its colour show in it. A type without a symbol of its own shows the halo alone.
- A click casts the class's dispel on the unit:

| Class | Left click | Right click |
|---|---|---|
| Paladin | Cleanse, else Purify | menu |
| Mage | Remove Lesser Curse | menu |
| Priest | Dispel Magic | Abolish Disease, else Cure Disease |
| Druid | Remove Curse | Abolish Poison, else Cure Poison |
| Shaman | Cure Poison | Cure Disease |

- Its tooltip says what each click casts.

### Combat
The game lets no addon create or change a secure button in combat, nor know which debuffs a unit has. So:
- a change of spell, or a party frame that appears for the first time, waits for the end of combat;
- the spell is never picked from the debuff: a class with two dispels has one per click;
- the symbol is drawn by the game's aura container, which tells the addon nothing.

## Not included
- Raid frames and raid-style party frames: they have no portrait, and the game's click casting already works on them.
- Target, focus and pet frames.
- The warlock's Devour Magic (a pet spell) and the shaman's cleansing totems (not cast on a unit).
- Automatic choice of a spell, a rank or a target (charter §1).

## Options

A page in the game's Settings panel (Options → AddOns → GFS UnitFrames), also opened by `/gfsunitframes` and by the addon's entry in the game's add-on menu by the minimap. It starts with the suite's header (CHARTER.md §3): **GFS UnitFrames <version>**, a separator, what the addon does, a separator. Then **Clicks on the bars**: one menu per click (left, right, middle), with the game's own action first, then the spells of the spellbook that can be cast on an ally. A spell with several ranks opens a list: highest rank, then each rank.

Saved per character in `GFS_UnitFramesCharDB.spells`, by click: `{ id = spellID, rank = true for an exact rank }`. The page does not open in combat.

## Commands

- `/gfsunitframes`: opens the options.
- `/gfsunitframes help` (or anything else): shows the help.

## Strings

English and French, in `GFS_UnitFrames/Locales.lua`. Spell names and ranks come from the game.

## Implementation notes

- `Spells.lua`: the spellbook's helpful spells, the dispels by class.
- `Frames.lua`: the buttons over the bars, and when to create and update them. The buttons are children of the game's frames and read their unit from them (`useparent-unit`), so they show, hide and change unit with them, in combat too. Nothing is written on the game's frames.
- `Badge.lua`: the badge. Its button is above the symbol so that it gets the clicks. The symbol is an aura slot of the game's `CustomAuraContainerTemplate` with the filter `HARMFUL|RAID` (debuffs the player can dispel): the game decides, which leaves room for Forever's new types (banes).
- `Options.lua`: the settings page. `Core.lua`: events, saved variables, slash command. `Util.lua`: `ns.Try`, `ns.Plain`, `ns.Print`. `Locales.lua`: strings.
