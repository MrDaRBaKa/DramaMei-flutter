@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\local_api\run_local_api.ps1" %*
set "apiExitCode=%errorlevel%"
if not "%apiExitCode%"=="0" pause
exit /b %apiExitCode%
