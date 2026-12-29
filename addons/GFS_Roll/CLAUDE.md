# GFS Roll: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- One file per job (the table in `SPEC.md`); the load order is the one of the `.toc`, which the tests read too.
- The recommendation (`Advice.lua`) only highlights a button: it never rolls for the player (CHARTER.md §1).
- Run `tools/check.sh GFS_Roll` from the repository root before pushing. Bump `## Version` in `GFS_Roll/GFS_Roll.toc` with every change to `GFS_Roll/`.
