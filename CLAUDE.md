# Fusion-DFM

Fusion 360 add-in that checks native sheet metal parts against manufacturer rules (SendCutSend, PCBWay, Xometry, a demo profile).
Development and Fusion testing both happen on the owner's Windows PC, in a clone of this repo. Work on `feature/phase2-manufacturing`.

## Setup (once per machine)
- Clone to a **short** path, e.g. `C:\FUSION_DFM\Fusion-DFM`: deep folders break tests and installs with Windows' 260-character path limit.
- `pc-station\setup` creates `.venv` (uv, Python 3.14 to match Fusion's bundled Python), installs `requirements-dev.txt`, sets repo-local git
  settings, runs the tests and installs the ClaudeBridge add-in (below). It needs git and uv. There may be no `python` on PATH: use
  `.venv\Scripts\python.exe`.
- Commits use the owner's GitHub no-reply address (set repo-locally by setup). The repo is public: keep their real email, home-folder
  paths and part/design names out of commits.
- The `.cmd` wrappers exist because Windows' default execution policy blocks `.ps1` files; they bypass it for that one call only.

## Working on the code
- Tests: `.venv\Scripts\python.exe -m pytest -q`. Keep them passing; add tests with engine/profile changes.
- Manufacturer profiles are `manufacturers\*.json`, with source extracts in `manufacturers\sources\`. Rule values must trace to a source;
  see `docs\PROFILES.md` and `docs\MANUFACTURERS.md`. Progress and open items: `docs\PROGRESS.md`.
## Driving Fusion yourself (ClaudeBridge)
The owner wants Claude to test in Fusion without their help. The ClaudeBridge add-in (`pc-station\claude-bridge`, installed by setup,
runs on Fusion startup) accepts Python on `127.0.0.1:8765`, authenticated by the `token.txt` next to the installed add-in, and runs it on
Fusion's main thread. Send code with `pc-station\fusion-exec -File x.py` or `-Code "..."`: it sees `adsk`, `app`, `ui`, `design` and
reports `result` and stdout.
- Use it to open documents, change parameters or the sheet metal rule, and call `fusion_addin` functions (extraction, `bridge.analyze` /
  compare / export, `smoke.run`). `pc-station\bridge-smoke.py` shows how to import the installed add-in's fresh code.
- Never show a modal dialog (`ui.messageBox`, `inputBox`) from bridge code: it blocks Fusion until someone clicks. Calls time out at 300 s.
- The palette's own UI isn't reachable through the bridge. For visual checks (palette rendering, highlights) use computer use if it's
  enabled, otherwise ask the owner.
- Don't change the owner's real designs without saying so: save test variants as copies, or undo parameter changes afterwards.
- If the bridge doesn't answer, Fusion is closed or the add-in isn't running: ask the owner to open Fusion.

## Test round in Fusion
1. `pc-station\test-round prep`: refuses if the clone has uncommitted changes; pulls, runs tests, installs the add-in and FusionDFMSmoke
   (into `%APPDATA%\Autodesk\Autodesk Fusion\API` or the legacy `...\Autodesk Fusion 360\API`, whichever exists).
2. `pc-station\test-round smoke` runs the smoke checks inside Fusion through the bridge. Do the checks from `docs\TESTING.md` / the
   latest checklist in `docs\PROGRESS.md` through the bridge where possible; ask the owner only for what needs eyes or clicks.
   The running FusionDFM add-in keeps its old code until restarted (Shift+S > Add-Ins > FusionDFM > Stop/Run, or restart Fusion).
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
