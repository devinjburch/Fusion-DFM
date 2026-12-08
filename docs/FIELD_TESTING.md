# Field testing on the Fusion PC

Fusion runs only on the PC, so development and testing both happen there, in one clone. Field reports go to `docs\field-reports`.

## One-time
1. Install Git for Windows and uv (`winget install --id astral-sh.uv -e`).
2. Clone to a short path: `git clone -b feature/phase2-manufacturing https://github.com/devinjburch/Fusion-DFM.git C:\FUSION_DFM\Fusion-DFM`
3. `C:\FUSION_DFM\Fusion-DFM\pc-station\setup` (venv with Python 3.14, dev requirements, repo-local git settings, tests).

## Each test round
1. `pc-station\test-round prep`: pulls, runs the tests, installs the add-in and the smoke script.
2. In Fusion: Shift+S → Add-Ins → FusionDFM → Run (tick *Run on Startup*), run your analyses/comparison/export per [TESTING.md](TESTING.md)
   or the latest checklist in [PROGRESS.md](PROGRESS.md), then run **FusionDFMSmoke** (Shift+S → Scripts).
3. `pc-station\test-round report`: runs `scripts\field_report.py --run-tests` into `docs\field-reports\<date>.md`, with environment,
   install check (installed files vs the repo), smoke report, log highlights and tail, recent exports, and test results.
   Design names and home-directory paths are redacted.
4. Open the file, add what you did and saw (steps, expected vs actual), and check for any remaining private names.
5. `pc-station\test-round push` commits and pushes only `docs\field-reports`.

## With Claude Code on the PC
Start it in the clone; `CLAUDE.md` describes this loop. With Fusion open, Claude runs prep, the smoke checks (`test-round smoke`,
through the ClaudeBridge add-in that setup installs) and analyses itself, then writes the report. It asks you only for visual checks
(palette rendering, highlights) unless desktop/computer-use control is enabled.
