$ErrorActionPreference = 'Stop'

if (Get-Process -Name 'vodka','game_scarlett_master','larp' -ErrorAction SilentlyContinue) {
    throw 'GTA VI is currently running. Close the game first before uninstalling.'
}

$defaultGame = 'C:\Games\Grand Theft Auto VI\game'
$inputPath = if (Test-Path -LiteralPath "$defaultGame\levels.rpf") {
    Read-Host "GTA VI 'game' folder [Press Enter for $defaultGame]"
} else {
    Read-Host "Enter path to your GTA VI 'game' folder"
}
$game = if ([string]::IsNullOrWhiteSpace($inputPath)) { $defaultGame } else { $inputPath.Trim().Trim('"') }

foreach ($dir in @('mods', 'mods.real-vehicles-off')) {
    $p = Join-Path $game $dir
    if (Test-Path -LiteralPath $p) {
        Remove-Item -LiteralPath $p -Recurse -Force
        Write-Host "Removed $p" -ForegroundColor Yellow
    }
}

# Restore most recent backup created by install.ps1 if present
$backups = Get-ChildItem -LiteralPath $game -Directory -Filter 'mods-backup-*' -ErrorAction SilentlyContinue | Sort-Object Name -Descending
if ($backups) {
    $latest = $backups[0].FullName
    foreach ($rel in @('vodka\xinput1_4.dll', 'vodka\mods\Kerosene\vehicles_captured.txt')) {
        $src = Join-Path $latest $rel
        if (Test-Path -LiteralPath $src) {
            Copy-Item -LiteralPath $src -Destination (Join-Path $game $rel) -Force
            Write-Host "Restored $rel from $latest" -ForegroundColor Green
        }
    }
} else {
    Write-Host 'No install backup folder found. If you use Kerosene, you may want to re-run Kerosene install.bat to restore its xinput1_4.dll.' -ForegroundColor DarkYellow
}

Write-Host 'Uninstall complete.' -ForegroundColor Green
