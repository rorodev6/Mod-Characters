@echo off
setlocal
title Mandy Mod Installer
powershell.exe -NoLogo -NoProfile -File "%~dp0Install-Mandy.ps1"
set "result=%errorlevel%"
echo.
if not "%result%"=="0" echo Installation ended with an error. Read the message above.
pause
exit /b %result%
