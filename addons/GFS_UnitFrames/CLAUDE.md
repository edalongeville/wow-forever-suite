# GFS UnitFrames: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- Run `tools/check.sh GFS_UnitFrames` from the repository root before pushing. Bump `## Version` in `GFS_UnitFrames/GFS_UnitFrames.toc` with every change to `GFS_UnitFrames/`.
- `Classes.lua` is the only place for class data. Check a new spell ID in a Forever database: ranks differ from Classic (Trueshot Aura, Holy Shock).
- `Layout.lua` is the only place for positions and sizes on the addon's frames (party, focus).
- A heal or a dispel is held back for a unit the game says is offline, and for no other reason (`Guard.lua`).
