<#
One-time setup of a Fusion-DFM clone on the PC that runs Fusion.

  git clone -b feature/phase2-manufacturing https://github.com/devinjburch/Fusion-DFM.git C:\FUSION_DFM\Fusion-DFM
  C:\FUSION_DFM\Fusion-DFM\pc-station\setup

Needs git and uv (winget install --id astral-sh.uv -e). Creates .venv (Python 3.14, the version Fusion bundles),
installs the dev requirements, sets repo-local git settings, runs the tests, and installs the ClaudeBridge add-in
(runs on Fusion startup; lets pc-station\fusion-exec run Python inside Fusion). Safe to re-run; -Recreate rebuilds .venv,
-NoBridge skips the bridge.
#>
param([switch]$Recreate, [switch]$NoBridge)
$ErrorActionPreference = "Stop"

$Repo = Split-Path $PSScriptRoot -Parent
$Venv = Join-Path $Repo ".venv"
$Py   = Join-Path $Venv "Scripts\python.exe"

function Invoke-Native([string]$What) {
    if ($LASTEXITCODE -ne 0) { throw "$What failed (exit $LASTEXITCODE)" }
}

# Windows' 260-character path limit breaks tests and installs from deep folders
if ($Repo.Length -gt 40) {
    Write-Warning "This clone is at a long path ($Repo). Some tests and installs hit Windows' 260-character limit; a short folder such as C:\FUSION_DFM\Fusion-DFM avoids that."
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "git is not on PATH. Install Git for Windows first." }
if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
    throw "uv is not on PATH. Install it with:  winget install --id astral-sh.uv -e  then open a new terminal and run setup again."
}

Push-Location $Repo
try {
    git config core.longpaths true
    # commits from this clone use the GitHub no-reply address (the repo is public); keep an identity already set here
    if (-not (git config --local user.email)) {
        git config user.name devinjburch
        git config user.email 122405282+devinjburch@users.noreply.github.com
    }

    if ($Recreate -and (Test-Path $Venv)) { Remove-Item -Recurse -Force $Venv }
    if (-not (Test-Path $Py)) {
        uv venv --python 3.14 $Venv; Invoke-Native "uv venv"
    }
    uv pip install --python $Py -r requirements-dev.txt; Invoke-Native "uv pip install"

    & $Py -m pytest -q; Invoke-Native "pytest"
} finally {
    Pop-Location
}

if (-not $NoBridge) {
    $api = @("Autodesk Fusion", "Autodesk Fusion 360") |
        ForEach-Object { Join-Path $env:APPDATA "Autodesk\$_\API" } |
        Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $api) {
        Write-Warning "No Fusion API folder under $env:APPDATA\Autodesk; start Fusion once, then run setup again to install ClaudeBridge."
    } else {
        $dest = Join-Path $api "AddIns\ClaudeBridge"
        New-Item -ItemType Directory -Force $dest | Out-Null
        Copy-Item (Join-Path $PSScriptRoot "claude-bridge\ClaudeBridge.py"), (Join-Path $PSScriptRoot "claude-bridge\ClaudeBridge.manifest") $dest -Force
        # keep an existing token so other tools that know it keep working; otherwise make a random one
        $tokenFile = Join-Path $dest "token.txt"
        if (-not (Test-Path $tokenFile)) {
            $bytes = New-Object byte[] 16
            [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
            [IO.File]::WriteAllText($tokenFile, (($bytes | ForEach-Object { $_.ToString("x2") }) -join ""))
        }
        Write-Host "ClaudeBridge installed in $dest (starts with Fusion; restart Fusion or run it once from Shift+S > Add-Ins)."
    }
}

Write-Host "`nSetup done. Each test round: pc-station\test-round prep, then smoke (or run FusionDFMSmoke in Fusion), report, push."
