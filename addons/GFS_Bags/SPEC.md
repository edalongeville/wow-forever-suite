# GFS Bags: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite ([charter](../../CHARTER.md)), that replaces the default bag windows with a single window. The window shows the bag contents sorted into titled, collapsible categories. It is distributed through the MyForeverJourney companion, not CurseForge.

Status marker: *(later)* is agreed but not built yet; everything else is implemented.

## Window

- One window replaces the backpack, bags 1-4 and, on clients that have one, the reagent bag slot (`Enum.BagIndex.ReagentBag`, *Sac de composants*). It opens and closes on every path the game uses for its own bags: the B key, the bag buttons, and automatic opening at a vendor, mailbox, bank or auction house. The game's bag windows still open and close as usual, but they are invisible, moved off screen and ignore the mouse; if the game anchors one back on screen it is sent off screen again *(earlier builds: an invisible game window back on screen caught clicks and drags over ours and picked items up)*. Our window is open exactly while one of them is open, so the two never get out of step. Both the classic per-bag windows (`ContainerFrame1..N`) and the retail-style combined bags window (`ContainerFrameCombinedBags`) are handled.
- Bank bags keep the game's own windows; so does the keyring's own window (its key binding), the keyring being also shown in a tab. Managing the bank is *(later)*.
- **Look**: like the default bags. The window is the game's portrait frame (`PortraitFrameTemplate`, else `ButtonFrameTemplate`, else a plain dark frame): a portrait at the top left with the game's own backpack icon (`ui-hud-actionbar-bag`, the one ContainerFrame.lua gives the backpack *(earlier builds: `Button-Backpack-Up`)*), a title bar with the tabs and the close button. The default bag window's outline (its `NineSlice` layout) and background (`Bg`) are copied onto it at load, so it matches whatever Forever draws the default bags with. The background is slightly transparent. `/gfsbags dump` lists the default bag window's parts and what was copied, to fix the look if needed.
- **Search row**, under the title bar, right of the portrait: the lock button, the search field, the +/- button, then the sort button (as in the default bags). The search uses the game's bag search (`C_Container.SetItemSearch`: the game marks the items that do not match); without it, the item name is matched. While the field holds text, the window shows **only the matching items**, in one category "Results (n)" (*Résultats*), in the usual category and item order: no other category, no empty slot. Below it come the lists of what is elsewhere (see [What the characters own](#what-the-characters-own)). Clearing the field brings the categories back.
- **Money bar**: at the bottom, in its own inset, across the window's full width (the scroll bar stops above it): the free/total slots on the left, then the zoom buttons, then the money on the right. Money is shown like the default bags: each unit followed by its gold, silver or copper coin icon, from the highest non-zero unit down to copper (`14 [g] 0 [s] 5 [c]`; copper alone below one silver). The trash value uses the same format.
- The window can be moved (see below) and resized from the bottom-right grip. Position and size are saved account-wide. While the corner is dragged, the slots follow at most every 0.15 s and are laid out once more when it is released. While the window is resized, only the slots and category titles move: the items, the totals and the money bar are not refreshed again, since nothing in them changed *(earlier builds: every frame of the drag refreshed every item and the frame rate fell from about 120 to about 60)*. The window is moved only by dragging its title bar (around the tabs) or its portrait *(earlier builds: also by its background)*; the addon moves it itself (the cursor keeps its place on the window, the window stays on the screen, its top left corner is saved) instead of the game's StartMoving, which after a zoom made the window jump away from the cursor. The resize grip (bottom right corner) starts resizing when dragged, not on the press: a plain click does nothing *(earlier builds: the press alone snapped the corner to the cursor and resized the window)*. The window cannot be made narrower than 260 px, so the tabs, the search row and the close button always fit (a saved narrower size is raised to it). Escape and the close button close it, together with the game's bags.
- Slot size: the player sets a preferred slot size (`/gfsbags size <24-64>`, default 37 px). The window uses as many columns of that size as fit its width, then stretches the slots so the columns fill the width exactly, with no empty space on the right.
- **Zoom buttons**: in the money bar, left of the money: a − and a + button using the game's square minus / plus button textures, which stay clearly visible at this size *(earlier builds tried magnifier icons and the 3D model viewer's zoom atlases, which were less clear)*. "Smaller slots" / "Bigger slots": each click removes or adds one column, and the slots are stretched to fill the width exactly (`Layout.StepSize`), so every click changes the grid. The new size becomes the preferred slot size (saved account-wide), so resizing the window keeps about that size. Nothing happens past the 24-64 px limits.
- A vertical scroll bar appears only when the content is taller than the window. Its width is then taken out of the width before the grid is computed.

