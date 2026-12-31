# GFS Buffs: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- Run `tools/check.sh GFS_Buffs` from the repository root before pushing. Bump `## Version` in `GFS_Buffs/GFS_Buffs.toc` with every change to `GFS_Buffs/`.
- Manners (MIT) has the same purpose. Its features may inspire; its code and data are not copied (CHARTER.md §7).
- The spec's stub fails on any change to the secure button in combat: keep it that way.
- When something is wrong in game, ask for `/gfsbuffs status`.
