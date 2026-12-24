@echo off
setlocal
title Valoria Real Vehicles - Install - 157 vehicles
echo Opening the Valoria Discord invite. Joining is optional.
echo https://discord.gg/JAhaAT8bnj
start "" "https://discord.gg/JAhaAT8bnj"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install.ps1"
set "result=%ERRORLEVEL%"
echo.
if not "%result%"=="0" echo Valoria stopped. Read the message above before retrying.
pause
exit /b %result%
