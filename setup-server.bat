@echo off
chcp 65001 >nul
title Create Guns Skies - server installer
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install-server.ps1" %*
echo.
pause
