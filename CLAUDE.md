# Garzak's Forever Suite: notes for agents

A monorepo of World of Warcraft: Forever addons (Interface 16001), each distributed on its own. Read `CHARTER.md` first: every change must respect it, and a request that would break it is answered with the conflict, not implemented.

## Language
- Issues, pull requests, commit messages, code comments and docs are in English.
- In-game strings have English and French versions, in the addon's `Locales.lua` (see CHARTER.md §6).

## Layout
- One folder per addon: `addons/GFS_<Name>/`.
  - `GFS_<Name>/`: what ships, exactly the folder that goes in `Interface/AddOns/`. Nothing else goes in the release zip.
  - `spec/`: busted tests, run from `addons/GFS_<Name>/`. `spec/helpers.lua` stubs the game API.
  - `SPEC.md`: the source of truth for the addon's behaviour. Update it in the same pull request as the change.
  - `CLAUDE.md`: notes for agents specific to that addon; they add to this file, never override the charter.
  - `.luacheckrc`, `README.md`.
- `shared/`: files shipped as identical copies in `GFS_<Name>/Shared/` of several addons (CHARTER.md §5). Change the one here, raise its `VERSION`, copy it over the others and bump those addons; `tools/check.sh` compares them.
- `tools/`: scripts for the whole repository. `CHARTER.md` and `README.md` (with the roadmap) at the root.

## New addon
- `tools/new-addon.sh <Name>` creates `addons/GFS_<Name>/` following the naming convention, with locales, tests and a SPEC.md to fill in. Write the spec before the features.
- Add the addon to the table in `README.md`.

## Code
- One file per job; new code goes in the file of its feature, not in `Core.lua`.
- Logic without the game API goes in plain files tested with busted. Call game APIs that Forever may block or lack through `ns.Try`; treat secret values as unknown (`ns.Plain`).
- The test stub is strict: a widget method it does not know is missing, like on a plain frame of the game. Add a real game method to its no-op list or implement it; never make unknown methods succeed silently.
- `Locales.lua` exposes `ns.Locales = { enUS = ..., frFR = ... }`; the tests check that every language has the same keys as English.

## Checks and versions
- Run `tools/check.sh [GFS_<Name> ...]` before pushing (luacheck and busted, for every addon when none is named).
- Every change to `addons/GFS_<Name>/GFS_<Name>/` bumps `## Version` in its `.toc` (semantic versioning).
- CI (`.github/workflows/ci.yml`) checks only the addons a pull request touches (`tools/changed-addons.sh`; a change to `tools/` or `.github/` checks them all), and fails a change to an addon's shipped folder whose `## Version` did not change (`tools/check-version.sh`). Run `tools/check-version.sh origin/main GFS_<Name>` to see it locally.
- Releases are GitHub releases tagged `GFS_<Name>/v<x.y.z>`, installed by the MyForeverJourney companion. Not published on CurseForge. To release: run the *Release* workflow from the Actions tab on `main` and pick the addon; it checks, zips (`tools/package.sh`) the shipped folder as `GFS_<Name>-v<x.y.z>.zip` and creates the release. It refuses a version that was already released.
- `tools/new-addon.sh` adds the new addon to the Release workflow's list; CI fails when that list and `addons/` differ.

## Pull requests
- One addon per pull request, unless the change is to the whole repository (tools, CI, charter).
- Pull requests are squash-merged.
