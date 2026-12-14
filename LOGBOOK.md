## 2026-12-14

**Asked:** (1) reconstruct what the `restyling` branch was meant to do; (2) analyse the simulation code and check whether superblocks are reset when a simulation restarts.

**Done (read-only analysis, no code changed):**
- `restyling` is a git worktree of `main` (`git worktree list`); it was never merged into `main`.
- Purpose of the branch, from the commits of 2024-09-11 to 2024-12-19: general reorganisation for usability. New `running/` folder replacing `scripts/`, READMEs and user manual, docstrings, new `utilities/create_timetable`, `ismono` replaced by superblocks, CLI tweaks (`-j`), `catch_conflict` disabled.
- Confirmed bug: `resetDynblock` (`simulation/blocks.jl`) does not reset `RN.superblocks` (`isempty`, `trainid`). It matters after a stuck simulation in `multiple_sim`, which leaves superblocks occupied for the following runs.
- Related issues found: `netStatus` ignores superblocks (possible false "stuck" detection); `print_infra` shadows `blk` with a String and would fail (only called by the disabled `catch_conflict`); the `-c` flag now silently does nothing; the "train waits" message takes the wrong branch for blocks without superblock.

**Decisions:** none taken yet. Proposed fix, not applied: reset every `SuperBlock` in `resetDynblock`, and include superblock state in `netStatus`.

**Open questions:** apply the fixes? Test on `running/simdata` with a stuck simulation followed by a normal one.

**Files changed:** `LOGBOOK.md` (new); `repomix-output.xml.gz` (pre-existing, untracked) committed with it.

### Later the same day: fix, tests, merge

**Asked:** apply the superblock reset fix, test the simulation, merge `restyling` into `main`.

**Done:**
- `resetDynblock` (`simulation/blocks.jl`) now also frees every `SuperBlock` (`isempty = true`, `trainid = ""`).
- Tests, all with Julia 1.10.14 (`julia +1.10 --project=environment`):
  - CI test (`tests/data_test/par_test.ini` + `tests/simulation_test.jl`): pass, total delay 560.
  - Default single run on `running/simdata`: 9 trains end, total delay 0.
  - `--multi_simulation -j` with the two delay files: both runs end, total delay 220 each.
  - Targeted regression (script kept outside the repo): superblocks 88 and 99 left occupied by a ghost train, as a stuck run leaves them. With the old reset the next simulation gets stuck; with the new reset it ends with delay 0.
- Julia 1.13.5 (current default) cannot precompile CSV 0.10.15 from the old local `Manifest.toml` (`memhash_seed` not defined in `Base`). The manifest is git-ignored; it was left untouched and the tests were run on 1.10, the version the CI uses.

**Decisions:** Vito decided to apply the fix and merge `restyling` into `main`. Only the reset was fixed; `netStatus`, `print_infra` and the silent `-c` flag are left as they are.

**Open questions:** update the environment for Julia 1.13; fix `netStatus` to include superblocks.

**Files changed:** `simulation/blocks.jl`, `LOGBOOK.md`.

### Merge result

- `restyling` merged into `main` with a merge commit (no fast-forward), not pushed. Only conflict: `README.md`; the `restyling` version was taken and the step `git checkout restyling` removed from the installation instructions.
- CI test repeated on the merged `main` with Julia 1.10: pass, total delay 560.
- The merged `.gitignore` no longer ignores `*.csv`, so three old result files (2023) in `postprocessing/` and `preprocessing/` showed up as untracked. They were added to the local `.git/info/exclude`, not committed and not deleted.
- Left over in the `main` folder, ignored by git: `data/`, `old-README.md`, `scripts/old/`.

### Single folder

- Vito no longer needs two folders: the `restyling` worktree was removed (`git worktree remove`), only `RailwaySimulation/main` is left. Before removing it, the ignored files `running/simdata/par.ini` and `utilities/create_timetable/Test railway.pdf` were copied into `main`; the other ignored files (old `Manifest.toml`, `running/results/`, `tests/out`, `.vscode/`) were discarded.
- The local branch `restyling` is kept (already merged into `main`; also on `origin`).

### Branch cleanup (pushed main to origin, then deleted all other branches, local and remote)

Tips of the deleted branches, to recover with `git branch <name> <sha>` (objects stay in the local repo until garbage collected; GitHub may keep them for a while). Branches marked "merged" had no commits outside `main`.

- GUI: 4406992bb94b25edc82d470293df85ef2eaf4948 (1 commits not in main)
- Version_0.3.4: 636463389ed29d02164c608f234fb898088e66ef (6 commits not in main)
- allAustria: 04925b5be409edeed5c4256879abb7749b85b0f4 (0 commits not in main)
- cascade: 564119a3efad43f9135d29becd7a700bf6095b3b (4 commits not in main)
- rerouting: 945faa102f935ddd2786cb32d75c932b250dff0c (0 commits not in main)
- restyling: 9a2c695f7434bb8c0b5cd56f751750dfb96a24e0 (0 commits not in main)
- trycatch: 1aab0b2f4e86b6abfcf27a2b50f547da76246cf2 (7 commits not in main)

