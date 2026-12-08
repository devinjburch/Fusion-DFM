# Fusion-DFM

Fusion 360 add-in that checks native sheet metal parts against manufacturer rules (SendCutSend, PCBWay, Xometry, a demo profile).
Development and Fusion testing both happen on the owner's Windows PC, in a clone of this repo. Work on `feature/phase2-manufacturing`.

## Setup (once per machine)
- Clone to a **short** path, e.g. `C:\FUSION_DFM\Fusion-DFM`: deep folders break tests and installs with Windows' 260-character path limit.
- `pc-station\setup` creates `.venv` (uv, Python 3.14 to match Fusion's bundled Python), installs `requirements-dev.txt`, sets repo-local git
  settings and runs the tests. It needs git and uv. There may be no `python` on PATH: use `.venv\Scripts\python.exe`.
- Commits use the owner's GitHub no-reply address (set repo-locally by setup). The repo is public: keep their real email, home-folder
  paths and part/design names out of commits.
- The `.cmd` wrappers exist because Windows' default execution policy blocks `.ps1` files; they bypass it for that one call only.

## Working on the code
- Tests: `.venv\Scripts\python.exe -m pytest -q`. Keep them passing; add tests with engine/profile changes.
- Manufacturer profiles are `manufacturers\*.json`, with source extracts in `manufacturers\sources\`. Rule values must trace to a source;
  see `docs\PROFILES.md` and `docs\MANUFACTURERS.md`. Progress and open items: `docs\PROGRESS.md`.
- Fusion can't be driven from here: the owner runs the add-in and the smoke script and reports what they see.

## Test round in Fusion
1. `pc-station\test-round prep`: refuses if the clone has uncommitted changes; pulls, runs tests, installs the add-in and FusionDFMSmoke
   (into `%APPDATA%\Autodesk\Autodesk Fusion\API` or the legacy `...\Autodesk Fusion 360\API`, whichever exists).
2. **Owner, in Fusion:** Shift+S > Add-Ins > FusionDFM > Run (tick *Run on Startup*), do the checks from `docs\TESTING.md` /
   the latest checklist in `docs\PROGRESS.md`, then Shift+S > Scripts > FusionDFMSmoke. Wait for them.
3. `pc-station\test-round report`: writes `docs\field-reports\<date>.md` via `scripts\field_report.py --run-tests` (it redacts design
   names and home paths). Then read it with `~\FusionDFM\logs\smoke_report.txt`, `fusion_dfm.log` and any CSVs in `~\FusionDFM\reports`,
   and add a "Summary of failures" at the top: each non-OK item, defect or expected (check `docs\TESTING.md` and the code first),
   and what the round did not cover. Check again for private names (body names in log lines can slip through).
4. `pc-station\test-round push` commits and pushes only `docs\field-reports`.

## Known quirks
- `NEEDS_REVIEW (F0/U0)` for a manufacturer means no verified rule applied: not a failure.
- Fusion's generic material name `Steel` matches no SendCutSend material, so with material on auto most SendCutSend rules are NEEDS_REVIEW.
  Pick e.g. *Mild Steel* in the palette. The smoke script's `compare_all` always uses auto material.
- Smoke `export_report` writes to a temp dir; *Export* in the palette exports the most recent results (single analysis or compare).
- `results_display` WARNs unless the palette was opened (*Check Manufacturability*) before the smoke script ran.
- The add-in's manifest has `runOnStartup: false`: after a Fusion restart or update it is off until run again (or *Run on Startup* is ticked).
