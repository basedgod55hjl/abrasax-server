@echo off
rem hermes_boot.cmd — the boot-time Hermes builder (non-stop build/upgrade).
rem Runs after the stack + GGUFF bridge are up; pulls the newest queued build
rem instruction from GGUFF\inbox and hands it to a Hermes agent, then loops
rem through the backlog (RAM-gated, one child at a time).
rem Auto-approved mode (operator directive 2026-11-16): no approval prompts.
echo [hermes_boot] %DATE% %TIME% >> C:\ABRASAX\LOGS\hermes_boot.log
set HERMES=C:\Users\lucar\AppData\Local\hermes\hermes-agent\.hermes\bin\hermes.exe
if not exist "%HERMES%" (
  echo [hermes_boot] hermes.exe missing >> C:\ABRASAX\LOGS\hermes_boot.log
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File C:\ABRASAX\SCRIPTS\launchers\hermes_build_boot.ps1 >> C:\ABRASAX\LOGS\hermes_boot.log 2>&1
exit /b 0
