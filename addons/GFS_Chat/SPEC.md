# GFS Chat: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

Makes the game's chat window clearer, and keeps the player from missing the messages meant for them. The window stays Blizzard's: nothing is redrawn. The addon never writes nor answers in chat, and an emote is always a click.

## Tabs

Three tabs by default: General, Group and Guild. Group and Guild are windows of the game's own chat, written the first time a character plays with the addon. They appear when the interface is reloaded: a small window offers it, else they come at the next login (the game only lets a click reload). A tab closed later stays closed; a button in the settings brings it back.

| Tab | Shows |
|---|---|
| Group | party, raid, raid warnings, instance, say, yell, emotes |
| Guild | guild, officers, guild achievements |

- **A tab the player already has is kept as it is**: a window with that name (in the client's language) that shows party or guild. Once per character, a Group tab without raid or instance chat gets them, and General gets back what versions before 0.1.8 took out of it; whispers leave the Group tab, where versions before 0.2.4 put them, for General.
- **General is left as it is**: guild chat is in both tabs.
- The game's *New Whispers* setting is the player's and is never changed. When it opens a tab per conversation, whispers go there; with "In-line" or both, they are in General. Never in Group.
- The game has ten windows at most, two of them its own. Without room for the missing tabs, nothing is changed and a message says so.

**Colours**: Group has the colour of party chat (blue), Guild that of guild chat (green), as set in the game's chat settings.

**The combat log** has no tab until its button, in the bar beside the chat, is clicked: the tab comes and opens; another click hides it and gives back the tab that was open. It keeps recording meanwhile, and the choice is remembered. A combat log the player has taken out of the row of tabs is left where it is until the button is used.

**The bar of buttons** beside the chat (the game's channel and chat menu buttons, and this addon's four) is there on every tab. The game only shows it on General. At the top, under the channel button, what belongs to the game: the "?" (below), then the dice of GFS Roll when it is installed. At the bottom, what belongs to the chat. The bar is shared by the suite's addons (`Shared/ChatBar.lua`): each adds its own buttons, in a fixed order and without holes, and it is there with any one of them; only this addon moves the game's two buttons on it. In a chat too short for all of them, the last ones of the top group go in a second column away from the chat, or above the bar when there is no room on that side of the screen. The tooltip of this addon's buttons is their name, nothing more.

**One background for all the tabs**: the colour and opacity picked with *Background*, in the menu of any tab, go to every chat window at once, and cancelling gives each one its own back. A tab created later takes General's. Once per character, every window takes General's background; when General still has the game's (black at 25 %), all of them get black at 65 % (90 % with the texture, below).

**Textured background** (option, on by default): the grain of the bank window's background, in black, over the chat's in every tab. Turning it on sets the opacity of every tab to 90 %; the player can still pick another. Turning it off gives the former opacity back, unless another was picked meanwhile. The colour stays the player's, and the grain follows the opacity.

**Behind the input box**: the background of every window, with its texture, goes down to the bottom of the input box, and the bar of buttons as far, whether the box is open or not. The messages keep their place and size.

**Tabs that stay readable**: with the mouse away from the chat, the open tab keeps its full opacity and the others 75 % (the game: 40 % and 20 %).

**Group tab in instances** (option, on by default): entering a dungeon, raid or battleground selects the Group tab, leaving gives back the tab that was open. Once each way: a tab the player picks in between stays.

## Messages

Each message is looked at right after the game has shown it.

- **Short channel names** (option, off by default): `[G]` instead of `[Guild]`, `[P]` instead of `[Party]`. Numbered channels keep their whole name, zone included. The click on the name still works.
- **Web links** are clickable: a click opens a window with the address selected, for Ctrl+C.
- **Alerts** (option, on by default): when someone else says the character's name, or one of the player's words, the message turns orange and a sound plays, once even if several tabs show it. Whole words only, upper or lower case alike. Whispers are not concerned: the game has a sound for them.
- **After a `/reload`** (option, on by default): the last 128 messages of each window come back above a "before the reload" line, with their time when the game's timestamps are off. Only what people said, not loot nor system messages. Names stay clickable, Battle.net friends included. The game does not bring a conversation's tab back: its messages come back in the first other tab that shows whispers, else in General. Nothing is kept for the next login.
- **Someone wrote just before the reload** (two minutes at most) and got no answer: a chat line says who, with a sound, and the first tab besides General that shows whispers glows until it is opened.

## Messages the game hides

During some fights (boss encounters and PvP matches for sure, whole dungeons and raids perhaps), Forever gives addons chat messages they can show but not read. The game sorts them in the right tabs as usual. The addon does not touch them: no alert, no short name, no link, no copy, and they do not come back after a reload. `/gfschat status` counts the messages read and hidden, and says whether the game is hiding them now.

A message that arrives while the loading screen of a reload is up may never reach the addon.

## Emotes

A button above the chat menu button opens a window with the emotes that have an animation or a voice: the two lists of the game's own menu, on one page, in two columns of text, in alphabetical order. No icons, no tabs, no titles. The tooltip gives the command to type and says if the character speaks. A click does the emote, on the target if there is one, and closes the window. The padlock in the title bar keeps it open; the choice is remembered. "For the Alliance" is "For the Horde" on that side. Text-only emotes are left out; they can still be typed.

The emotes window and the copy window reopen where the player last dragged them, after a reload too.

## The game's menu

The game's row of menu buttons (character, professions, talents, quests, group finder, options...) is put away, and a "?" button of the bar beside the chat, at the top under the channel button, brings it above the chat's tabs (at its usual place when the chat is too high on the screen). It is for one click: a click in it opens what was asked and puts it away, a click elsewhere or on "?" too. The game's Edit Mode shows it, and moves it as usual. It also stays when the game uses it itself (a vehicle's bar, full screen windows). An option, on by default, gives the row back and removes the button. The "?" carries the game's notification point as long as at least one button of the row has it. The game's yellow boxes about a button of the row (unspent talent points...) point at the "?" while the row is away, beside it, and at their button while the row is shown. With a gamepad, where the game hides the row itself, there is no button.

