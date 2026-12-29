# GFS UnitFrames: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- Run `tools/check.sh GFS_UnitFrames` from the repository root before pushing. Bump `## Version` in `GFS_UnitFrames/GFS_UnitFrames.toc` with every change to `GFS_UnitFrames/`.
- `Classes.lua` is the only place for class data. Check a new spell ID in a Forever database: ranks differ from Classic (Trueshot Aura, Holy Shock).
- The `Layout*.lua` files are the only place for positions and sizes on the addon's frames (party, focus), one per kind of frames. No other file may ask which kind is chosen.
- A click is held back only for a unit that the game says is offline or out of that spell's range (`Guard.lua`). Unknown lets it through: a heal held back wrongly can kill.
