@echo off
rem sircharles.cmd — start the Sir Charles AGI orchestrator (Node) beside the ABRASAX stack.
rem Serves http://127.0.0.1:8787 ; APP_TOKEN lives in C:\abrasax\SIRCHARLES\.env
cd /d C:\abrasax\SIRCHARLES
if not exist ".env" (
  echo [sircharles] .env missing - copy .env.example to .env and set APP_TOKEN first.
  exit /b 1
)
if not exist "node_modules" call npm install
rem keeper: respawns the server on exit and rolls back a broken self-build deploy
node scripts\serve.mjs