## Copy and typing

- **Each tab writes in its own channel** (always, no option): Group in party chat (raid or instance chat when the group is one), Guild in guild chat. Another channel the player writes in from that tab becomes its own, and is remembered at the next login; whispers never are. Alone, Group writes in /say, as the game does, and goes back to the group with the next one. General always writes in /say: a message sent there in another channel does not change it *(earlier builds: the last channel used there)*. Any other tab, a conversation's included, keeps what the game remembers. Works with both chat styles of the game.
- **The channel Enter writes in** (option, on by default) is always shown at the left of the input box, with the game's words and colour: white "Say:", blue "Party:", "[2. Trade]:"... While the player types, the game's own words are there instead.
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
| `Shared/ChatBar.lua` | the bar of buttons, the same file in every addon that uses it (source: `shared/` at the root) |
| `GameMenu.lua` | the game's row of menu buttons, shown for one click |
| `MenuAlert.lua` | the game's yellow boxes about that row, at the "?" |
| `Background.lua`, `Texture.lua` | one background for all the tabs, its texture |
| `InputArea.lua` | the background and the bar down to the bottom of the input box |
| `TabRow.lua` | colours and opacity of the tabs, the combat log's tab |
| `TabChannel.lua`, `Channel.lua` | the channel of each tab; the channel by the input box |
| `Options.lua`, `Core.lua` | settings page; events, saved settings, commands |

**The game's chat code must stay free of the addon ("taint")**, or it raises errors on the hidden messages, and typing in a boss fight may be blocked. So:

- Tabs are written in the game's saved chat settings only; the reload lets the game build the windows.
- Messages are changed after the game's `AddMessage`, by `hooksecurefunc`, in the line already stored. No message filter, no replaced `AddMessage`, no changed format string (`CHAT_GUILD_GET`...).
- `FCF_SelectDockFrame` selects the Group tab. It writes `SELECTED_DOCK_FRAME` and the dock's selection, read when scrolling and drawing the tabs. `SELECTED_CHAT_FRAME` and the edit box, on the way to sending a message, are not touched.
- The game's menu and channel buttons change parent once, at load, while visible, so that their `OnShow` never runs from the addon (it rebuilds the chat menu and sets the language of the edit box).
- The combat log's tab is hidden, and tabs are coloured, by widget methods after the game has drawn the row; the game's lists and tables are not changed.
- **No script hook (`HookScript`) on the input boxes, the chat windows nor their tabs**: it runs in the middle of the game's own code, which then writes with the addon's taint, and sending is refused in boss fights and battlegrounds. Use `EventRegistry` ("ChatFrame.OnEditBox...") and `hooksecurefunc`, one frame later.
- The channel of a tab is written only as attributes of the input box (`stickyType`, `chatType`, `channelTarget`), while it is closed. Attributes are the game's way to take a value from an addon without its taint (warcraft.wiki.gg, "Secure Execution and Tainting"); another addon's authors report the contrary for `chatType`, so this is to be checked in game.
- The "?" moves the game's own row, and puts it back after. A copy drawn by the addon would open the windows from the addon: the game refuses that in combat, and the windows would then work with its taint.
- The game's row of menu buttons is made see-through and deaf to the mouse, never hidden: `Hide` and `Show` would run the game's layout code from the addon.
- The opacity of the tabs is raised after the game's `SetAlpha` (`hooksecurefunc`). The game's `CHAT_FRAME_TAB_..._ALPHA` constants and its fading tables are not written.
- The glow is a texture of the addon, not the game's flashing.

Battle.net names are codes good for one session (`|Kq12|k`): the battle tag is saved instead, and the friend's link rebuilt.

Read in the interface source of Forever 1.60.1 (71619).

## To check in game

- The background behind the input box: no gap nor overlap at its edges, in the combat log and a conversation too; the handle to resize the chat, the scroll bar and the "back to the bottom" arrow where they were; the game's chat menu button beside the box.
- The textured background: visible but dark, text easy to read, no seam between tiles, the same in every tab, following the opacity when the mouse comes and goes.
- The tabs with the mouse away, after changing tab, and a conversation's.
- **Typing in the Group tab during a boss fight and in a battleground**, without `/p` nor `/i` first. If the game blocks it, `TabChannel.lua` is the likely cause.
- The bar of buttons on every tab, the combat log and the window of one conversation included; the game's menu and channel buttons still open what they should.
- **Typing in chat during a boss fight**, after the Group tab came by itself. If it is ever blocked, turn that option off: it is the cause.
- `/gfschat status` in a dungeon, between fights and during a boss: when messages are hidden.
- The tabs by default on a new character: the window that offers to reload, their place, what they show.
- The combat log's tab: hidden after a login and when the mouse comes over the chat, shown and hidden by the button.
- The channel by the input box: its place, in both chat styles, after /g, /y, a whisper, and after leaving a group.
- A `/reload` with whispers and Battle.net messages: order, names, a click to answer, the reminder and the glow.
- The "?" button: its place with a short chat window; the row comes above the tabs, each of its buttons opens its window, in combat too, and the row goes; nothing invisible answers the mouse there; Edit Mode, a vehicle, the talents window.
- The bar of buttons in a short chat window: what does not fit goes beside or above it, over nothing.
- The 45 emotes, on oneself and on a target.
