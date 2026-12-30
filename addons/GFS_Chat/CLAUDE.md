# GFS Chat: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- Never run the game's chat code nor write in its tables from the addon, except as SPEC.md "Implementation notes" says: messages Forever hides would then raise errors. No `HookScript` on the chat windows, tabs or input boxes. A message is read only through `ns.Plain`.
- Run `tools/check.sh GFS_Chat` from the repository root before pushing. Bump `## Version` in `GFS_Chat/GFS_Chat.toc` with every change to `GFS_Chat/`.
