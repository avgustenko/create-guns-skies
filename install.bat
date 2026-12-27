@echo off
chcp 65001 >nul
title Create Guns Skies - client installer
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install-client.ps1" %*
echo.
pause
