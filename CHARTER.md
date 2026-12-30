# Garzak's Forever Suite: charter

Every addon in this repository follows these rules. A feature that breaks one of them is not added, however useful it would be. When a rule is unclear for a case, the issue or pull request asks the question instead of guessing.

## 1. The player plays

- **No automation.** An addon never acts for the player: it does not accept, decline, roll, loot, sell, buy, target, cast, move, or write in chat on its own. Every action in the game is a click or key press by the player.
- **Information and presentation, not decisions.** An addon may show, sort, highlight, warn and remember. A warning may ask for a confirmation (an extra click), never skip one.
- **No spoilers the game keeps for the player.** Show what the player could find out in the game, faster or more clearly. Do not hand out what the game leaves to discover (hidden quest solutions, routes that replace exploration, data mined from outside the game).

## 2. Blizzard's rules, and Forever's

- Blizzard's World of Warcraft UI Add-On Development Policy: free, code fully visible (no obfuscation, no minified or compiled code), no advertisements, no donation requests, nothing offensive, no harm to realms or other players.
- Nothing works around a protection: no protected action from addon code, no tricks around `ADDON_ACTION_BLOCKED`, no attempt to read Forever's secret values (they are treated as unknown).
- Game APIs that Forever may block or lack are called through `ns.Try`, so a missing API degrades a feature instead of raising an error.

## 3. The classic look

- The game's own templates, textures, fonts and colours (`PortraitFrameTemplate`, `UI-Panel-*`, `GameFontNormal`…). No flat or "modern" skin, no custom fonts.
- An addon's window should look like it shipped with the game. When in doubt, copy how a Blizzard window of the same kind looks.

### The settings page

Every addon has a settings page in the game's Settings panel (Options → AddOns → GFS <Name>), registered under its `## Title` and opened by `/gfs<name>` and by the addon's entry in the game's add-on menu by the minimap (`## AddonCompartmentFunc`). In combat, where the game blocks its settings panel, a message says so instead, in the chat or in the middle of the screen. The main page shows, from the top:

1. **The name and version**: `GFS <Name> <x.y.z>`, the version read from the `.toc`, in `GameFontNormalLarge`.
2. **A separator**: a thin gold line (`0.85, 0.7, 0.4`) fading out at both ends, with a small gold diamond (6 px, turned 45°) in its middle, 560 px wide.
3. **What the addon does**: one or two sentences in the client's language (`L.OPT_INTRO`).
4. **The same separator.**
5. **The settings**, and nothing else above them.

`tools/templates/addon/GFS_<Name>/Options.lua` is the reference implementation (`tools/new-addon.sh` copies it), and its spec checks the order. Each addon keeps its own copy: no shared code (§5). Sub-pages, for an addon that needs more than one page, are not covered by this rule yet.

## 4. Quality of life, nothing more

- One addon, one job. A feature that belongs to another job goes in that addon, or in a new one.
- Few options, good defaults. An option exists because players genuinely differ, not to avoid a decision.
- Light: events rather than polling, no `OnUpdate` work when an event exists, nothing running while the addon's feature is not in use.

## 5. Standalone addons

- Each addon works alone: no dependency on another suite addon, no shared "core" addon, no `## Dependencies` on a suite addon.
- Installing several of them adds up to the full suite experience: they share the `Garzak's Forever Suite` category in the addon list, the naming convention and the look, not code at run time.
- A small piece two addons need to draw side by side without overlapping (today the column of buttons on the world map, `shared/MapBar.lua`, and the bar of buttons beside the chat, `shared/ChatBar.lua`) is shipped as an identical copy in each of them, under `Shared/`. Each addon still works alone; the copies agree in game on the newest one.
- Third-party libraries are embedded in the addon that uses them (`Libs/`, with their licence), never required as separate addons. GPL libraries are not embedded: the suite is MIT (one exception, §7).

## 6. English and French

- Every addon supports English and French. Every string the player sees is in the addon's `Locales.lua`, English being the fallback for every other client language. No player-facing text is written anywhere else.
- The `.toc` has `## Notes` and `## Notes-frFR`.
- More languages may come later: adding one must only mean adding a table to each `Locales.lua` and a `Notes-xxXX` line to each `.toc`.
- Names that exist in the game (zones, NPCs, items, quests) are read from the game at run time in the client's language, never translated by hand in the locale tables.

## 7. Data and code we may use

- Data is our own or read from the game at run time. Never copy another addon's or database's code or data files (Questie and VMaNGOS are GPL, Wowhead forbids bulk reuse).
- One exception, decided by the owner: `GFS_Quests` embeds data derived from QuestieDB, and is therefore under the GPL v3, alone in the suite, with its own `LICENSE` and `NOTICE.md`. None of its code or data goes into another addon. It may show on the map the quests the character can take now (owner's decision, an exception to §1); a button on the map hides them.
- Anything new in WoW: Forever compared to Classic is checked in the Forever client, and the pull request says how.

## 8. Naming convention

| Thing | Pattern | Example |
|---|---|---|
| Addon folder and `.toc` | `GFS_<Name>` | `GFS_Bags/GFS_Bags.toc` |
| `## Title` | `GFS <Name>` | `GFS Bags` |
| `## Category` | `Garzak's Forever Suite` | (all addons) |
| SavedVariables | `GFS_<Name>DB`, `GFS_<Name>CharDB` | `GFS_BagsDB` |
| Slash command | `/gfs<name>`, lower case | `/gfsbags` |
| Chat prefix | `GFS <Name>:` | `GFS Bags: ...` |
| Release tag | `GFS_<Name>/v<x.y.z>` | `GFS_Bags/v1.0.0` |
| Release asset | `GFS_<Name>-v<x.y.z>.zip` | `GFS_Bags-v1.0.0.zip` |
