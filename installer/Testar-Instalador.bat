@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Minecraft-Friends.ps1" -SelfTest
if errorlevel 1 echo AUTOTESTE FALHOU
pause
endlocal
