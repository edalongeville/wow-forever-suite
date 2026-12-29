# GFS UnitFrames: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

It lets a player of any class cast on allies, dispel, and keep the group's buffs up from the game's own unit frames: the player's frame, the four party frames with portraits, and the focus frame when the focus is an ally. The frames keep the game's look, position (Edit Mode) and behaviour; the addon puts buttons over them, and enlarges the party's.

## Behaviour

### Bars
- One button covers the name's box and the health and mana bars. Left, right and middle clicks each cast the spell chosen in the options on that frame's unit, on release.
- A click with no spell does what the game does: left targets, right opens the unit's menu, middle does nothing. The menu is opened by the game's own frame, to which the click is handed: opened by the addon's button, its submenus raised an error in a dungeon. This is the case of all three when the addon is installed.
- A spell is cast at the highest rank known, or at an exact rank when one was picked.

### Out of reach, offline
A click on a buff slot or on the oath does nothing but show the game's "Out of range" message when its unit is too far away, in combat too. Without this the game was seen to cast a blessing on the player's target instead.

**The bars and the dispel button are never stopped for range**: a heal held back wrongly can kill. There the game alone decides, and may cast on a friendly target when the unit is out of reach.

**Offline**: no click casts anything on a member the game says is offline, bars and dispel included; it shows the game's "Offline" instead. The game would cast on the player. Where the game does not say, nothing is held back.

### Portrait
Unchanged: every click outside the name, the bars and the round buttons is the game's.

### Dispel button
- A round button slightly over the frame's bottom right corner; on the party's frames, under the debuffs. It is always there for a character that knows a dispel, hidden for the others.
- It shows the icon of the left click's spell, in grey. When its unit has a debuff the player can remove, it shows in colour the spell that removes it: the left click's or the right click's. With debuffs for both, the left one first.
- **It does not light for a member out of range of the dispel**, or offline, in combat too; it lights within a fifth of a second of their coming back in range. A class with two dispels: when neither reaches. The click itself is not held back for range. Where the game does not tell, the button lights.
- A click casts the class's dispel on the unit:

| Class | Left click | Right click |
|---|---|---|
| Paladin | Cleanse, else Purify | menu |
| Mage | Remove Lesser Curse | menu |
| Priest | Dispel Magic | Abolish Disease, else Cure Disease |
| Druid | Remove Curse | Abolish Poison, else Cure Poison |
| Shaman | Cure Poison | Cure Disease |
| Warlock | the felhunter's Devour Magic, while it is out | menu |
| Warrior, hunter, rogue | no dispel for allies: no button | |

- Its tooltip says what each click casts.

### Alert sound
- The game's small bell (`Sound/Spells/ShaysBell.ogg`) rings when the player or a party member gets a debuff the character can dispel. On by default, for a character that knows a dispel.
- In combat the game hides debuffs from addons. It can ring by itself, but only for a unit and a spell ID handed over before (`C_UnitAuras.AddAuraSound`). So the addon learns: each debuff with a type, seen on the group while auras can be read (out of combat, or still there when a fight ends), is remembered for the whole account, whatever the character's class.
- A debuff seen for the first time while auras can be read rings at once. **One never seen before that lands in combat is silent**; the dispel button still lights up. If it is still there at the end of the fight, it rings then and is learned.
- What the character can dispel: the types its spells remove (`ns.CURES`), and the types the game was seen to call removable by it, which covers Forever's new ones.
- It tells that a debuff landed, not that the unit is in range or the dispel ready.
- Sounds are handed over only while no addon restriction is active. Someone who joins in combat is covered once it ends.

### Gear
On the player's frame only, on the frame's top right corner, by the name: a bare yellow gear, without ring or background. It opens the settings page (not in combat: the game blocks it, a chat message says so).

### Player's name
Centred vertically in its box; the game writes it 1.5 units too low.

