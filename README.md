# Garzak's Forever Suite

Quality-of-life addons for **World of Warcraft: Forever**, by Garzak.

Each addon is small, does one job, and works on its own. Install the ones you want; install them all and you get the full suite. What they have in common (see [CHARTER.md](CHARTER.md)):

- **The player plays.** No automation: the addons show, sort, highlight and warn, they never act for you.
- **Blizzard's rules.** Nothing that bends the add-on policy or works around the game's protections.
- **The classic look.** The game's own frames, textures and fonts.
- **English and French**, other languages welcome later.

In the game's addon list, they are grouped under **Garzak's Forever Suite**.

## Addons

| Addon | What it does | Status |
|---|---|---|
| GFS Bags | One bag window with sorted, collapsible item categories. | In the suite |
| GFS Bank | The bank's slots sorted into collapsible categories, inside the game's own bank window. | In the suite |
| GFS EscortWarning | Warns before you accept an escort quest, with your group's readiness. | In the suite |
| GFS Nameplates | Chevrons and coloured names on nameplates for your group, friends, guild and quest enemies. | In the suite |
| GFS Map | Boats, zeppelins and portals on the map and minimap, with where each one goes; the level range of each region. | In the suite |
| GFS Roll | Who chose Need, Greed or Pass on each loot roll, with a roll history. | In the suite |
| GFS Minimap | Region and place on two lines above the minimap, and less empty space around it. | In the suite |
| GFS UnitFrames | Cast, dispel and buff by clicking the game's own unit frames, for every class. | In the suite |
| GFS Quests | The quests of your zone tracked in one click, a scroll bar for the quest list, and what each quest item is for. | In the suite |
| GFS Buffs | One button that suggests the next buff to cast, on you, your pet, your group and the players around. | In the suite |
| GFS Chat | Clear chat tabs, messages kept across a reload, alerts on your name, and an emotes window. | In the suite |

"In the suite": released, and installed by MyForeverJourney (see below).

## Install

- **MyForeverJourney**: the companion installs and updates the suite's addons.
- **By hand**: download `GFS_<Name>-v<version>.zip` from the [releases](../../releases) and extract it into `World of Warcraft/<Forever folder>/Interface/AddOns/`.

The addons are not published on CurseForge.

## Development

```
addons/GFS_<Name>/
  GFS_<Name>/     what ships (the folder that goes in Interface/AddOns)
  spec/           busted tests
  SPEC.md         how the addon behaves
tools/
  new-addon.sh    creates a new addon folder
  check.sh        luacheck + busted, for one addon or all of them
```

Requirements: Lua 5.1, luacheck, busted (`tools/check.sh` installs them on Debian/Ubuntu).

For local testing, link an addon into the game: `ln -s "$PWD/addons/GFS_Bags/GFS_Bags" "<Forever folder>/Interface/AddOns/GFS_Bags"`.

## Licence

[MIT](LICENSE), except GFS Quests: [GPL v3](addons/GFS_Quests/GFS_Quests/LICENSE), because it contains data derived from [QuestieDB](https://github.com/Questie/QuestieDB).
