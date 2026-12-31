# GFS UnitFrames: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

It lets a player of any class cast on allies, dispel, and keep the group's buffs up from the unit frames: the player's own, which stays the game's, and the addon's frames for the party and for the focus when it is an ally. These take the place of the game's, in the game's look and at the place and size set in Edit Mode: smaller, with the whole bar to click.

## Behaviour

### Bars
- One button covers the name's box and the health and mana bars. Left, right and middle clicks each cast the spell chosen in the options on that frame's unit, on release.
- A click with no spell does what the game does: left targets, right opens the unit's menu, middle does nothing. The menu is opened by the game's own frame, to which the click is handed: opened by the addon's button, its submenus raised an error in a dungeon. This is the case of all three when the addon is installed.
- A spell is cast at the highest rank known, or at an exact rank when one was picked.

### Out of reach, offline
**No click casts a spell on a unit out of its range**, heals and dispels included (Eric's decision: it wastes mana), in combat too: the game's "Out of range" message shows instead. The game was seen to cast on the player's target rather than on the member. The range is that of the click's own spell, and only what the game says counts: where it does not say, the click goes through. Someone back in range can be cast on within a fifth of a second. A pet's dispel, cast from the pet, is not held back for range.

**Offline**: no click casts anything on a member the game says is offline; it shows the game's "Offline" instead. The game would cast on the player.

A click that casts nothing (target, menu, choice of a buff) is never held back.

### Portrait
On the player's frame, unchanged. On the party's, when shown, a click targets and a right click opens the menu.

### Dispel button
- A round button: over the bottom right corner of the player's frame, in one line under the party's. It is there for a character that knows a dispel, not for the others.
- It shows the icon of the left click's spell, in grey. When its unit has a debuff the player can remove, it shows in colour the spell that removes it: the left click's or the right click's. With debuffs for both, the left one first. **The icon then blinks in the colour of the debuff's type**, the game's: blue for magic, purple for a curse, brown for a disease, green for a poison, red for the others.
- **Out of range of the dispel it lights faintly** (35 % opacity, the edge of the frame too), in combat too: the alert's sound rings whatever the range, and this tells for whom. It lights fully within a fifth of a second of their coming back in range. Offline it does not light. A class with two dispels: when neither reaches. Where the game does not tell, the button lights.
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
- A sound of the game, the small bell (`Sound/Spells/ShaysBell.ogg`) by default, is played when the player or a party member gets a debuff the character can dispel. On by default, for a character that knows a dispel.
- In combat the game hides debuffs from addons. It can ring by itself, but only for a unit and a spell ID handed over before (`C_UnitAuras.AddAuraSound`). So the addon learns: each debuff with a type, seen on the group while auras can be read (out of combat, or still there when a fight ends), is remembered for the whole account, whatever the character's class.
- A debuff seen for the first time while auras can be read rings at once. **One never seen before that lands in combat is silent**; the dispel button still lights up. If it is still there at the end of the fight, it rings then and is learned.
- What the character can dispel: the types its spells remove (`ns.CURES`), and the types the game was seen to call removable by it, which covers Forever's new ones.
- It tells that a debuff landed, not that the unit is in range or the dispel ready.
- Sounds are handed over only while no addon restriction is active. Someone who joins in combat is covered once it ends.

### Gear
On the player's frame only, on the frame's top right corner, by the name: a bare yellow gear, without ring or background. It opens the settings page (not in combat: the game blocks it, a chat message says so).

### Player's name
Centred vertically in its box; the game writes it 1.5 units too low.

### Party frames
Three kinds, chosen in the options. All have the same buttons, those of the player's class: the bars, which cast with the left, middle and right clicks, one dispel button and the buff slots per member. The game's own frame of the player always stays, with its buttons.

- **Original**, the default: the game's look, larger. The portrait, the name in its box above two bars of the same height; the slots and the buffs in a row under them; the debuffs on the right, above the dispel button, which is on the frame's corner. The clicks work on the name too. No second frame for the player, and **the focus keeps the game's frame**.
- **Compact, bars**: one under the other, the player's on top: 156 units long, health 25 high and power 10 (22 and 10 with the buffs below). Options: the buffs **on the right** (default) or **below**; the **portraits**, off by default.
- **Compact, tiles**: the player's on top, over the whole width, then the members in two columns, 105 units wide each. The slots and buffs are inside the tile, as many as fit.

In the compact kinds, the five dispel buttons are in one line under the frames, close together, a first name under each, written smaller when it is long: the player's, then the members' in their order. The line does not move when the group is smaller. In all kinds the edge of a frame lights up with its button, in the colour of the debuff's type.

On each of the addon's frames:
- the role icon, the whole name (written smaller, down to 70 %, when it is too long) and the health in %; "Dead" or "Offline" in place of the %. Grey health for someone offline;
- the power in its colour: mana, rage, energy, focus; in % too, except on tiles, for lack of room;
- the frame fades for a member out of range;
- the leader's crown, on top of the portrait as if worn, or on the frame's top right corner without portraits; the answer to a ready check, a summon or another phase of the world;
- the red glow of a member under attack, when the game shows its own.

They are at the place and size of the game's party frames, set in Edit Mode, whose box does not have their exact shape. They show when the game's would: not in a raid, nor with raid-style party frames. A change of layout made in combat waits for its end.

Not shown any more: the members' pets, the PvP crest, the level, the health and mana in figures.

### Sample party
An option, off by default: while the player is alone and out of combat, a sample party stands where the party's frames go, in the chosen layout: in the compact kinds the player's real frame, which works, and four invented members, which cannot be clicked. Between them they show a member under attack, the leader, a name long enough to be written smaller, one offline, the three states of a buff slot, the debuffs the character can dispel with their colours, and other players' buffs with the mouse over the bars. It goes away by itself in a group, in combat and in Edit Mode.

### The game's frame of the player left alone
An option, off by default: nothing of the addon is on the game's own frame of the player any more (clicks, dispel button, slots, gear, place of the name). The compact and mini frames keep theirs for the player.

### In a raid
The addon has no raid frames. The game shows its own in place of the party's, and the addon leaves them as they are: no clicks, no dispel button, no slots there. The party's and the mini frames are not shown. The player's frame, the focus and the target work as elsewhere; the sound covers the player and the members of their own group of five. The same goes for a party when the game's option to use raid-style party frames is on, except for the mini frames, which still show.

### Mini frames
An option, off by default, besides the other frames: the player and the four members once more, side by side in one narrow line, to have five frames to click close at hand. Each has the role, the first name, the health bar and its %, and the dispel button in the corner of the bar; nothing else. The same clicks as the other bars, with the same limits (range, offline). **The bar goes from green to yellow, orange and red as the health goes down.**

Shift + left click, held, moves the whole line, out of combat only; it casts nothing. The place is kept per character. The size is the party frames' (Edit Mode). Shown in a party, and while alone the player's own, in combat too: a second option, on by default *(earlier builds: never alone)*. Not in a raid. With the sample party on, also while alone, with its invented members, which is a way to put the line in its place.

### Party members' buffs and debuffs
Original: the player's own under the frame, the debuffs on its right. Compact bars: on the right, in two lines: the buffs, then the debuffs (alone, they go up to the first). Below the bars and in tiles, in one line, the debuffs first.
- **The player's own buffs**, always shown, a little smaller than the slots (three quarters of that size in tiles), with their time left (a shade and figures) and charges; at most 5.
- **Everyone else's**, smaller, after them and a thin gold line, only while the mouse is over the bars, then over the row, to read their tooltips; at most 8. Nothing moves when they show. In tiles, **all of the unit's buffs, then its debuffs,** show instead on the right of the tiles, always at the same place, at most 16 and 8, eight a line.
- **The debuffs**, edged in red; at most 5, 3 below the bars, 2 in tiles.
- The buffs that the slots show are left out, whoever cast them.
- The player's own buffs and debuffs stay where the game shows them.

### Buff slots
Up to three round slots, for the buffs the class gives to allies: under the bars of the player's frame, first in the row of buffs on the party's. On the player's own frame, a druid, hunter, shaman or warlock has them around the portrait: the game shows a pet, totems or a second bar under the bars.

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
| Hunter | an aspect, on the player's own frames only | Hawk, or the first one known before it |
| | Trueshot Aura | everyone |
| Shaman | Water Breathing or Water Walking | empty |
| Warlock | Unending Breath or Detect Invisibility | empty |
| Rogue | none | |

- A slot shows once the character knows one of its buffs. The known slots fill the places in that order.
- The slot **blinks in red while the unit does not have the buff** it should have, over the grey icon, and shows the buff's icon and its time left when it does, whoever cast it, at any rank, group version included. It works in combat.
- **The hunter's aspect**: any aspect of the player's own fills the slot, which shows the icon of the active one. It blinks only without any aspect; the choice is what the left click casts. Another hunter's aspect does not count.
- Left click casts the buff on the unit, at the highest rank known. Battle Shout, Trueshot Aura and the aspects are cast on the player: the first two cover the group around.
- Nothing blinks for someone offline.
- **The whole slot blinks in red, with a "?"**, where nothing was chosen. Choosing "None" stops it: the slot then stays empty and still. Except for the paladin's blessing: every ally should have one, so "None" brings the "?" back. So does a mana buff's slot on a warrior or a rogue.
- Right click opens the choice: none, or one of the slot's known buffs. Left click opens it too while the slot is empty.
- The choice is saved by player name. Someone never chosen for gets the last buff chosen for their class, else what the table says.

### Oath of Light on the tank
For a paladin who knows **Oath of Light**, without an ally as focus: the first member who has the tank's role has the oath's round button, after the blessing, in the three kinds of frames. It works as on the focus: in colour while the paladin's own oath is there, else blinking in red; left click casts it. No member with that role: no button, and nobody is guessed to be the tank from their class. Never on the player.

With an ally as focus the oath is watched there only, and the tank's button hides, in combat too; its place stays empty. A change of roles made in combat waits for its end. Not on the mini frames. In tiles it takes the place of the player's own buffs. In the sample party it is shown missing, on the tank.

### Focus
While the focus is an ally the player can help (the player included), in combat too. With the original frames, the game's focus frame stays, with the same clicks on its name and bars, and the oath's button at the bottom of its portrait. With the compact ones, a frame of the addon takes its place:
- the same bar as the party's, with the same clicks, and always with the portrait, whatever the party's option: a left click there targets the focus, **a right click opens the game's menu, where the focus can be cleared**, since the bars' clicks may all cast;
- a paladin who knows **Oath of Light** has one round button on its left, before the portrait. It shows the spell's icon in colour while the paladin's own oath is on the focus; else the grey icon blinks in red. Left click casts it, also to refresh it;
- on its right, the focus's own target, in a slightly smaller box, its name in two lines if needed, red when hostile. Click: target it;
- under it, its debuffs then its buffs, six a line.

No dispel button or buff slot there, and no cast bar. On an enemy focus nothing is added: the game's frame stays, with its cast bar.

### Target
The game's target frame, with its buffs and debuffs on its right instead of under it, in longer lines. The cast bar stays under the frame. Nothing else changes there. The enemy focus's frame keeps them under it.

### Combat
The game lets no addon create or change a secure button in combat, nor know which debuffs a unit has. So:
- a change of spell or buff, or a party frame that appears for the first time, waits for the end of combat;
- the spell is never picked from the debuff: a class with two dispels has one per click;
- the coloured dispel icon is drawn over the grey one by the game's aura container, which tells the addon nothing;
- a missing buff always blinks underneath, and the same kind of container draws the buff's icon over it.

## Not included
- Raid frames and raid-style party frames: the game's click casting already works on them.
- Clicks on the target's and the pet's frames.
- The shaman's totems and the paladin's auras: they follow their caster, not a unit.
- Casting a buff's group version (Prayer of Fortitude, Greater Blessings...).
- Automatic choice of a spell, a rank or a target (charter §1).

## Options

A page in the game's Settings panel (Options → AddOns → GFS UnitFrames), also opened by `/gfsunitframes` and by the addon's entry in the game's add-on menu by the minimap. It starts with the suite's header (CHARTER.md §3): **GFS UnitFrames <version>**, a separator, what the addon does, a separator. Then **Clicks on the name and the bars**: one menu per click (left, wheel, right), with the game's own action first, then the spells of the spellbook that can be cast on an ally: helpful, with a range, and those that heal an ally or hurt an enemy (Holy Shock, Penance). Left out: spells for oneself (auras, seals, shields), for the player's pet, and those that already have their button, the dispels, the buffs of the slots and the focus's. A spell with several ranks opens a list: highest rank, then each rank.

Then **Party frames**: their kind, where the buffs are and the portraits (both for the compact bars, greyed out for the others), the mini frames, whether they show while alone (greyed out without them), the sample party, whether the game's frame of the player is left alone, and where the game's own setting of their size is. Then **Alert**: a checkbox for the sound, which plays when it is ticked, and which sound, played when it is chosen.

Saved for the account in `GFS_UnitFramesDB`: `sound`, `soundFile` (the file chosen among `Alert.SOUNDS`, for the game can only play by itself a sound given as a file), and `debuffs`, `{ [spellID] = type }`. Saved per character in `GFS_UnitFramesCharDB.spells`, by click: `{ id = spellID, rank = true for an exact rank }`. The buffs are in `GFS_UnitFramesCharDB.buffs`, by slot: `players` by name (`false` for none), `classes` for the last choice of each class. The party's frames are in `GFS_UnitFramesCharDB.party`: `mode` (`original`, `bars`, `tiles`), `buffs` (`right`, `below`), `portrait`. The sample party is `GFS_UnitFramesCharDB.preview`; the mini frames, `GFS_UnitFramesCharDB.mini`: `on`, `solo` (`false` for not while alone), and `at` once moved. `GFS_UnitFramesCharDB.cures` has the debuff types the game was seen to call removable. The page does not open in combat.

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
- `Buttons.lua`: the secure buttons and the round ones. They are children of the game's frames, or of the addon's which are, and read their unit from them (`useparent-unit`), so they show, hide and change unit with them, in combat too. No field is written on the game's frames. A round button is above its icons, so that it gets the clicks. `Buttons.Light` adds an aura slot of the game's `CustomAuraContainerTemplate`: the game shows the slot's icon, over the idle one, while the unit has an aura that passes the filter.
- `Guard.lua`: the clicks held back, out of the spell's range or for someone offline. A plain invisible frame over the secure button takes the click: showing it is allowed in combat, changing the button is not. Never for the player, whose range the game may not tell. Checked five times a second while the button is on screen, never only on hover (a guard already shown may take the mouse and never go away), with `UnitIsVisible` and `C_Spell.IsSpellInRange` (`UnitInRange` is secret).
- `Trace.lua`: the clicks in combat, from `GLOBAL_MOUSE_UP`, the button's `PostClick` and `UI_ERROR_MESSAGE`. In memory only.
- `Dispel.lua`: out of range, the game's aura container is made faint (`Guard.TooFar`, five times a second), without the fading of the unit's frame on top: what it shows is unknown in combat, its alpha is the addon's. Lit by `HARMFUL|RAID`, the debuffs the player can remove. The game decides, which leaves room for Forever's new types (banes). A class with two dispels names the right click's types, the left click has the rest. A pet's dispel names its types, and does without `RAID`.
- The colour of a debuff's type may be secret: the game puts it itself, on the textures given to `AddDispelTypeTexture`, and plays the blinking given to `AddAuraShownAnimation`.
- `Alert.lua`: the bell, the debuffs learned and the sounds handed to the game. No list of debuffs is shipped (charter §7).
- `Buffs.lua`: lit by `HELPFUL` and the buff's spell IDs.
- `Focus.lua`: its two faces, the game's frame with buttons over it or the addon's, shown by the game's state driver `[@focus,help]`; the one not chosen is told to hide. While the addon's shows, the game's is made transparent, which an addon may do in combat. The oath is lit by `HELPFUL|PLAYER` and its spell ID. The tank's button is the same one (`Focus.CreateInstead`), on a frame with the opposite state driver, `[@focus,help] hide; show`. `Party.lua` finds the tank (`UnitGroupRolesAssignedEnum`; the last role known stays when the game hides it). Every member has the button, armed: only showing it depends on the role.
- A container handed the unit it already has does nothing: `Buttons.SetUnit` also has it read the auras again, for a new focus or a party that changed.
- `Blink.lua`: the red blinking of a missing buff, an animation of the game, no `OnUpdate`.
- `Layout.lua`, `LayoutOriginal.lua`, `LayoutBars.lua`, `LayoutTiles.lua`: **where everything is on the addon's frames, and its size. To move or resize something there, edit those files only.** One file per kind of frames, which returns the same description of places; its fields are at the top of `Layout.lua`. No other file knows the kinds, so a new one is a new file and an entry in the options.
- `Member.lua`: a party's frame with all its buttons, the same for every kind.
- `Art.lua`: their look, cut from the game's atlas for the player's frame (`C_Texture.GetAtlasInfo`). The places of its edges were measured on screenshots. The bars are a plain colour, not the game's art: its classic `UI-StatusBar` is small and its pixels show at this size, and its newer art has clear edges, which show as a gap.
- `Shade.lua`: the shade of the health and power bars, as on the game's player frame: darker on the left, lighter on the right, a thin shadow along the top and the bottom (`SetGradient`). Laid out on the whole bar, in a frame that cuts it where the filled part ends (`SetClipsChildren`, anchored to the bar's fill): it stays in place as the bar empties, and works with a secret health. Health and mana colours were measured on a screenshot; the other powers follow the same contrast. Not on the mini frames, whose colour tells the health.
- `View.lua`: one unit's frame. Health, some names and roles can be secret: they go straight to the game's widgets (`SetValue`, `SetFormattedText`, `SetAlphaFromBoolean` with `UnitInRange`), never compared. The glow of who is attacked follows the game's own.
- What hangs from an aura button (its light, the green edge) is out of an addon's reach while auras are secret, in a dungeon for one: it is placed when the button is made. After a change of layout there, the edge is at its new place at the next `/reload`.
- `Party.lua`: the party's frames hang from the game's, made transparent and deaf to the mouse out of combat (`SetAlpha` is hooked: the game sets it for another phase). So the game shows, hides and scales them, in combat too. The menu is opened by a click handed to the game's frame.
- `Auras.lua`: a row of the game's aura containers. `PartyAuras.lua`: which rows a member has and what opens on hover; told apart by the filters `HELPFUL|PLAYER`, `HELPFUL|!PLAYER` (the candidate filter `isFromPlayerOrPlayerPet` means any player) and `HARMFUL`. `excludeSpellIDs` leaves out the slots'. The others' container shows and hides as the mouse comes and goes, looked at ten times a second: a guard shown over the button may take the mouse, so its `OnEnter` cannot be relied on. The gold line is an aura slot for `HELPFUL|!PLAYER` in the others' container: the game shows it when there is such a buff. Only a container with groups may be anchored to another one. Not a texture on the group's first button: the game takes its buttons in an order of its own.
- `Preview.lua`: the sample party, on the same frames as the real ones, without unit; `Sample.lua` fills them. The game shows and hides it (state driver `[group][combat] hide; show`). It copies the place of `PartyFrame` instead of hanging from it, which may have no size without members.
- `Mini.lua`: the mini frames, on a line of the addon's own, shown by the game's state drivers. The colour comes from a curve that the game applies to a health it may hide (`UnitHealthPercent` with a `C_CurveUtil` colour curve). Moved from the mouse button's press and release, not from drag events: with these a click during which the mouse moves casts nothing.
- `Target.lua`: post-hooks on `TargetFrame.AnchorAuraContainer`, `ConfigureAuraContainer` and its cast bar's `AdjustPosition`: the game places them again at each change of the auras.
- `Frames.lua`: keeps what is on each unit frame, tells it its unit and arms its buttons; the player's frame.
- `Menus.lua`: the spell choices of the settings page, and the gear. `PlayerName.lua`: the name's place, set again after the game's own `PlayerFrame_UpdatePlayerNameTextAnchor`. `Options.lua`: the settings page. `Core.lua`: events, saved variables, slash command. `Util.lua`: the helpers every file shares. `Locales.lua`: strings.

## Tests

`spec/`, one file per subject, each runs alone: `busted --lua=lua5.1 spec/guard_spec.lua` from the addon's folder. `helpers.lua` is a strict stub of the game's API, with what the files share (`H.click`, `H.blinking`, `H.last`).