### Party frames' size
- The health and mana bars of the four party frames are 47 units longer (the health bar goes from 70 to 117), and both 15.3 high (10 and 7 in the game). The frame stays level with the portrait. The name's box grows with them: names show in full; one still too long is written smaller, down to 70 %, then cut.
- **The frame is drawn from the art of the player's own frame**, in the same style and larger: the party's own is small and blurs once stretched. The edges keep their thickness, only the plain parts between them stretch. The portrait and its ring are 40 % larger than the game's (the PvP crest 20 %), as large next to the bars as on the player's frame; the bars go right to make room. The red glow of a member under attack and the debuffs' coloured one follow.
- **Both bars fill their boxes edge to edge**, with the game's classic bar (`UI-StatusBar`) in the colour of the game's art: green, blue, red for rage, yellow for energy, orange for focus, grey health for someone offline. The game's own art has clear edges, which show as a gap once stretched. Another kind of power keeps that art.
- The role icon, the pet and the "not here" icon move accordingly. The frame itself keeps its size for the game: in Edit Mode its box is shorter than what shows.
- **The size of the whole is the game's own setting**: Edit Mode, party frames, Frame Size (100 to 200 %). The buttons, slots and buffs are inside and follow, in combat too. The addon adds no second one, which would fight with it; the settings page tells where it is.
- **More room between the frames**: 25 units more than the game's, for the row under each. Not a setting; in Edit Mode the box is shorter than what shows. When the group changes in combat, the game stacks them closer until the fight ends.
- The longer bars are not a setting. When the group changes in combat, the game lays the frames out again and an addon may not resize them: they have the game's size until the fight ends.

### Party members' buffs
In a row under each party frame, after the buff slots:
- **the player's own**, always shown, without any border, with their time left (a shade and figures) and charges; at most 5;
- **everyone else's**, smaller, after them and a thin gold line, only while the mouse is over the name or the bars, then over the row, to read their tooltips; at most 8. Nothing moves when they show. Over the portrait, nothing happens.
- The buffs that the slots show are left out, whoever cast them.
- The box that the game opens with the buffs when the mouse is over the frame is not shown any more. The player's pet keeps its own.
- The debuffs that the game shows under the frame go to the right of the bars, always shown.
- With the game's party pets shown, the row and the slots go under the pet.
- The player's own buffs and debuffs stay where the game shows them.

### Buff slots
Up to three round slots under the bars, for the buffs the class gives to allies. On the party's frames they come first in the row of buffs. On the player's own frame, a druid, hunter, shaman or warlock has them around the portrait: the game shows a pet, totems or a second bar under the bars.

| Class | Slots | Without a choice |
|---|---|---|
| Paladin | a blessing: Might, Wisdom or Kings | empty |
| Priest | Power Word: Fortitude | everyone |
| | Divine Spirit | everyone but warriors and rogues |
| | Shadow Protection | empty |
| Druid | Mark of the Wild | everyone |
| | Thorns | empty |
| Mage | Arcane Intellect | everyone but warriors and rogues |
| | Amplify or Dampen Magic | empty |
| Warrior | Battle Shout | everyone |
| Hunter | Trueshot Aura | everyone |
| Shaman | Water Breathing or Water Walking | empty |
| Warlock | Unending Breath or Detect Invisibility | empty |
| Rogue | none | |

- A slot shows once the character knows one of its buffs. The known slots fill the places in that order.
- The slot **blinks in red while the unit does not have the buff** it should have, over the grey icon, and shows the buff's icon and its time left when it does, whoever cast it, at any rank, group version included. It works in combat.
- Left click casts the buff on the unit, at the highest rank known. Battle Shout and Trueshot Aura are cast on the player: they cover the group around.
- Nothing blinks for someone offline.
- **The whole slot blinks in red, with a "?"**, where nothing was chosen. Choosing "None" stops it: the slot then stays empty and still. Except for the paladin's blessing: every ally should have one, so "None" brings the "?" back. So does a mana buff's slot on a warrior or a rogue.
- Right click opens the choice: none, or one of the slot's known buffs. Left click opens it too while the slot is empty.
- The choice is saved by player name. Someone never chosen for gets the last buff chosen for their class, else what the table says.

