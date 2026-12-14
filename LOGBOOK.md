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
