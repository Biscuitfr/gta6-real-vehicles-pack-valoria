@echo off
setlocal
title Valoria Real Vehicles - Uninstall - 157 vehicles
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\uninstall.ps1"
set "result=%ERRORLEVEL%"
echo.
if not "%result%"=="0" echo Valoria stopped. Read the message above before retrying.
pause
exit /b %result%
