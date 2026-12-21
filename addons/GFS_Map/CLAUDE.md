# GFS Map: notes for agents

These add to the repository's `CLAUDE.md` and `CHARTER.md`.

- Place names come from the game (`C_Map.GetAreaInfo`), never from the locale tables.
- `SPEC.md` is the source of truth for behaviour: update it in the same PR as the change.
- One file per job (see SPEC.md "Implementation notes"). Every kind of point is a layer (`Layers.lua`, "Adding a layer" in SPEC.md): its data in `Data/`, its rules in `Layers/`; keep `Pins.lua` and `Core.lua` free of layer-specific code. Logic without frames is tested with busted in `spec/`. Call game APIs that Forever may block or lack through `ns.Try`.
- Point data (`GFS_Map/Data/`) is our own or read from the game at run time: never copy another addon's or database's data file or code (Questie and VMaNGOS are GPL, Wowhead forbids bulk reuse). A transport stop new in WoW: Forever keeps `new = true`; say in the PR how its position was checked.
- `GFS_Map/Libs/` holds vendored third-party libraries: do not edit them; update them by copying a newer upstream version, and update `GFS_Map/Libs/README.md`.
- Icons in `GFS_Map/Media/` are drawn by `tools/icons/make_icons.py`, `tools/make_disc.py`, `tools/make_bubble.py` and `tools/make_compass.py` (Pillow); change the scripts, not the images.
- Run `tools/check.sh GFS_Map` from the repository root before pushing. Bump `## Version` in `GFS_Map/GFS_Map.toc` with every change to `GFS_Map/`.
