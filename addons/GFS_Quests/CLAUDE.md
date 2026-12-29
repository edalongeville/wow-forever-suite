# GFS Quests: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- `List.lua` never runs the Lua code of the game's quest list nor writes in its tables (SPEC.md "Implementation notes"): its quest item buttons would be blocked. Widget methods and `hooksecurefunc` only.
- This addon is under the GPL v3, alone in the suite, because `Data.lua` is derived from QuestieDB (CHARTER.md §7). Never copy its code or data into another addon; keep `LICENSE` and `NOTICE.md` in the shipped folder.
- `Data.lua` is generated: change `tools/generate-data.lua`, run it, and put the QuestieDB commit and the date in `NOTICE.md`.
- Run `tools/check.sh GFS_Quests` from the repository root before pushing. Bump `## Version` in `GFS_Quests/GFS_Quests.toc` with every change to `GFS_Quests/`.
