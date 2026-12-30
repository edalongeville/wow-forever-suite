# GFS Quests: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

Helps with the quests already in the log: tracks those of the zone, makes the game's list of tracked quests comfortable when it is long, and tells what a quest item is for. It never accepts, turns in or abandons a quest, never destroys an item, and shows no route. The quests to take are on the map unless the player hides them (CHARTER.md §7).

## The quests of the zone

A **quest icon** (the game's) sits at the right of the title bar of the game's quest list, beside the button that folds it.

- **Left click**: the quests to do in the zone the player is in are tracked, and no other.
- **Right click**: turns the **automatic mode** on or off (on by default). On, the icon is in colour instead of grey, and the same is done each time the player enters another zone, silently. It happens once per zone: what the player tracks or untracks afterwards stays until the next zone. During a flight it waits for the landing.
- Its tooltip says what each click does and the state of the automatic mode.

A quest is **of the zone** when its current goal is there: an objective still to do, or, once they are all done, whoever takes it back. In order:

1. The game's own quest markers (`C_QuestLog.GetQuestsOnMap`, `GetQuestUiMapID`). They follow the quest's progress. A marker on a neighbouring map does not count.
2. When the game has none for a quest: the addon's own data (below). All the quest's objectives then count, done or not, or its turn-in when it has none.
3. Else the heading the quest log files it under, when it is the zone's name.

A cave or building belongs to its zone, a city is a zone, and a dungeon is a place of its own, all its floors together.

**In a dungeon or raid**, the place is the instance itself (`GetInstanceInfo`): the game may have no map of it (seen on Forever 1.60). Its quests are then **all those the quest log files under its name** (the instance's or the area's), wherever their current goal is: a quest ready to turn in outside stays tracked (Eric's decision). Neither the game's markers nor the addon's data count there.

**Out of a dungeon or raid**, a quest the game marks "Dungeon" or "Raid" (the word after its title in the list, `C_QuestLog.GetQuestTagInfo`) is left out, even when the game puts its marker at the entrance (Eric's decision). Once its objectives are done, it counts like any other: it shows in the zone where it is turned in.

**No quest there**: nothing is tracked any more, by a click as in automatic mode (Eric's decision); a click says why in the middle of the screen. The game hides an empty list, and the button with it: the automatic mode brings them back in the next zone that has quests, and `/gfsquests zone` does the same as the button. The automatic mode leaves everything as it is while the quest log is empty (it may not be loaded yet, just after a login).

Tracking changes what the list shows, nothing in the game: the automatic mode is not an action done for the player (CHARTER.md §1).

## The list

It stays the game's, with its look, its place and its Edit Mode settings.

- **Scroll bar**: the game stops drawing quests at the height of the list. Here they are all there, and a list that is too long scrolls: mouse wheel over it, or a very thin gold bar (3 px) at its right, which can be dragged. Neither is there when everything fits: the wheel then zooms the camera as usual. The height is the game's: down to the bottom of the screen, or the *Height* of Edit Mode when the player has moved the list.
- **Text size**: from 4 smaller to 8 larger than the game's, which is an Edit Mode setting and stays the starting point. The game's by default; between 8 and 20 whatever the two settings, titles 2 more.
- **Opacity**: one at rest, one with the mouse over the list (70 % and 100 % by default).

## Quest items

In the tooltip of an item (bags, links, vendors...), one line per quest it is for, five at most, those in the log first: the quest's name in the colour of its level (grey to red), and **in progress**, **ready to turn in**, **turned in** or **not in your quest log**. For a material (cloth, meat...), only the quests in the log: dozens can ask for it. An item that starts a quest says so.

**Item that may be useless**: a last line in orange, "This item may be useless." It never says to destroy it: a quest the addon does not know may still ask for it (below). All of these must be true:

- the character has it;
- it only serves quests: a quest item, a key, or an item bound to a quest. Cloth asked for by a quest never is;
- every quest known for it is turned in. A quest abandoned or not taken yet keeps the item, and so does a repeatable one. Quests of the other faction, of another class, or closed by the other choice of an either-or do not count.

### Where the data comes from

- **The addon's data**, `Data.lua`, derived from QuestieDB (GPL v3, see `NOTICE.md`): for each quest its level, the zones of its objectives and of its turn-in, its races and classes, whether it is repeatable; where it is taken and what it takes; for each item the quests it is used for (asked for, needed on the way such as the key of a chest, or given) and the quest it starts. No name: those come from the game, in its language.
- **The game**, for quests that are not in that data: the objectives of the quests in the log name the items they ask for, and the log gives the item a quest makes you use. The game says nothing any more once the quest is turned in, so the addon saves the link while the quest is in the log, for all the characters.

A quest new in Forever and missing from the data is only known once a character has had it. The note can then be wrong, which is why it says "may".

## The quests to take, on the world map

A round button with a yellow exclamation mark, at the top left of the world map, shows or hides them. **Shown by default**; the choice is saved for the account. It is in the column the suite's addons share (`Shared/MapBar.lua`), with the same tooltip (what a click does, large and yellow, then the addon's name, small and white), always in this order: GFS Map's travels, its notes, its flight masters, then the quests. No hole when GFS Map is not there. It shows on the maps of continents, regions, cities and dungeons, not on the map of Azeroth.

- An exclamation mark where a quest **this character can take now** is given. The tooltip lists the quests of that place, with their level and its colour. The game sends the name of a quest never met a moment after it is asked for.
- "Can take now": level, faction, race, class, profession and its rank, reputation, spells, the quests to do before, the other choice of an either-or, a quest that leads to one already taken.
- Drawn over the game's own quest markers (the "?" of the quests in the log), under the player's arrow. Where they overlap, the mouse finds the exclamation mark first.
- On a continent: those of all its regions, small (12 px instead of 20) and at 50% opacity. A click goes through to the region under it.
- Grey quests are those too low for the character; an option, on by default, shows them, greyed.
- What the game itself shows on the map as to be taken is not shown twice.
- Left out: quests an item starts (its tooltip says so), repeatable ones, those of seasonal events and past world events, those for one specialisation of a profession, and those whose giver is in more than three places or has no known place.
- Up to date when the map opens or changes, and while it is open when the quest log changes or the character gains a level.

## Options

A page in the game's Settings panel (Options → AddOns → GFS Quests), also opened by `/gfsquests` and by the addon's entry in the game's add-on menu by the minimap (not in combat: the game blocks it). It starts with the suite's header (CHARTER.md §3): **GFS Quests <version>**, a separator, what the addon does, a separator. Then: the automatic mode, the text size of the list, its opacity, its opacity under the mouse. Saved in `GFS_QuestsDB` (account-wide); `GFS_QuestsCharDB` holds the last zone the automatic mode ran for.

## Commands

- `/gfsquests`: opens the options.
- `/gfsquests zone`: same as a left click on the button.
- `/gfsquests auto`: same as a right click.
- `/gfsquests map`: shows or hides the quests to take on the world map.
- `/gfsquests status`: the zone, each quest of the log with whether it is of the zone and which source said so (`map`, `data`, `log`), and the state of the list.
- Anything else: the help.

**Nothing in the chat** but the answer to the last two, typed there (Eric's decision). What the player asked for and could not be done (no quest here, settings in combat) shows in the middle of the screen, like the game's own messages.

## Strings

English and French, in `GFS_Quests/Locales.lua`. Quest, zone and item names come from the game.

## Implementation notes

| File | Content |
|---|---|
| `Locales.lua`, `Util.lua` | strings; `ns.Try`, `ns.Read`, `ns.Plain` |
| `Zones.lua` | which zone a map belongs to, which dungeon the player is in |
| `QuestLog.lua` | the quests of the log, their status, the tracked ones |
| `Data.lua` | generated by `tools/generate-data.lua` from a clone of QuestieDB (its header says how to run it): 500 KB, 1.5 MB in memory |
| `QuestData.lua` | reads `Data.lua` |
| `Tracking.lua` | the quests of the zone, automatic mode |
| `Items.lua`, `Tooltip.lua` | what an item is for; its tooltip |
| `Button.lua`, `List.lua` | the button; scrolling, text size, opacity |
| `Offers.lua` | the quests the character can take, and where |
| `MapQuests.lua` | their icons on the world map (HereBeDragons-Pins), their button |
| `Shared/MapBar.lua` | the column of buttons, the same file in GFS Map (source: `shared/` at the root) |
| `Libs/` | LibStub, CallbackHandler-1.0, HereBeDragons, vendored (see `Libs/README.md`) |
| `Options.lua`, `Core.lua` | settings page; events, saved settings, commands |

**The list must keep running its own code.** Its quest item buttons call `UseQuestLogSpecialItem`; if the addon runs the list's Lua (`Update`, `MarkDirty`...) or writes in its tables, the game may refuse them ("action blocked by an addon"). So `List.lua` only calls widget methods and `hooksecurefunc`:

- The list cuts itself at the height of its frame. The frame is made 4000 high, after removing its `OnSizeChanged` script (which would run the list's update from the addon); the game lays everything out at its next quest event.
- The sections are moved in a scroll frame as high as the list should be. The game anchors the first one to its parent, so scrolling needs nothing from the game's side.
- The tall frame keeps its top: its anchor is shifted when it is not a top one, and its clamping to the screen is inset. In Edit Mode it gets back its real height and anchor.

Read in the interface source of Forever 1.60.1 (71619).

## To check in game

- In a dungeon: a click on the button tracks its quests, and the automatic mode does on the way in and out.
- The quests to take: a few givers at the right place, new Forever zones included, and none already done or out of reach.
- The column of buttons with and without GFS Map.
- **Quest item buttons of the list**, in and out of combat, after a click on the button and after a zone change in automatic mode: tracking a quest from an addon makes the game update its list at once. If one is ever "blocked", this is the cause.
- That the game gives markers (`map` in `/gfsquests status`) for most quests, in dungeons too.
- The list's place and scrolling in its default place, moved in Edit Mode, and during Edit Mode.
- The text size: the lines are spaced again at once.
- The name of a quest never had by the character, in an item's tooltip: the game is asked for it when the item is in the bags.
- Item names in objectives: "Kobold Skull: 3/8" or "3/8 Kobold Skull", both are read.
