@echo off
setlocal
cd /d "%~dp0"
title Minecraft Friends - Adventure+ v1.8
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Minecraft-Friends.ps1"
if errorlevel 1 pause
endlocal