### Focus
While the focus is an ally the player can help (the player included), in combat too:
- its name and bars have the same clicks as the other frames;
- a paladin who knows **Oath of Light** has one round button at the bottom of the portrait, left of the level. It shows the spell's icon in colour while the paladin's own oath is on the focus; else the grey icon blinks in red. Left click casts it, also to refresh it.

No dispel button, buff slot or gear there. On an enemy focus nothing is added: every click is the game's.

### Combat
The game lets no addon create or change a secure button in combat, nor know which debuffs a unit has. So:
- a change of spell or buff, or a party frame that appears for the first time, waits for the end of combat;
- the spell is never picked from the debuff: a class with two dispels has one per click;
- the coloured dispel icon is drawn over the grey one by the game's aura container, which tells the addon nothing;
- a missing buff always blinks underneath, and the same kind of container draws the buff's icon over it.

## Not included
- Raid frames and raid-style party frames: they have no portrait, and the game's click casting already works on them.
- Target and pet frames.
- The shaman's totems and the paladin's auras: they follow their caster, not a unit.
- Casting a buff's group version (Prayer of Fortitude, Greater Blessings...).
- Automatic choice of a spell, a rank or a target (charter §1).

## Options

A page in the game's Settings panel (Options → AddOns → GFS UnitFrames), also opened by `/gfsunitframes` and by the addon's entry in the game's add-on menu by the minimap. It starts with the suite's header (CHARTER.md §3): **GFS UnitFrames <version>**, a separator, what the addon does, a separator. Then **Clicks on the name and the bars**: one menu per click (left, wheel, right), with the game's own action first, then the spells of the spellbook that can be cast on an ally: helpful, with a range, and those that heal an ally or hurt an enemy (Holy Shock, Penance). Left out: spells for oneself (auras, seals, shields), for the player's pet, and those that already have their button, the dispels, the buffs of the slots and the focus's. A spell with several ranks opens a list: highest rank, then each rank.

Then **Party frames' size**: where the game's own setting is. Then **Alert**: a checkbox for the bell, which rings when it is ticked.

Saved for the account in `GFS_UnitFramesDB`: `sound`, and `debuffs`, `{ [spellID] = type }`. Saved per character in `GFS_UnitFramesCharDB.spells`, by click: `{ id = spellID, rank = true for an exact rank }`. The buffs are in `GFS_UnitFramesCharDB.buffs`, by slot: `players` by name (`false` for none), `classes` for the last choice of each class. `GFS_UnitFramesCharDB.cures` has the debuff types the game was seen to call removable. The page does not open in combat.

## Commands

- `/gfsunitframes`: opens the options.
- `/gfsunitframes range`: prints, for each click that casts a spell and is on screen, its unit, its spell, whether it is stopped, and what the game answers for sight and range.
- `/gfsunitframes clicks`: prints the last 12 clicks made in combat on the bars and the dispel buttons: when, on whom, whether the button got it, what covered it, and the error the game answered.
- `/gfsunitframes help` (or anything else): shows the help.

## Strings

English and French, in `GFS_UnitFrames/Locales.lua`. Spell names and ranks come from the game.

## Implementation notes

