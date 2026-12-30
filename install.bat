@echo off
cd /d "%~dp0"
if not exist "%~dp0scripts\cars.ps1" (echo Extract the whole ZIP first, then open this file from the extracted folder. & echo Extrais d'abord tout le ZIP, puis ouvre ce fichier dans le dossier extrait. & pause & exit /b 1)
echo Opening the Valoria Discord invite. Joining is optional.
echo https://discord.gg/JAhaAT8bnj
start "" "https://discord.gg/JAhaAT8bnj"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\cars.ps1" -Action install
pause
