@echo off
rem Runs fusion-exec.ps1 without changing the machine's PowerShell execution policy.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0fusion-exec.ps1" %*