### Manifest files

- `preprocessing/Manifest.toml` was the only Manifest still tracked; removed from the repository (`git rm --cached`, file kept on disk) and `.gitignore` now ignores `Manifest*.toml`.

### Julia 1.13

- Julia 1.13.5 re-resolved the (git-ignored) `environment/Manifest.toml` (CSV 1.3.0, DataFrames 1.8.3, manifest format 2.1). CI test (total delay 560), `running/r` single run and `--multi_simulation -j` (2 runs, delay 220 each) all work with 1.13. The old 1.10 manifest was overwritten; the CI (Julia 1.10.5) resolves its own with `Pkg.instantiate()`.
- The symlinks in `running/simdata/*.csv` (to `utilities/create_timetable/`) were committed with absolute paths into the removed `restyling` folder; Vito had already repointed them to `main`. They are now relative (`../../utilities/create_timetable/...`) so they work in any clone; `trains.csv` link added.

### netStatus includes superblocks

**Asked:** fix `netStatus` to include superblocks.

**Done:** `netStatus` (`simulation/functions.jl`) now appends one line per occupied superblock (`id > 0`): its id and the train holding it. Before, trains inside superblocks were invisible to the stuck check in `simulation()`.

**Tests (Julia 1.13.5):** ad hoc test of `netStatus` (7 checks: an occupied superblock and a change of train change the status, `resetDynblock` and a clean run bring it back to the empty one); CI test 560; single run 0; `--multi_simulation -j` 220 + 220; the superblock-reset regression still behaves as before.

**Limit:** the status records which train holds a superblock, not which of its blocks the train is on. A train that stays inside the same superblock across two consecutive stuck checks (3000 simulated seconds apart), with nothing else changing, still looks stuck. Same granularity as a train sitting in one normal block.

**Files changed:** `simulation/functions.jl`, `LOGBOOK.md`.

### Version 1.0.0

- Vito decided to set the program version to 1.0.0 (was 0.5.0): `ProgramVersion` in `simulation/extern.jl`, the `Version` line of `tests/data_test/par_test.ini` and `par_test_default.ini`, and of the local, git-ignored `running/simdata/par.ini` (the program exits when the ini version differs). CI test and single run pass. The old ini files in `simulation/data/` (0.4.2, git-ignored leftovers) were not touched.

### Tag v1.0.0

- Vito asked to tag the release: annotated tag `v1.0.0` on `main`, pushed to `origin` together with `main`. First tag of the repository.

### print_infra and --catch_conflict

**Asked:** fix `print_infra` and the catch-conflict flag.

**Done:**
- `print_infra` (`simulation/blocks.jl`): the `Block` variable was overwritten by a String before its fields were read; fixed. The station file now also has the `superblock` column, so both output files can be read back with `-b` and `-s`.
- `--catch_conflict` re-enabled in `main.jl` (it only printed a warning and ran nothing). Changes to make it safe:
  - blocks and stations in a superblock no longer raise the conflict exception (`simulation.jl`): they are single-track by construction, adding tracks changes nothing and the loop would never end. There trains wait as in a normal run.
  - errors other than `KeyError` and `exception_blockConflict` are rethrown instead of being treated as conflicts.
  - output goes to the output folder (`blocks_catch.csv`, `stations_catch.csv`, with the date suffix if the timetable is named `xxx-<date>.csv`) instead of the old `../simulation/data/`.
- Help text updated in `parser.jl`; `running/rhelp.txt` regenerated.

**Decision:** "fix the flag" was read as re-enabling the procedure, since `print_infra` is used only by it. Vito to confirm.

**Tests (Julia 1.13.5):**
- CI data with `--catch_conflict`: 2 tracks added (NB-MD-10501, MD-MI-10501), total delay from 560 to 0; a normal run on the saved `blocks_catch.csv`/`stations_catch.csv` gives delay 0.
- Default data with line 10201 turned into one superblock: 84 waits and delay 840 both with and without `--catch_conflict`, no track added, run ends.
- Default data with `-j --catch_conflict`: no conflict, infrastructure unchanged.
- CI test 560, single run 0, `--multi_simulation -j` 220 + 220 unchanged.

**Files changed:** `simulation/blocks.jl`, `simulation/simulation.jl`, `simulation/main.jl`, `simulation/parser.jl`, `running/rhelp.txt`, `LOGBOOK.md`.

### CI workflow

**Asked:** the GitHub workflow fails; write a working one with a correct Julia version.

**Cause:** the workflow pinned Julia 1.10.5, which no longer starts on the current `ubuntu-latest` runner (`libopenlibm.so: cannot enable executable stack`). The failure was in the setup step, before any project code ran.

**Done:** `.github/workflows/simulation_test.yml` rewritten.
- Julia `lts` and `1` (latest stable) instead of the pinned 1.10.5, on `ubuntu-latest` and `macOS-latest`.
- Actions updated: `actions/checkout@v7`, `julia-actions/setup-julia@v3`, `julia-actions/cache@v3` (latest releases, checked with `gh api`).
- Steps: instantiate, test simulation + `tests/simulation_test.jl` (as before), then the default example from `running/` (first call creates `par.ini`, second runs and must give delay 0) and `--multi_simulation -j` (delay folder set in `par.ini` with sed, must give 220 twice).
- The commented-out old steps were removed.
- The steps were run by hand on a fresh clone with Julia 1.13.5 and pass. Not yet pushed, so not yet verified on GitHub.

