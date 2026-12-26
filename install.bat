@echo off
cd /d "%~dp0"
echo Opening the Valoria Discord invite. Joining is optional.
echo https://discord.gg/JAhaAT8bnj
start "" "https://discord.gg/JAhaAT8bnj"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\cars.ps1" -Action install
pause
