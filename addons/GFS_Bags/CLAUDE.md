# GFS Bags: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same PR as the change.
- One file per job (see SPEC.md "Implementation notes"); put new code in the file of its feature, not in `Core.lua`.
- Keep logic without the game API in `Categories.lua` / `Layout.lua` / `Money.lua` / `Characters.lua` / `Search.lua`, with busted tests in `spec/`. Call game APIs through `ns.Try` (Forever blocks some of them).
- The test stub (`spec/helpers.lua`) is strict: a widget method it does not know is missing, like on a plain frame of the game. Add a real game method to its no-op list or implement it; never make unknown methods succeed silently.
- Run `tools/check.sh GFS_Bags` from the repository root before pushing. Bump `## Version` in `GFS_Bags/GFS_Bags.toc` with every change to `GFS_Bags/`.