**Files changed:** `.github/workflows/simulation_test.yml`, `LOGBOOK.md`.

### Project closed

- **Decision:** Vito decided that the project will essentially no longer be maintained. A maintenance-status note was added at the top of `README.md`.
- Everything pushed to `origin/main`, including the `print_infra` / `--catch_conflict` fix and the new CI workflow.
- Left as is: the README installation line says `julia --project=.` while the environment is in `environment/`; the stuck check cannot see movement inside one superblock; the `KeyError` branch of `catch_conflict` was not tested.

**Files changed:** `README.md`, `LOGBOOK.md`.

### Issue #8

- Vito asked to check the only open issue, #8 "check the use of operator !==" (2023). One live use, `configuration/configure.jl:282` in `findBlocks`: `outfile !== ""`. It is the identity comparison; it works for a `String` but would always be true for a `SubString`. Replaced by `!=`. Only a parse check was possible: the configuration step needs the ÖBB data and is not covered by the CI.
- Pushed, issue closed with a comment.

**Files changed:** `configuration/configure.jl`, `LOGBOOK.md`.

### History rewritten

**Asked:** an old commit by a collaborator added a huge number of lines by mistake; clean it up.

**Found:** commit `c7d9109` (2021-12-08, "added return bool to sim.jl for stuck simulations") added 1,916,429 lines, almost all in two Jupyter notebooks saved with their outputs: `preprocessing/train_starts.ipynb` and `preprocessing/.ipynb_checkpoints/train_starts-checkpoint.ipynb` (24 MB each). Both were deleted on 2022-01-04 and lived on only in the history.

**Decision:** Vito decided to rewrite the history and force-push.

**Done:**
- Full copy of the repository before the rewrite: `~/prgs/RailwaySimulation/training-backup-before-rewrite.git` (outside the repo). It also holds the tips of the branches deleted earlier today.
- `git filter-branch --index-filter 'git rm -r --cached --ignore-unmatch ...' --prune-empty --tag-name-filter cat -- main --tags`: the two paths removed from every commit; the four commits that only deleted them became empty and were dropped (644 -> 640 commits).
- Checks: the tree of the new `main` is identical to the old one; no `.ipynb` left in the history; the commit above is now `cf2ca81` with 905 added lines.
- `main` and the tag `v1.0.0` force-pushed to `origin`.

**Consequence:** every commit id from December 2021 on has changed. All commit ids quoted earlier in this logbook, in the comment of issue #8 and in old pull requests refer to the old history (still readable in the backup copy). Existing clones must be cloned again.

**Files changed:** `LOGBOOK.md` (plus the rewritten history).

### History rewritten again: top-level data/ removed

**Asked:** Vito suspected an old commit of his own with real (PAD) data and wanted it out.

**Found:** no file named PAD, but real data of one day of operations (2019-02-04) under the top-level `data/` folder in commits of 2021: `data/04.02.19-noS.csv` (plain timetable, 9601 rows, 394 kB, added and deleted on 2021-08-03) and `data/data.zip` (password-protected zip with the filtered day, timetables, blocks and stations; four versions from 2021-08-05 to 2021-12-13, deleted on 2022-04-14), plus small extracts, a PDF on the data structure and toy/delay files.

**Decision:** Vito decided to remove the whole top-level `data/` folder from the history.

**Done:**
- `git filter-branch --index-filter 'git rm -r --cached --ignore-unmatch -q data' --prune-empty --tag-name-filter cat -- main --tags`. Commits that only touched `data/` became empty and were dropped (641 -> 635 commits before this entry).
- Checks: tree of the new `main` identical to the old one; no path under top-level `data/` left in the history. The local, git-ignored `data/` folder on disk was not touched.
- `main` and the tag `v1.0.0` force-pushed to `origin`. All commit ids changed once more.
- The backup `~/prgs/RailwaySimulation/training-backup-before-rewrite.git` still contains the original history, including these data files.

**Open:** GitHub keeps the old commits reachable through the refs of pull requests #3, #6, #7 and #9 (`refs/pull/*/head`), which cannot be deleted by a push. To remove the data from GitHub's servers, GitHub Support must be asked to delete those refs and garbage-collect the repository.

**Files changed:** `LOGBOOK.md` (plus the rewritten history).

### Tag v1.0.0 moved

- The CI run on `2814f26` passed on all four combinations (Julia lts and 1, ubuntu-latest and macOS-latest). As Vito had asked, the annotated tag `v1.0.0` was moved to that commit and force-pushed. It now includes the `print_infra` / `--catch_conflict` fix, the new CI workflow, the maintenance note in the README and the fix of issue #8.
- An earlier run had been marked as failed only because GitHub never assigned a macOS runner to one job ("The job was not acquired by Runner of type hosted"); the other three jobs had passed.