## The game's bar of bags

Put away, since the equipped bags tab replaces it; a check box in the settings gives it back (`hideBar`, on by default). It is made transparent and its buttons ignore the mouse; it is never hidden with `Hide`, which would run the game's layout code from the addon. The game's Edit Mode shows it. With the option off the addon does not touch it. The bags still open with the B key, at vendors, etc.

## Categories

**Tabs**: three fixed tabs, then the keyring (when the client has one) and the equipped bags as icons, sit in the title bar, at the left, just right of the bag portrait *(they first hung under the window and looked out of place)*. They are text tabs: the open one in gold, on a faint gold background, underlined in gold; the others in grey. Each is labelled with its number of items. Order: Bags, Materials, Quests. The window has no centred title any more, since the tabs say what is shown:

- **Bags** (*Sacs*): every category not listed below: Locked, gear, Consumables, Ammunition, Other, Trash, Empty slots.
- **Materials** (*Matériaux*): Locked, the material subcategories (see [Materials subcategories](#materials-subcategories)), and the special bags' free slots (those bags only take materials).
- **Narrow window**: the tabs show their labels ("Bags (26)") only when they fit between the portrait and the close button; otherwise every tab becomes an icon, with its name and count in a tooltip: the backpack (`ui-hud-actionbar-bag`), linen cloth (`INV_Fabric_Linen_01`), the yellow quest "!" (`AvailableQuestIcon`) and the keyring. The keyring and equipped bags tabs are always icons. Checked at each layout, so it follows the resizing live; 260 px is enough for five icon tabs.
- **Keyring**: a fourth tab, shown only when the client has a keyring (`C_ActionBar.ShouldShowKeyring`, bag `Enum.BagIndex.Keyring`, `-1` on Forever, else `KEYRING_CONTAINER`, size from `GetContainerNumSlots` or `GetKeyRingSize`). The tab is the game's keyring icon (`ui-hud-actionbar-keyring`) without a label, dimmed when not open; its tooltip says "Keyring (n)". It holds one category, *Keyring* (*Trousseau*), with the keyring's items only: its free slots are not shown. The keyring is not one of the bags the addon sorts: it is left out of the Free count, of the sort button and of "drop anywhere"; its items are never classified or locked into other categories. Search still finds them. Without a keyring the tab is hidden, and a saved "keyring" tab opens on Bags.
- **Equipped bags** (*Sacs équipés*): the last tab, an icon (a bag), its tooltip counting the bags worn. It holds one slot per bag the character can wear (bags 1-4, and the reagent bag where there is one; not the backpack, which cannot be changed), and nothing else: no list of what is in each bag. Each shows the bag's icon, its quality and its number of free slots, or the empty bag slot; the tooltip is the bag's own, with its free and total slots. A click or a drag takes the bag; a click or a drop with an item held does what the game's bar does (`PutItemInBag`). In combat both only show "Not possible in combat."
- **Quests** (*Quêtes*): Locked, Usable quest items, Quest starters, Quest items.

A locked item goes to the tab of the category it would have if it were not locked, in that tab's own **Locked** category, shown first there *(earlier builds: every locked item was in the Bags tab)*.

The tab left open is the one shown when the bags reopen (per character). The search looks in every tab: while searching, the results show whatever the open tab. Dropping a held item (see [Drop anywhere](#drop-anywhere)) works from every tab and always uses the first free slot. The +/- button collapses or expands the categories of the open tab only. The tabs are fixed; choosing which category goes in which tab is not planned.

A **+/-** button in the search row collapses every category of the open tab when at least one is open (it shows −), else expands them all (it shows +); while searching, it does the same for the results and the lists.

Each category is titled `Title (<number of slots>)` (for a special bag: its total number of slots) and holds exactly the slots of the items it contains. It has a +/- toggle, which lights up while the mouse is over the title: clicking the title collapses or expands it. The collapsed state is saved **per character**. A horizontal line separates categories. A category is shown only when at least one slot belongs to it.

Inside a category, the priority items come first (see [Order inside a category](#order-inside-a-category)); the others are sorted by quality (best first), type, item level, name, then stack size. The categories of the Materials tab (the material subcategories, Materials, its Locked) are sorted by name instead, case ignored, then stack size.

Display order:

1. **Locked** (*Verrouillés*): the locked items of the tab (see [Locked items](#locked-items) and the tabs above)
2. **Usable quest items** (*Objets de quête utilisables*): quest items (Quest item class, or marked as a quest item by the game) that have a "Use:" effect (`GetItemSpell` gives a spell). Gear (weapons, armour, and anything worn in an equipment slot, whatever its item class; bags, quivers and ammunition excepted) is never here, nor in Quest items: a trinket with a "Use:" effect is gear, even when the game marks it as a quest item
3. **Quest starters** (*Débutent une quête*): items that start a quest the character has not accepted yet (`GetContainerItemQuestInfo` gives a quest ID that is not active; the "!" on the icon). Once the quest is accepted, an item that is kept moves to Quest items
4. **Quest items** (*Objets de quête*): the Quest item class, or any item the game marks as a quest item or as one that starts a quest, weapons and armour excepted (they stay gear, unless they start a quest not taken yet)
5. **Bound gear** (*Équipement lié*): weapons and armour that are soulbound
6. **Made by me** (*Fabriqué par moi*): weapons and armour not yet bound that the logged-in character made, known by the `<Made by Name>` line of their tooltip (`CraftedBy.lua`; the name may be followed by the character's surname). An item without that line, or made by another character, stays in Tradable gear; a locked one goes to Locked, a grey one to Trash.
7. **Tradable gear** (*Équipement échangeable*): weapons and armour that are not soulbound, unbound BoE included
8. **Consumables** (*Consommables*): the Consumable and Reagent classes (potions, food, scrolls, spell reagents)
9. **Materials** (*Matériaux*): the game's "Trade Goods" item class (*Artisanat*), i.e. crafting materials such as ore, bars, herbs, cloth and leather Also every item whose tooltip says "Crafting Reagent" (*Composant d'artisanat*, the `isCraftingReagent` return of `GetItemInfo`), even when its class is another one, e.g. the Light Feather (class Reagent).
10. **Ammunition** (*Munitions*): the Projectile class, wherever it sits, followed by the free slots of the quivers and ammo pouches, so a hunter sees at a glance how many slots to refill; its title counts the ammo and those free slots
11. **Other** (*Divers*): the catch-all, so every item always has a category (recipes, keys, containers, hearthstone, miscellaneous, and items not in the client cache yet)
12. **Trash** (*Camelote*): every grey (Poor quality) item, grey gear included. The title line also shows the total vendor sell price of its contents, with stacks counted *(every category that can be sold shows it, see below)*

**Sell values**: the title line of gear (bound, made by me and tradable), consumables, materials, ammunition, other and trash shows the total vendor sell price of its contents, stacks counted, on the right, in coins; nothing when it is 0. Not shown for locked items (kept on purpose), quest items, the keyring, the special bags' free slots, the empty slots or the search results. It is the vendor price: auction value is another matter.
12. **One category per special bag**, in bag order, named after the bag: its free slots only (see below)
13. **Empty slots** (*Emplacements libres*): every empty slot of the normal bags, always last

When an item matches several rules, the first match wins: Locked > Usable quest item > Quest starter > Quest > Trash > Ammunition > Gear (bound, made by me, tradable) > Materials > Consumables > Other.

### Materials subcategories

The materials (rule 8 above) are not shown in one category but split by the item's class and subclass (`classID`, `subclassID` from `GetItemInfoInstant`): Meat, Leather, Herb, Cloth, Metal & Stone, Elemental... Each subclass is its own collapsible category.

- The title is the game's own name for the subclass (`itemSubType`, the third return of `GetItemInfoInstant`), read at run time, so it is in the client's language and needs no entry in `Locales.lua`. The title line follows the usual format and shows the sell value.
- The IDs are not hardcoded: an item is grouped by whatever `classID` and `subclassID` the client returns. The collapsed state is saved per character under the key `materials:<classID>:<subclassID>`, which does not depend on the language.
- A subclass holding a **single slot** is merged into the plain **Materials** category (*Matériaux*), so there is never a title line for one item. When at least one subclass category is shown, that plain category is titled **Other** (*Divers*); when nothing is split, it keeps the title *Materials*. An item whose subclass or subclass name is unknown (not in the client cache yet) also goes to it.
- Order in the Materials tab: Locked first (it stays a single category), then the subclass categories by title (case ignored), then the plain category (*Other* or *Materials*). Inside each, items are sorted by name.
- Only the materials are split. Locked materials stay together in Locked, and the other categories are unchanged.
- To check in the Forever client: open the bags with materials of several kinds, and see that each kind has its own titled category, in French on a French client.

### Special bags

A bag whose item family is not 0 (quiver, ammo pouch, herb bag, enchanting bag, soul bag…) gets its own category, named after the bag, near the end: after Trash, just before *Empty slots*.

- The items stored in a special bag go to their own category, like any other item (a herb in a herb bag is in Materials). This avoids having materials split between Materials and the bag's category.
- The bag's category holds **only its free slots**: those slots can only take that kind of item, so they are shown with the bag rather than in *Empty slots*.
- Its title shows the bag's **total number of slots**, free or not: `Sac de composants en étoffe runique (14)`.
- It is not shown when the bag is full (no free slot).
- Exception: a quiver or ammo pouch (item family with the arrows bit 1 or the bullets bit 2) gets no category of its own: its free slots go to *Ammunition*.
- Two special bags with the same name share one category, and their sizes add up. The reagent bag is always a special bag, even when the client reports family 0 for it, because its slots only take reagents.

### Order inside a category

**Priority items come first**, in every category (the Materials tab included), for every character, with no setting: the hearthstone, then the sleeping bag (item 211527), then the fishing poles (weapon subclass 20), then the profession tools (mining pick, blacksmith hammer, skinning knife, flint and tinder, arclight spanner, gyromatic micro-adjustor, the runed enchanting rods, philosopher's stone, salt shaker; the list of item IDs is in `Categories.lua`). Being a priority item does not lock it or change its category.

After them:

Quality (best first), then item class and subclass, then item level (highest first), then name, then stack size (biggest first). Bag and slot break ties, so the order is stable.

## Locked items


- A lock button, left of the search field, turns **lock mode** on and off. In lock mode the window's outline turns red (and back to its own colour afterwards), locked items get a red outline and the other items are greyed out (desaturated and darkened) so the locked ones stand out, and the bottom bar says, in red, "Lock mode: click items to lock or unlock them." (*Mode verrouillage : cliquez sur des objets…*) and takes the whole bar: the money and the zoom buttons are hidden; a message too long for the bar ends with "…". Clicking an item locks it, and clicking a locked item unlocks it. The portrait shows a key (`INV_Misc_Key_01`) instead of the backpack, and empty slots are hidden (with the categories that hold nothing else) until lock mode ends. Lock mode ends when the lock button is clicked again or the window closes. Items keep their place during lock mode, and the window re-sorts as soon as it ends, even with the mouse over it (see [Stable layout](#stable-layout)).
- A lock applies to the **item ID**: every copy of that item is locked, in any slot. Locks are saved **per character** (`GFS_BagsCharDB.locked`).
- Locked items go to a **Locked** category, shown first in the tab of their own category (a locked material in the Materials tab, a locked quest item in the Quests tab, anything else in the Bags tab), whatever bag they are in. Every locked item shows a small lock badge in its top-right corner.
- **Protection:** while a vendor, trade, mail or auction window is open, a click on a locked item in our window is caught and does nothing except show "<item> is locked: unlock it to sell or trade it." in the error area. Picking up a locked item by any other path while such a window is open is undone at once (post-hook on `PickupContainerItem`), and a locked item already on the cursor when such a window opens is put back. Outside those windows, locked items can be used, equipped and moved as usual.
- **The game's "sell all junk" button**: the vendor window's button (`MerchantSellAllJunkButton`) sells every grey item from the server, locked or not. While the bags hold a locked grey item, a cover of ours sits over that button: darkened, with a lock badge, a tooltip, and a click that only shows "You carry a locked grey item (<item>): selling all junk would sell it too. Unlock it, or sell the other grey items one by one." The cover follows locks, bag changes and vendor page changes (`MerchantFrame_Update`). The game's button itself is never disabled or changed, to avoid tainting it. `/gfsbags status` says whether the button was found and the cover is shown.
- **Limits:** the protection covers this window, picked-up items and the game's sell-all-junk button. Another addon's automatic selling (it calls `UseContainerItem` or `C_MerchantFrame.SellAllJunkItems` directly) cannot be stopped. Deleting an item is not blocked.

## Drop anywhere

With an item on the cursor (a split stack, an item from the bank, the mailbox or a trade, or an item picked up in the bags), a click or a drag release on a category title or any empty part of the window puts it in the **first free slot**: the normal bags first (backpack, then bags 1-4), then the special bags (the game refuses an item that does not fit there). Clicking a title with an item on the cursor only drops it, the category is not collapsed. While an item is on the cursor, the bottom bar says "Click to put it in a free slot" in place of the free slots. With no free slot left, "No free slot." is shown in the error area. The dropped item then joins its category at once (see [Stable layout](#stable-layout)).

**In combat**: the game's item moves are protected there, so "drop anywhere" and the sort button (and `/gfsbags sort`) do nothing but show "Not possible in combat." (*Impossible en combat.*), and the item stays on the cursor. A call would only open the game's "action blocked" popup. Dropping an item on a slot itself still works, that being the game's own handling.

**Buttons made before combat**: every slot's item button is created at login, at each bag change and when a combat ends (`UI.PreloadButtons`), never in combat, so a button is never made during a fight: one made then is not initialised properly by the game, and its right-click use (`UseContainerItem`, to equip or use an item) is refused as "action blocked" (reported twice, with the taint log naming `ContainerFrameItemButton_OnClick`). This is the fix other bag addons use; it was not proven to be the only cause. A slot first needed during a fight (logging in mid-combat) still gets its button then, because showing the item matters more.

## Sort button

The button right of the search field (also `/gfsbags sort`) runs the game's own bag cleanup, `C_Container.SortBags`, the function behind the default bags' cleanup button: it merges partial stacks, puts items in their special bags and tidies the bags. Where items sit in the bags does not matter to this window, which sorts by itself. Nothing is ever sorted or merged without a click. When the client has no `C_Container.SortBags`, there is no sort button *(the addon's own stack-merging fallback was removed)*.

- A sort is asked for, so the window re-sorts as the items move, even with the mouse over it: for 3 seconds after the click, extended by 1.5 s at each bag change. Holding an item or lock mode still freeze the layout.

## Stable layout

Re-sorting the grid while the player is clicking would move items under the cursor. For example, right-clicking trash at a vendor would sell a different item on each click. So the layout is **frozen** while any of these is true:

- the mouse is over the window (not right after a click on the sort button, see [Sort button](#sort-button), and not for 1 second after an item leaves the cursor, a split stack or a moved item dropped in the bags: the player moved it on purpose, so it joins its category at once)
- an item is held on the cursor (an item only: a spell or anything else on the cursor does not freeze it)
- lock mode is on

A vendor, bank, trade, mail or auction window no longer freezes the layout *(owner decision: it made the window feel stuck)*. The mouse rule is enough: right-click selling happens with the mouse over the window, so nothing moves under the cursor, and the window re-sorts once the mouse leaves it.

While the layout is frozen, every slot keeps its place and only its contents update: a sold item leaves an empty slot where it was, and a new item appears in the slot it landed in. The window re-sorts within about 0.2 s once nothing holds it frozen. Collapsing a category, resizing the window and reopening the window always lay it out again.

## What the characters own

- **Item tooltips**: under every item of the main tooltip (bags, vendor, quest reward, link under the mouse…) and of a clicked chat link, one line per character that has the item, by name: race icon, a check mark on the logged-in character, first name and surname in the class colour; on the right the count after the icon of its place, `[bag] 8`, or the character's sum first when the item is in several places, `12 ([bag] 8  [bank] 4)`. With two characters or more, a gold "Total" line. Nothing is added for an item nobody has, nor in the comparison tooltips.
- **Places**: bags (keyring included), equipped (worn items and the bags themselves), bank (its slots, its bags and those bags' contents). The ammunition slot is not read: its items are in the bags.
- **Guild bank**: on its own green line below the total, "Guild bank: <name>" (*Banque de guilde : <nom>*), never part of the total: its items are not only the player's. Read while it is open, the tabs the character may see, each asked for once at the opening. A tab that reads as empty may just not have arrived: it is believed only when it is the tab on the screen or when it had items since the opening. Every guild a listed character is in has its line, once.
- **Gold**: with the mouse over the money, a tooltip lists every character's gold, by name, and the total. A held item can still be dropped there.
- **Same ruleset only**: characters of another ruleset (PvE, PvP, RP, RP-PvP, Hardcore) are saved but never shown or added up, since they cannot trade. When the game does not give a ruleset, the character counts with every other one.
- **How fresh**: the logged-in character is always up to date (its bags are read at each change, and again 0.3 s later, since the game may still give an item just sent by mail during the event itself; a read still waiting at logout is done then), its bank and guild bank only as they were last seen, since the game shows them only on the spot. A character is known once it has logged in with the addon.
- **Saved** in `GFS_BagsDB.characters`, by GUID: name, class, race, sex, ruleset, guild, money and, per place, a count per item ID (no link, no history). Guild banks in `GFS_BagsDB.guilds`, per tab; forgetting a character also forgets a guild that had no other known character. A place read with no slot at all is "not loaded" and never replaces what was saved. A secret value is treated as unknown.
- An item is counted by its ID: random suffixes ("of the Bear") are the same item.
- **Search**: from two letters on, below the results of the bags (square icons, usable), three lists: "Bank (n)" (*Banque*), the logged-in character's, then "Other characters (n)" (*Autres personnages*), one row per item and character, then "Guild bank (n)" (*Banque de guilde*), one row per item with all tabs together, a guild counting once however many characters are in it. A row has the item's icon and name in its quality colour, on the right the count with its place's icon, after the character's race icon and name in the second list, after the guild's name in green in the third. Rows are only to read: a click on one shows the item's tooltip, another click or leaving the row hides it *(owner decision: shown by the mouse alone, it covered the list)*; with an item on the cursor, a click drops it in a free slot. Sorted by item name, then character. A list without a row is not shown. The results and the lists collapse like the categories (title or +/- button) and stay so until the search field is cleared. The names are matched by the addon, without case nor accents ("peche" finds "Pêche"), since the game's bag search does not know these items; a name the game had not loaded yet appears a moment later. What the logged-in character wears is not searched.
- Not planned: mail and auctions, currencies (bound to the character on Forever), professions, colour settings, black and white lists.

## Settings page

In the game's options, AddOns -> GFS Bags, also `/gfsbags options` and the addon's entry in the game's add-on menu by the minimap (not in combat: the game blocks it), with the suite's header (CHARTER.md §3):

- "Show in item tooltips how many your characters have, and where", on by default.
- "Hide the game's bar of bags: the equipped bags have a tab in the window", on by default (see [The game's bar of bags](#the-games-bar-of-bags)).
- "Known characters": every saved character, all rulesets, each with a "Forget" button (for a deleted character) except the logged-in one. A forgotten character comes back when it logs in.

## Commands

`/gfsbags` (open or close), `/gfsbags size <24-64>`, `/gfsbags reset` (position and size), `/gfsbags sort` (sort and merge stacks), `/gfsbags options` (the settings page), `/gfsbags status` (the bag windows the addon found, whether they are hooked and shown, the number of bag slots; for diagnosing in game), `/gfsbags dump` (the default bag window's parts and what our window copied), `/gfsbags debug`.

## Blocked actions

When the game refuses a protected function called from our code, or from game code that our code tainted, it shows its "blocked" popup and fires `ADDON_ACTION_FORBIDDEN` or `ADDON_ACTION_BLOCKED` with the addon name and the function name. For our own addon, the chat then says `GFS Bags: The game blocked the function <name>.` (*Le jeu a bloqué la fonction <nom>.*). It changes nothing else: the point is to know which function it was, since the popup does not say.

## Implementation notes

- Files, in load order:
  - `Locales.lua`: in-game strings.
  - `Util.lua`: shared helpers (`ns.Try`, API lookup, error message, tooltip) and the window's sizes, colours and textures.
  - `Money.lua`, `Categories.lua`, `Layout.lua`: pure Lua, no game API, unit-tested.
  - `Bags.lua`: reading the bags through `C_Container` / `C_Item` (older globals as fallback), free slots, drop anywhere.
  - `Locks.lua`: locked items and their protection, including the sell-all-junk cover.
  - `GameBags.lua`: hiding the game's bag windows and following them.
  - `Buttons.lua`: item buttons.
  - `Equipped.lua`: the equipped bags tab, and the game's bar of bags put away.
  - `Window.lua`: the frame and its widgets.
  - `View.lua`: what the window shows and when: tabs, search, layout, lock mode, the stable-layout rules.
  - `Characters.lua`: who owns what, sums and order, without the game API.
  - `Search.lua`: the search in the bank and the other characters, without the game API. `Rows.lua`: its list rows.
  - `Scan.lua`: reads the logged-in character's items and money. `GuildBank.lua`: reads the guild bank. `Owners.lua`: the item and gold tooltips. `Options.lua`: the settings page.
  - `Core.lua`: saved settings, events, the sort button's action. `Commands.lua`: `/gfsbags`, its diagnostics, the add-on menu entry.
- Item buttons are the game's own `ContainerFrameItemButtonTemplate`, one per real (bag, slot), each parented to a holder frame whose ID is its bag. The addon never writes the button's `bagID` field: the game's `GetBagID()` returns it first, and a value written by an addon taints the protected `C_Container.UseContainerItem` called on right-click, which the game then refuses (`ADDON_ACTION_FORBIDDEN`, found in game). Without it, the game takes the bag from the holder's ID. Using the game's button means clicking, dragging, tooltips, selling, linking and splitting stacks behave as in the default bags. Other slot sizes come from scaling the button. If the template cannot be created, a plain item button with the same click handling is used instead.
- The game's button glows on items the client marks "new" (retail-style clients mark every item new at login). The window does not highlight new items yet: the glow (`NewItemTexture`, `BattlepayItemTexture`) and its animations are kept hidden, and closing the window clears the new-item marks (`C_NewItems.ClearAll`), as the default bags do. `/gfsbags status` reports how many glows are still shown.
- Every game API call goes through `ns.Try`, because Forever blocks some APIs (MyForeverJourney found the combat log blocked). A failing call only leaves a value out.

## To check in game

- Equipping, swapping and taking off a bag from the equipped bags tab; that nothing reacts where the game's bar of bags was, and that Edit Mode shows it.
- Using and equipping items from our buttons, in and out of combat (taint, protected actions).
- That the game's hidden bag windows never show or catch clicks, and that bank bags still open where they should.
- Whether `isBound` is filled in by `C_Container.GetContainerItemInfo` on Forever (else `C_Item.IsBound` is used).

- Guild bank tabs that were never clicked.
- That items sent by mail leave the sender's counts (tooltip and search) at once, and stay out of them seen from another character.
- The race icons (`GetRaceAtlas`) and the place icons of the item tooltips; that the bank's containers (`CharacterBankTab_1..n`) give the bank's own slots and its bags; the clickable money bar while an item is held.

## Later

Bank, a "sell all trash" button at vendors, highlighting new items, and reordering, renaming or user-defined categories.
