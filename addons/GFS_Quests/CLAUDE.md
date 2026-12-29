# GFS Quests: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- `List.lua` never runs the Lua code of the game's quest list nor writes in its tables (SPEC.md "Implementation notes"): its quest item buttons would be blocked. Widget methods and `hooksecurefunc` only.
- QuestieDB's data is never copied here (CHARTER.md §7); `QuestieData.lua` reads the addon when the player has it, and everything must work without it.
- Run `tools/check.sh GFS_Quests` from the repository root before pushing. Bump `## Version` in `GFS_Quests/GFS_Quests.toc` with every change to `GFS_Quests/`.
