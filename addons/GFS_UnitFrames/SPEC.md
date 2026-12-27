# GFS UnitFrames: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

It lets a player heal and dispel by clicking the game's own unit frames: the player's frame and the four party frames with portraits. The frames keep the game's look, position (Edit Mode) and behaviour; the addon only puts buttons over them.

## Behaviour

### Bars
- One button covers the name's box and the health and mana bars. Left, right and middle clicks each cast the spell chosen in the options on that frame's unit, on release.
- A click with no spell does what the game does: left targets, right opens the unit's menu, middle does nothing. This is the case of all three when the addon is installed.
- A spell is cast at the highest rank known, or at an exact rank when one was picked.

### Portrait
Unchanged: every click outside the name, the bars and the round buttons is the game's.

### Dispel button
- A round button on the bottom right corner of the frame, by the mana bar. It is always there for a character that knows a dispel, hidden for the others.
- It shows the icon of the left click's spell, in grey. When its unit has a debuff the player can remove, it shows in colour the spell that removes it: the left click's or the right click's. With debuffs for both, the left one first.
- A click casts the class's dispel on the unit:

| Class | Left click | Right click |
|---|---|---|
| Paladin | Cleanse, else Purify | menu |
| Mage | Remove Lesser Curse | menu |
| Priest | Dispel Magic | Abolish Disease, else Cure Disease |
| Druid | Remove Curse | Abolish Poison, else Cure Poison |
| Shaman | Cure Poison | Cure Disease |

- Its tooltip says what each click casts.

### Gear
On the player's frame only, on the frame's top right corner, by the name: a bare yellow gear, without ring or background. It opens the settings page (not in combat: the game blocks it, a chat message says so).

### Player's name
Centred vertically in its box; the game writes it 1.5 units too low.

### Blessing slot
For a paladin who knows a blessing, a round slot on the portrait's ring: right of the level on the player's frame, bottom right on the party's.
- Right click opens the choice: none, or one of the known lasting blessings (Might, Wisdom, Kings: the others are gone from Forever or last seconds). Left click opens it too while none is chosen.
- With a blessing chosen, the slot is **red while the unit does not have it**, and shows its icon when it does, whoever cast it, at any rank, greater version included. It works in combat.
- Left click casts it on the unit, at the highest rank known.
- The choice is saved by player name. Someone never chosen for gets the last blessing chosen for their class.

### Combat
The game lets no addon create or change a secure button in combat, nor know which debuffs a unit has. So:
- a change of spell or blessing, or a party frame that appears for the first time, waits for the end of combat;
- the spell is never picked from the debuff: a class with two dispels has one per click;
- the coloured dispel icon is drawn over the grey one by the game's aura container, which tells the addon nothing;
- the blessing slot is always red underneath, and the same kind of container draws the blessing's icon over it.

## Not included
- Raid frames and raid-style party frames: they have no portrait, and the game's click casting already works on them.
- Target, focus and pet frames.
- The warlock's Devour Magic (a pet spell) and the shaman's cleansing totems (not cast on a unit).
- Automatic choice of a spell, a rank or a target (charter §1).

## Options

A page in the game's Settings panel (Options → AddOns → GFS UnitFrames), also opened by `/gfsunitframes` and by the addon's entry in the game's add-on menu by the minimap. It starts with the suite's header (CHARTER.md §3): **GFS UnitFrames <version>**, a separator, what the addon does, a separator. Then **Clicks on the name and the bars**: one menu per click (left, wheel, right), with the game's own action first, then the spells of the spellbook that can be cast on an ally: helpful, with a range, and those that heal an ally or hurt an enemy (Holy Shock, Penance). Spells for oneself (auras, seals, shields) are left out, and so are the blessings of the blessing slot. A spell with several ranks opens a list: highest rank, then each rank.

Saved per character in `GFS_UnitFramesCharDB.spells`, by click: `{ id = spellID, rank = true for an exact rank }`. The blessings are in `GFS_UnitFramesCharDB.blessings`: `players` by name (`false` for none), `classes` for the last choice of each class. The page does not open in combat.

## Commands

- `/gfsunitframes`: opens the options.
- `/gfsunitframes help` (or anything else): shows the help.

## Strings

English and French, in `GFS_UnitFrames/Locales.lua`. Spell names and ranks come from the game.

## Implementation notes

- `Spells.lua`: the spellbook's helpful spells, the dispels by class.
- `Frames.lua`: the buttons over the bars, and when to create and update them. The buttons are children of the game's frames and read their unit from them (`useparent-unit`), so they show, hide and change unit with them, in combat too. Nothing is written on the game's frames.
- `Badge.lua`: the dispel button, above its icons so that it gets the clicks. Each click's coloured icon is a texture in an aura slot of the game's `CustomAuraContainerTemplate`, with the filter `HARMFUL|RAID` (debuffs the player can dispel): the game decides, which leaves room for Forever's new types (banes). A class with two dispels names the right click's types (`Spells.RIGHT_TYPES`); the left click has the rest.
- `Round.lua`: the round icon, ring and disc.
- `Menus.lua`: the spell choices, used by the settings page, and the gear. `Blessings.lua`: the slot; `Blessings.LIST` has every rank's spell ID, since the game's container filters buffs by ID. `PlayerName.lua`: the name's place, set again after the game's own `PlayerFrame_UpdatePlayerNameTextAnchor`.
- `Options.lua`: the settings page. `Core.lua`: events, saved variables, slash command. `Util.lua`: `ns.Try`, `ns.Plain`, `ns.Print`. `Locales.lua`: strings.
