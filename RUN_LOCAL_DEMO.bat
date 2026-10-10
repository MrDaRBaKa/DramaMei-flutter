@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\local_demo\run_local_demo.ps1"
set "demoExitCode=%errorlevel%"
if not "%demoExitCode%"=="0" pause
exit /b %demoExitCode%