- `Classes.lua`: what each class can do, as data: dispels by click, buff slots, special cases. **A spell to add or fix goes there and nowhere else.** The spell IDs are Forever's, every rank: the game's container filters auras by ID.
- `Spells.lua`: the player's class and spellbook, the spells offered for the clicks.
- `Buttons.lua`: the secure buttons and the round ones. They are children of the game's frames and read their unit from them (`useparent-unit`), so they show, hide and change unit with them, in combat too. No field is written on the game's frames. A round button is above its icons, so that it gets the clicks. `Buttons.Light` adds an aura slot of the game's `CustomAuraContainerTemplate`: the game shows the slot's icon, over the idle one, while the unit has an aura that passes the filter.
- `Guard.lua`: the clicks held back, the buffs' out of reach and every spell's for someone offline. A plain invisible frame over the secure button takes the click: showing it is allowed in combat, changing the button is not. Checked five times a second while the button is on screen, never only on hover (a guard already shown may take the mouse and never go away), with `UnitIsVisible` and `C_Spell.IsSpellInRange` (`UnitInRange` is secret).
- `Trace.lua`: the clicks in combat, from `GLOBAL_MOUSE_UP`, the button's `PostClick` and `UI_ERROR_MESSAGE`. In memory only.
- `Dispel.lua`: out of range, the game's aura container is made transparent (`Guard.TooFar`, five times a second): what it shows is unknown in combat, its alpha is the addon's. Lit by `HARMFUL|RAID`, the debuffs the player can remove. The game decides, which leaves room for Forever's new types (banes). A class with two dispels names the right click's types, the left click has the rest. A pet's dispel names its types, and does without `RAID`.
- `Alert.lua`: the bell, the debuffs learned and the sounds handed to the game. No list of debuffs is shipped (charter §7).
- `Buffs.lua`: lit by `HELPFUL` and the buff's spell IDs.
- `Focus.lua`: the focus frame's buttons hang from a secure frame of the addon, shown by the game's state driver `[@focus,help]`: an addon may not show or hide them in combat. The oath is lit by `HELPFUL|PLAYER` and its spell ID.
- A container handed the unit it already has does nothing: `Buttons.SetUnit` also has it read the auras again, for a new focus or a party that changed.
- `Blink.lua`: the red blinking of a missing buff, an animation of the game, no `OnUpdate`.
- `PartyLayout.lua`: **where everything is on the party's frames, and its size. To move or resize something there, edit that file only.**
- `PartyArt.lua`: the look of the party's frames, cut from the game's atlas for the player's frame (`C_Texture.GetAtlasInfo`). The places of its edges were measured on screenshots (`ART`).
- `PartyBars.lua`: enlarges the game's party frames, its own art made transparent. A post-hook on each frame's `ToPlayerArt` does it again after the game. `ArtLayoutInfo` is never written: the game would read it in combat and be blocked.
- `PartyFill.lua`: what fills these bars. Post-hooks on the bars' `SetStatusBarTexture`, `SetStatusBarColor` and `SetStatusBarDesaturated` put the classic bar back after the game; with the game's size, its art comes back.
- `PartySpacing.lua`: moves the party's frames after the game's `PartyFrame.Layout`, out of combat. `PartyFrame.spacing` is not written: tainted, it would block the game in combat.
- `PartyAuras.lua`: the members' buffs, in two of the game's aura containers, told apart by the filters `HELPFUL|PLAYER` and `HELPFUL|!PLAYER` (the candidate filter `isFromPlayerOrPlayerPet` means any player). `excludeSpellIDs` leaves out the slots' (allowed for buffs on group members, in combat too). The others' container shows and hides as the mouse comes and goes, looked at ten times a second: a guard shown over the button may take the mouse, so its `OnEnter` cannot be relied on. The box is hidden by a post-hook on `PartyMemberBuffTooltip.UpdateTooltip`, not by the game's global `HIDE_PARTY_MEMBER_BUFF_TOOLTIP`, whose value would taint what reads it.
- `Frames.lua`: where everything goes, and when to create and update it.
- `Menus.lua`: the spell choices of the settings page, and the gear. `PlayerName.lua`: the name's place, set again after the game's own `PlayerFrame_UpdatePlayerNameTextAnchor`. `Options.lua`: the settings page. `Core.lua`: events, saved variables, slash command. `Util.lua`: the helpers every file shares. `Locales.lua`: strings.

## Tests

`spec/`, one file per subject, each runs alone: `busted --lua=lua5.1 spec/guard_spec.lua` from the addon's folder. `helpers.lua` is a strict stub of the game's API, with what the files share (`H.click`, `H.blinking`, `H.last`).
