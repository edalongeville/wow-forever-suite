# GFS Bank

Part of [Garzak's Forever Suite](../../README.md). Sorts the bank into titled, collapsible categories, inside the game's own bank window.

## Features

- The game's bank window stays as it is: its frame, its tabs on the right, its bank bags at the bottom, its search field and its sort button. Only the list of slots changes
- One list for the whole bank, all pages at once, sorted by itself into categories: quest items, gear, consumables, materials (cloth, leather, herbs… each in its own group), ammunition, other, trash (with its sell value), empty slots
- Each category folds with a click on its title (remembered for each character); a button beside the search field folds or unfolds them all
- The search shows only the matching items, in one group
- A scroll bar, like the one of GFS Bags, only when the categories do not fit
- Items never move under the mouse: the list sorts itself again once the mouse has left it
- Drop an item anywhere on the list to put it in the first free slot
- The account bank works the same way
- Settings: the size of the slots, and a switch back to the game's own list

`/gfsbank` in game opens the settings. Behaviour in detail: [SPEC.md](SPEC.md).
