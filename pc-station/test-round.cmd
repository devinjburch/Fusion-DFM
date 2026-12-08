@echo off
rem Runs test-round.ps1 without changing the machine's PowerShell execution policy.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0test-round.ps1" %*
