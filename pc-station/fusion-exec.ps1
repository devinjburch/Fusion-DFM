<#
Run Python inside the running Fusion through the ClaudeBridge add-in.

  pc-station\fusion-exec -File path\to\snippet.py
  pc-station\fusion-exec -Code "result = app.activeDocument.name"

The snippet sees adsk, app, ui and design, and can set `result`. Prints stdout and result; exits 1 on an error.
#>
param(
    [string]$File,
    [string]$Code,
    [int]$TimeoutSec = 320
)
$ErrorActionPreference = "Stop"

if ($File) { $Code = Get-Content -Raw -Encoding UTF8 $File }
if (-not $Code) { throw "Give -File or -Code." }

$tokenFile = @("Autodesk Fusion", "Autodesk Fusion 360") |
    ForEach-Object { Join-Path $env:APPDATA "Autodesk\$_\API\AddIns\ClaudeBridge\token.txt" } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $tokenFile) { throw "ClaudeBridge is not installed. Run pc-station\setup." }
$token = (Get-Content -Raw $tokenFile).Trim()

try {
    $r = Invoke-RestMethod -Uri "http://127.0.0.1:8765" -Method Post -Headers @{ "X-Token" = $token } `
        -Body ([Text.Encoding]::UTF8.GetBytes($Code)) -ContentType "text/plain; charset=utf-8" -TimeoutSec $TimeoutSec
} catch [System.Net.WebException] {
    throw "No answer from ClaudeBridge on 127.0.0.1:8765. Is Fusion open with the ClaudeBridge add-in running? ($($_.Exception.Message))"
}

if ($r.stdout) { Write-Host $r.stdout.TrimEnd() }
if ($r.ok) {
    if ($r.result -and $r.result -ne "None") { Write-Host "result: $($r.result)" }
    exit 0
}
Write-Host $r.error
exit 1
