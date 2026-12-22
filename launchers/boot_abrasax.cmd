@echo off
rem ABRASAX boot chain (logon task AbrasaxStackBoot) — idempotent, no models.
rem 1) canonical stack starter (supervisor, build loop, ops monitor, HUD)
rem 2) resurrect watchdog (the no-one-dies layer; starts pinner/keeper/overlay/...)
rem 3) GGUFF loop on the local resident model (google/gemma-4-12b, run.cmd)
echo [boot_abrasax] %DATE% %TIME% >> C:\ABRASAX\LOGS\boot_abrasax.log
powershell -NoProfile -ExecutionPolicy Bypass -File C:\ABRASAX\SCRIPTS\launchers\start_abrasax_stack.ps1 -NoModels -Quiet >> C:\ABRASAX\LOGS\boot_abrasax.log 2>&1
start "" /min powershell -NoProfile -Command "Start-Process -FilePath 'C:\abrasax\.venv\Scripts\pythonw.exe' -ArgumentList 'C:\abrasax\SCRIPTS\automation\abrasax_watchdog_align.py' -WorkingDirectory 'C:\abrasax' -WindowStyle Hidden"
start "" /min cmd /c C:\ABRASAX\GGUFF\run.cmd
rem 4) GGUFF->Hermes prompt bridge + nosey self-editor (detached, RAM-gated)
start "" /min powershell -NoProfile -Command "Start-Process -FilePath 'C:\abrasax\PYTHON\.venv_gui\Scripts\pythonw.exe' -ArgumentList 'C:\abrasax\GGUFF\prompt_bridge.py' -WorkingDirectory 'C:\abrasax' -WindowStyle Hidden"
start "" /min powershell -NoProfile -Command "Start-Process -FilePath 'C:\abrasax\PYTHON\.venv_gui\Scripts\pythonw.exe' -ArgumentList 'C:\abrasax\SCRIPTS\automation\nosey_reader.py' -WorkingDirectory 'C:\abrasax' -WindowStyle Hidden"
rem 5) boot-time Hermes builder (auto-approved, non-stop build/upgrade)
start "" /min cmd /c C:\ABRASAX\SCRIPTS\launchers\hermes_boot.cmd
exit /b 0
