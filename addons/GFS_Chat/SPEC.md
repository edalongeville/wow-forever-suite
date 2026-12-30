# GFS Chat: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

Makes the game's chat window clearer, and keeps the player from missing the messages meant for them. The window stays Blizzard's: nothing is redrawn. The addon never writes nor answers in chat, and an emote is always a click.

## Tabs

A button in the settings creates up to three tabs, as windows of the game's own chat, then reloads the interface. Nothing is created without that click.

| Tab | Shows |
|---|---|
| Guild | guild, officers, guild achievements |
| Whispers | whispers, Battle.net whispers |
| Group | party, raid, raid warnings, instance, say, yell, emotes |

- **A tab the player already has is kept as it is**: a window with that name (in the client's language) that shows guild, whispers or party.
- **"Take guild chat and whispers out of the General tab"** (on by default): done for the tabs created by this click only. The game's own chat settings can put them back.
- With the Whispers tab, the game's *New Whispers* setting becomes "In-line": a window per conversation would keep the messages out of the tab.
- The game has ten windows at most, two of them its own. Without room for the missing tabs, nothing is changed and a message says so.

**The bar of buttons** beside the chat (the game's channel and chat menu buttons, and this addon's two) is there on every tab. The game only shows it on General.

**One background for all the tabs**: the colour and opacity picked with *Background*, in the menu of any tab, go to every chat window at once, and cancelling gives each one its own back. A tab created later takes General's. Nothing changes until the player picks a background.

**Group tab in instances** (option, on by default): entering a dungeon, raid or battleground selects the Group tab, leaving gives back the tab that was open. Once each way: a tab the player picks in between stays.

## Messages

Each message is looked at right after the game has shown it.

- **Short channel names** (option, on by default): `[2]` instead of `[2. Trade - City]`, `[G]` instead of `[Guild]`. The click on the name still works.
- **Web links** are clickable: a click opens a window with the address selected, for Ctrl+C.
- **Alerts** (option, on by default): when someone else says the character's name, or one of the player's words, the message turns orange and a sound plays, once even if several tabs show it. Whole words only, upper or lower case alike. Whispers are not concerned: the game has a sound for them.
- **After a `/reload`** (option, on by default): the last 128 messages of each window come back above a "before the reload" line, with their time when the game's timestamps are off. Only what people said, not loot nor system messages. Names stay clickable, Battle.net friends included. Nothing is kept for the next login.
- **Someone wrote just before the reload** (two minutes at most) and got no answer: a chat line says who, with a sound, and the Whispers tab glows until it is opened.

## Messages the game hides

During some fights (boss encounters and PvP matches for sure, whole dungeons and raids perhaps), Forever gives addons chat messages they can show but not read. The game sorts them in the right tabs as usual. The addon does not touch them: no alert, no short name, no link, no copy, and they do not come back after a reload. `/gfschat status` counts the messages read and hidden, and says whether the game is hiding them now.

A message that arrives while the loading screen of a reload is up may never reach the addon.

## Emotes

A button above the chat menu button opens a window with the emotes that have an animation or a voice: the two lists of the game's own menu, in five tabs of nine (Greet, **Fun**, which shows first, React, Everyday, Combat). Icon and name; the tooltip gives the command to type and says if the character speaks. A click does the emote, on the target if there is one. "For the Alliance" is "For the Horde" on that side. Text-only emotes are left out; they can still be typed.

The game has no icon for its emotes: these are chosen among its other icons.

## Copy and typing

- A second button (or `/gfschat copy`) opens the text of the current tab, without colours, to select and copy; again, it closes it.
- Up and down arrows recall what was typed, without holding Alt.

## Options

A page in the game's Settings panel (Options → AddOns → GFS Chat), also opened by `/gfschat` and by the addon's entry in the game's add-on menu by the minimap (not in combat: the game blocks it). It starts with the suite's header (CHARTER.md §3): **GFS Chat <version>**, a separator, what the addon does, a separator. Then the tabs, and the options above. Saved in `GFS_ChatDB` (account-wide); `GFS_ChatCharDB` holds the character's tabs and the messages kept for a reload.

## Commands

- `/gfschat`: opens the options.
- `/gfschat emotes`: opens or closes the emotes window.
- `/gfschat copy`: opens or closes the text of the current tab.
- `/gfschat status`: the tabs found, the messages read and hidden.
- `/gfschat help` (or anything else): shows the help.

## Strings

English and French, in `GFS_Chat/Locales.lua`. The command of an emote comes from the game.

## Implementation notes

| File | Content |
|---|---|
| `Locales.lua`, `Util.lua` | strings; `ns.Try`, `ns.Read`, `ns.Plain` |
| `Tabs.lua` | creating and finding the tabs, the Group tab in instances |
| `Text.lua` | short names, links, whole words, Battle.net names, text to save and to copy |
| `Lines.lua` | the hook on each message |
| `History.lua`, `Glow.lua` | messages across a reload, whispers without an answer |
| `Window.lua`, `Copy.lua`, `Emotes.lua`, `Buttons.lua` | windows and buttons |
| `Background.lua` | one background for all the tabs |
| `Options.lua`, `Core.lua` | settings page; events, saved settings, commands |

**The game's chat code must stay free of the addon ("taint")**, or it raises errors on the hidden messages, and typing in a boss fight may be blocked. So:

- Tabs are written in the game's saved chat settings only; the reload lets the game build the windows.
- Messages are changed after the game's `AddMessage`, by `hooksecurefunc`, in the line already stored. No message filter, no replaced `AddMessage`, no changed format string (`CHAT_GUILD_GET`...).
- `FCF_SelectDockFrame` selects the Group tab. It writes `SELECTED_DOCK_FRAME` and the dock's selection, read when scrolling and drawing the tabs. `SELECTED_CHAT_FRAME` and the edit box, on the way to sending a message, are not touched.
- The game's menu and channel buttons change parent once, at load, while visible, so that their `OnShow` never runs from the addon (it rebuilds the chat menu and sets the language of the edit box).
- The glow is a texture of the addon, not the game's flashing.

Battle.net names are codes good for one session (`|Kq12|k`): the battle tag is saved instead, and the friend's link rebuilt.

Read in the interface source of Forever 1.60.1 (71619).

## To check in game

- The bar of buttons on every tab, the combat log and the window of one conversation included; the game's menu and channel buttons still open what they should.
- **Typing in chat during a boss fight**, after the Group tab came by itself. If it is ever blocked, turn that option off: it is the cause.
- `/gfschat status` in a dungeon, between fights and during a boss: when messages are hidden.
- The tabs after the click: their place, what they show, and General without guild and whispers.
- A `/reload` with whispers and Battle.net messages: order, names, a click to answer, the reminder and the glow.
- The two buttons above the chat menu button: their place with a short chat window.
- The 45 icons and emotes, on oneself and on a target.
