# GFS EscortWarning: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- One file per job (see SPEC.md "Implementation notes"); put new code in the file of its feature, not in `Core.lua`.
- Keep logic without the game API in `Detect.lua` / `Readiness.lua` (`Summarize`), with busted tests in `spec/`. Call game APIs through `ns.Try` (Forever blocks some of them).
- Run `tools/check.sh GFS_EscortWarning` from the repository root before pushing. Bump `## Version` in `GFS_EscortWarning/GFS_EscortWarning.toc` with every change to `GFS_EscortWarning/`.
