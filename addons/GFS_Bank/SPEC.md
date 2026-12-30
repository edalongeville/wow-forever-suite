# GFS Bank: specification

A World of Warcraft: Forever addon (Interface 16001), part of Garzak's Forever Suite. It follows the suite's [charter](../../CHARTER.md).

It keeps the game's bank window and replaces one thing in it: the list of slots, sorted into categories as in GFS Bags. It works on its own, with or without GFS Bags.

## The window

- Everything around the slots is the game's and is left alone: frame, title, tabs on the right, bank bags at the bottom, search field, sort button, money, prompts.
- The list takes the place of the slots, between the search row and the line above the bank bags. The game gives its window a height that depends on the page; the list follows it.
- The list shows **every slot of the shown bank**, all pages at once. The page tabs of one bank therefore show the same list; the tab of the account bank shows the account bank.
- The game's own list stays:
  - when the option is off;
  - while the game shows a message in place of the slots (no slot bought yet, account bank locked);
  - in combat, when a slot has no button of ours yet (the bank was never opened since login, or a bank bag was just added). Buttons made in combat do not work, so none is made; our list comes back when the fight ends.
- The mouse over a bank bag lights its slots, as in the game's list.

## Categories

In this order, each titled `Title (slots)`; an empty category is not shown.

1. Usable quest items, 2. Quest starters, 3. Quest items
4. Bound gear, 5. Made by me (gear with the character's name as its maker), 6. Tradable gear
7. Consumables
8. Materials, one group per kind (Cloth, Leather, Metal & Stone, Herb…, with the game's own names), ordered by title. A kind with a single slot goes in Other, last; when nothing is split the title is Materials.
9. Ammunition (with the free slots of a quiver or ammo pouch), 10. Other
11. Trash: every grey item
12. Special bags (herb bag…): their free slots, titled with their total size
13. Empty slots

- The first category that matches wins; quest items come before trash.
- Items are sorted by quality, then class, item level, name; materials by name.
- The total sell price is at the right of the title, except for quest items and free slots.
- A click on a title folds or unfolds the category (saved per character). The +/- button left of the search field folds all of them, or unfolds all when none is open.

## Search

The game's own field. While it holds text the list is one group, Results, with the matching items only. Folding it is not saved.

## Sorting

- The list sorts itself on every change of the bank. This is only how it is shown: no item is moved.
- It waits while the mouse is over the list or an item is on the cursor. Until then a slot that was emptied stays in its place, empty. An item the player has just dropped is sorted at once.
- The game's sort button still moves the items for real, when the player clicks it.

## Moving items

- Slots are the game's own item buttons: click, drag, split, link and right-click are the game's.
- With an item on the cursor, a click on a title or an empty part of the list puts it in the first free slot (normal bags first, then special bags). Full bank: an error message. In combat: an error message, as the game refuses it.
- An item that can still be refunded loses that in the account bank: the game's own question is asked first, as in its window.

## Options

A page in the game's Settings panel (Options → AddOns → GFS Bank), also opened by `/gfsbank` and by the addon's entry in the game's add-on menu by the minimap (not in combat: the game blocks it). It starts with the suite's header (CHARTER.md §3): **GFS Bank <version>**, a separator, what the addon does, a separator. Then:

- **Sort the bank into categories** (on): off gives the game's own list back, at once.
- **Slot size** (37, from 24 to 64): the preferred size; slots are stretched to fill the width.

Saved in `GFS_BankDB` (account-wide: `enabled`, `slotSize`) and `GFS_BankCharDB` (per character: `collapsed`).

## Commands

- `/gfsbank`: opens the options.
- `/gfsbank help` (or anything else): shows the help.

## Strings

English and French, in `GFS_Bank/Locales.lua`. The kinds of materials are named by the game.

## Implementation notes

- `Locales.lua`: strings. `Util.lua`: helpers, textures, sizes.
- `Money.lua`, `Categories.lua`, `Layout.lua`: logic without the game API, from GFS Bags. `CraftedBy.lua`: reads the maker in an item's tooltip.
- `Bank.lua`: reads the bank, places the held item.
- `Buttons.lua`: one item button per bank slot. `Window.lua`: the scrolling area and the +/- button. `View.lua`: what the list shows and when.
- `GameBank.lua`: the link with the game's window. After the game makes its slots (`BankPanel:GenerateItemSlotsForSelectedTab`, hooked), they are parked under a hidden frame; they go back to the panel when the game's list is wanted.
- `Options.lua`: the settings page. `Core.lua`: saved variables, events, slash command.
- Nothing is written on the game's frames, and `bagID` is never set on our buttons: a value from an addon there makes the game refuse the player's own right-click ("action blocked").

## Not verified in game

Built from the game's published interface code: a right-click on a slot takes the item out of the bank; the exact place of the list, the scroll bar and the +/- button.
