<#
Fusion-DFM test round on the PC that runs Fusion.

  pc-station\test-round prep      # pull branch, run tests, install add-in + smoke script
  pc-station\test-round smoke     # run the smoke checks inside Fusion through ClaudeBridge (no clicking)
  (or in Fusion: run the add-in, your checks, then Shift+S > Scripts > FusionDFMSmoke)
  pc-station\test-round report    # build docs\field-reports\<date>.md (field_report.py redacts names/paths)
  (review it; add a failure summary at the top)
  pc-station\test-round push      # commit + push docs\field-reports only

Run pc-station\setup once first. Never edits source files.
#>
param(
    [Parameter(Mandatory = $true, Position = 0)][ValidateSet("prep", "smoke", "report", "push")][string]$Step,
    [string]$Branch = "feature/phase2-manufacturing"
)
$ErrorActionPreference = "Stop"

$Repo   = Split-Path $PSScriptRoot -Parent
$Py     = Join-Path $Repo ".venv\Scripts\python.exe"
$LogDir = Join-Path $env:USERPROFILE "FusionDFM\logs"
$Smoke  = Join-Path $LogDir "smoke_report.txt"
$Stamp  = Join-Path $Repo ".venv\.last-prep"

if (-not (Test-Path $Py)) { throw "No venv at $Py. Run pc-station\setup first." }

# Fusion keeps its API folder under one of two names; use whichever exists
$ApiDir = @("Autodesk Fusion", "Autodesk Fusion 360") |
    ForEach-Object { Join-Path $env:APPDATA "Autodesk\$_\API" } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $ApiDir) { throw "No Fusion API folder under $env:APPDATA\Autodesk. Start Fusion once first." }

function Invoke-Native([string]$What) {
    if ($LASTEXITCODE -ne 0) { throw "$What failed (exit $LASTEXITCODE)" }
}

function Invoke-Prep {
    if (git status --porcelain) { throw "Repo has uncommitted changes; commit or discard them first:`n$(git status --short)" }
    git checkout -q $Branch; Invoke-Native "git checkout"
    git pull -q --ff-only origin $Branch; Invoke-Native "git pull"
    Write-Host "== $(git log --oneline -1)"
    & $Py -m pytest -q; Invoke-Native "pytest"
    & $Py scripts\install.py --api-dir $ApiDir; Invoke-Native "install.py"
    (Get-Date).ToString("o") | Set-Content -Encoding utf8 $Stamp
    Write-Host "`nNext: restart Fusion (or stop/run the FusionDFM add-in), run FusionDFMSmoke, then: pc-station\test-round report"
}

function Invoke-Smoke {
    & (Join-Path $PSScriptRoot "fusion-exec.ps1") -File (Join-Path $PSScriptRoot "bridge-smoke.py")
    if ($LASTEXITCODE -ne 0) { throw "Smoke run through ClaudeBridge failed (see above)." }
    Write-Host "`nNext: pc-station\test-round report"
}

function Invoke-Report {
    if (-not (Test-Path $Smoke)) { throw "No smoke report at $Smoke. Run FusionDFMSmoke in Fusion first." }
    if (Test-Path $Stamp) {
        $prep = [datetime](Get-Content $Stamp -Raw).Trim()
        if ((Get-Item $Smoke).LastWriteTime -lt $prep) {
            Write-Warning "smoke_report.txt is older than the last prep ($prep). Did the smoke test run against this install?"
        }
    }

    $name = Get-Date -Format "yyyy-MM-dd"
    $out  = Join-Path $Repo "docs\field-reports\$name.md"
    if (Test-Path $out) { $out = Join-Path $Repo ("docs\field-reports\{0}_{1}.md" -f $name, (Get-Date -Format "HHmm")) }

    & $Py scripts\field_report.py --run-tests --api-dir $ApiDir --out $out; Invoke-Native "field_report.py"
    Write-Host "Report: $out"
    Write-Host "Review it (add a failure summary at the top, check for part/body names), then: pc-station\test-round push"
}

function Invoke-Push {
    if (-not (git status --porcelain -- docs/field-reports)) { throw "Nothing new in docs\field-reports to push." }
    $other = git status --porcelain | Where-Object { $_ -notmatch "docs/field-reports/" }
    if ($other) { Write-Warning "Leaving these other changes uncommitted:`n$($other -join "`n")" }
    git add -- docs/field-reports; Invoke-Native "git add"
    git commit -q -m "Field report $(Get-Date -Format 'yyyy-MM-dd')"; Invoke-Native "git commit"
    git push -q origin $Branch; Invoke-Native "git push"
    Write-Host "Pushed $(git log --oneline -1)"
}

Push-Location $Repo
try {
    switch ($Step) {
        "prep"   { Invoke-Prep }
        "smoke"  { Invoke-Smoke }
        "report" { Invoke-Report }
        "push"   { Invoke-Push }
    }
} finally {
    Pop-Location
}
