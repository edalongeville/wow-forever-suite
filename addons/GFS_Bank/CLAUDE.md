# GFS Bank: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- `SPEC.md` is the source of truth for behaviour: update it in the same pull request as the change.
- Run `tools/check.sh GFS_Bank` from the repository root before pushing. Bump `## Version` in `GFS_Bank/GFS_Bank.toc` with every change to `GFS_Bank/`.
- One file per job (see SPEC.md "Implementation notes"); new code goes in the file of its feature, not in `Core.lua`.
- The bank window is the game's: never write a field on `BankFrame`, `BankPanel`, their children or their slots, only call widget methods and `hooksecurefunc`. A test checks it.
- `Categories.lua`, `Layout.lua`, `Money.lua` and `CraftedBy.lua` started as copies from GFS Bags. The addons share no code (CHARTER.md): a fix useful to both is made in both, in two pull requests.
