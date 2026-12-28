@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Iniciar-Lite.ps1" %*
set "LiteExitCode=%ERRORLEVEL%"
echo.
pause
exit /b %LiteExitCode%
