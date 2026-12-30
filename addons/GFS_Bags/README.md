# GFS Bags

Part of [Garzak's Forever Suite](../../README.md). Replaces the default bags with a single window, where items are sorted into titled, collapsible categories.

## Features

- One resizable, movable window in place of the backpack and bags 1-4. It opens and closes exactly like the game's bags (B key, bag buttons, vendor, mailbox…)
- Categories, each titled `Title (slots)` and collapsible with +/- (saved per character): quest items, bound gear, tradable gear, consumables, materials, ammunition, other, trash (with its total sell price), one per special bag (herb bag, quiver…: its free slots, titled with its total size), empty slots
- Slots fill the window's width exactly, and a scroll bar appears only when needed; the zoom buttons in the bottom bar make them bigger or smaller, one column at a time
- Items never move under the mouse: the grid re-sorts only once the mouse has left the window, no item is held, and no vendor, bank, trade, mail or auction window is open
- Item locking: click the lock in the title bar, then click items to lock or unlock them. Locked items get their own category and a lock badge, and they can't be sold, traded, mailed or auctioned until unlocked
- Three tabs: Bags, Quests (quest items), Materials (materials and the special bags' free slots); the search covers them all, and lists below what is in your bank, on your other characters and in your guild bank
- The equipped bags have their own tab, to change them; the game's bar of bags is hidden (an option gives it back)
- The default bags' look (portrait, title bar, outline, background, money bar) and their search field
- A sort button: the game's own bag cleanup (merges stacks, fills special bags)
- Money with coin icons, like the default bags, and free slots in the footer
- Item tooltips tell how many each of your characters has, and where (bags, equipped, bank), with the total, and the guild bank apart; the mouse over the money shows everyone's gold. Log in once with each character, and open its bank once

See [SPEC.md](SPEC.md) for the exact rules.

## Commands

| Command | |
| --- | --- |
| `/gfsbags` | open or close the bags |
| `/gfsbags size <24-64>` | preferred slot size in pixels (default 37) |
| `/gfsbags reset` | reset the window's position and size |
| `/gfsbags sort` | sort the bags and merge partial stacks |
| `/gfsbags options` | settings: tooltips, the game's bar of bags, known characters |
| `/gfsbags status` | diagnostics: the bag windows found and hooked |
| `/gfsbags dump` | diagnostics: the default bag window's parts, to match its look |
| `/gfsbags debug` | toggle debug messages |
