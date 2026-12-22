$ErrorActionPreference = 'Stop'
$RepoSlug = 'Politohh/gta6-real-vehicles-pack'
$BaseUrl  = "https://github.com/$RepoSlug/releases/latest/download"

Write-Host '======================================================' -ForegroundColor Cyan
Write-Host '  GTA VI Real Vehicles Pack (157 Vehicles) Installer'  -ForegroundColor Cyan
Write-Host '======================================================' -ForegroundColor Cyan
Write-Host ''

if (Get-Process -Name 'vodka','game_scarlett_master','larp' -ErrorAction SilentlyContinue) {
    throw 'GTA VI is currently running. Please close the game first (Vodka Launcher can stay open).'
}

$defaultGame = 'C:\Games\Grand Theft Auto VI\game'
if (Test-Path -LiteralPath "$defaultGame\levels.rpf") {
    $inputPath = Read-Host "GTA VI 'game' folder [Press Enter for $defaultGame]"
    $game = if ([string]::IsNullOrWhiteSpace($inputPath)) { $defaultGame } else { $inputPath.Trim().Trim('"') }
} else {
    $game = (Read-Host "Enter path to your GTA VI 'game' folder (the folder containing levels.rpf)").Trim().Trim('"')
}

if (!(Test-Path -LiteralPath "$game\levels.rpf") -or !(Test-Path -LiteralPath "$game\packs.rpf")) {
    throw "Could not find levels.rpf and packs.rpf inside: $game"
}

$expectedLevelsSize = 76155065056L
$actualLevelsSize   = (Get-Item -LiteralPath "$game\levels.rpf").Length
if ($actualLevelsSize -ne $expectedLevelsSize) {
    Write-Host "WARNING: Your levels.rpf size ($actualLevelsSize bytes) does not match clean GTA VI 1.0.2.1 ($expectedLevelsSize bytes)." -ForegroundColor Red
    Write-Host 'OpenSix Lite may refuse to mount the overlay on a different game build or modified levels.rpf.' -ForegroundColor DarkYellow
}

$vodka = $null
foreach ($candidate in @((Join-Path $env:LOCALAPPDATA 'VODKA'), (Join-Path $game 'vodka'))) {
    if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate 'vodka.exe'))) {
        $vInput = Read-Host "Vodka folder [Press Enter for $candidate]"
        $vodka = if ([string]::IsNullOrWhiteSpace($vInput)) { $candidate } else { $vInput.Trim().Trim('"') }
        break
    }
}
if (-not $vodka) {
    $vodka = (Read-Host "Enter path to your Vodka folder (the folder containing vodka.exe, e.g. $env:LOCALAPPDATA\VODKA)").Trim().Trim('"')
}
if (!(Test-Path -LiteralPath (Join-Path $vodka 'vodka.exe'))) {
    throw "Could not find vodka.exe inside: $vodka. Install Vodka first."
}

$tmp = Join-Path (Split-Path -Parent $PSScriptRoot) 'temp-download'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

function Get-ReleaseFile([string]$Name) {
    $dst = Join-Path $tmp $Name
    Write-Host "Downloading $Name..." -ForegroundColor Yellow
    & curl.exe -L --fail --retry 3 --progress-bar -o $dst "$BaseUrl/$Name"
    if ($LASTEXITCODE -ne 0) { throw "Failed to download $Name (curl exit $LASTEXITCODE)" }
    return $dst
}

function Confirm-Sha256([string]$Path, [string]$Expected) {
    $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpper()
    if ($actual -ne $Expected.ToUpper()) {
        throw "Checksum mismatch on $(Split-Path -Leaf $Path): expected $Expected, got $actual"
    }
}

$sumsPath = Get-ReleaseFile 'SHA256SUMS.txt'
$sums = @{}
foreach ($line in Get-Content -LiteralPath $sumsPath) {
    if ($line -match '^([0-9A-Fa-f]{64})\s+(.+)$') {
        $sums[$Matches[2].Trim()] = $Matches[1].ToUpper()
    }
}

$p1   = Get-ReleaseFile 'levels.o6tail.part1'
Confirm-Sha256 $p1 $sums['levels.o6tail.part1']

$p2   = Get-ReleaseFile 'levels.o6tail.part2'
Confirm-Sha256 $p2 $sums['levels.o6tail.part2']

$zip  = Get-ReleaseFile 'pack-extras.zip'
Confirm-Sha256 $zip $sums['pack-extras.zip']

# Backup existing xinput1_4.dll and vehicles_captured.txt if present
$stamp  = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = Join-Path $game "mods-backup-$stamp"
$backedUp = $false
foreach ($rel in @('xinput1_4.dll', 'mods\Kerosene\vehicles_captured.txt')) {
    $src = Join-Path $vodka $rel
    if (Test-Path -LiteralPath $src) {
        $dst = Join-Path $backup $rel
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
        Copy-Item -LiteralPath $src -Destination $dst -Force
        $backedUp = $true
    }
}
if ($backedUp) {
    Write-Host "Backed up previous loader/vehicle list to: $backup" -ForegroundColor Gray
}

# Reassemble levels.o6tail directly into game\mods\levels.o6tail
$modsDir = Join-Path $game 'mods'
New-Item -ItemType Directory -Force -Path $modsDir | Out-Null
$levelsOut = Join-Path $modsDir 'levels.o6tail'
Write-Host 'Reassembling levels.o6tail (~3.58 GB)...' -ForegroundColor Yellow
$outStream = [IO.File]::Create($levelsOut)
try {
    foreach ($part in @($p1, $p2)) {
        $inStream = [IO.File]::OpenRead($part)
        try { $inStream.CopyTo($outStream, 4 * 1024 * 1024) } finally { $inStream.Dispose() }
    }
} finally {
    $outStream.Dispose()
}
Write-Host 'Verifying reassembled levels.o6tail SHA-256...' -ForegroundColor Yellow
Confirm-Sha256 $levelsOut $sums['levels.o6tail']

# Extract pack-extras.zip
$extractDir = Join-Path $tmp 'extras'
if (Test-Path -LiteralPath $extractDir) { Remove-Item -LiteralPath $extractDir -Recurse -Force }
Expand-Archive -LiteralPath $zip -DestinationPath $extractDir -Force

foreach ($rel in @('mods\packs.o6tail','mods\levels.o6meta','mods\packs.o6meta','mods\opensix-lite.txt','mods\e60.engine')) {
    $src = Join-Path $extractDir $rel
    $dst = Join-Path $game $rel
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null
    Copy-Item -LiteralPath $src -Destination $dst -Force
    Confirm-Sha256 $dst $sums[$rel.Replace('\','/')]
}

# Sync base-archive LastWriteTime (offset 0x10) in .o6meta to this machine's levels.rpf / packs.rpf
foreach ($name in @('levels', 'packs')) {
    $rpfPath  = Join-Path $game "$name.rpf"
    $metaPath = Join-Path $modsDir "$name.o6meta"
    $ft       = (Get-Item -LiteralPath $rpfPath).LastWriteTimeUtc.ToFileTimeUtc()
    $bytes    = [IO.File]::ReadAllBytes($metaPath)
    [Array]::Copy([BitConverter]::GetBytes([int64]$ft), 0, $bytes, 16, 8)
    [IO.File]::WriteAllBytes($metaPath, $bytes)
}
Write-Host 'Synced overlay metadata timestamps to your local levels.rpf / packs.rpf.' -ForegroundColor Green

# Install OpenSix Lite loader into the actual Vodka directory (next to vodka.exe)
$srcDll = Join-Path $extractDir 'vodka\xinput1_4.dll'
$dstDll = Join-Path $vodka 'xinput1_4.dll'
Copy-Item -LiteralPath $srcDll -Destination $dstDll -Force
Confirm-Sha256 $dstDll $sums['vodka/xinput1_4.dll']

$keroseneDir = Join-Path $vodka 'mods\Kerosene'
if (Test-Path -LiteralPath $keroseneDir) {
    $srcAlias = Join-Path $extractDir 'vodka\mods\Kerosene\vehicles_captured.txt'
    $dstAlias = Join-Path $keroseneDir 'vehicles_captured.txt'
    Copy-Item -LiteralPath $srcAlias -Destination $dstAlias -Force
    Confirm-Sha256 $dstAlias $sums['vodka/mods/Kerosene/vehicles_captured.txt']
    Write-Host 'Installed 157-vehicle Kerosene spawn list.' -ForegroundColor Green
} else {
    Write-Host 'Note: Kerosene folder not found; skipped vehicles_captured.txt (all 157 cars still work in traffic/spawns).' -ForegroundColor DarkYellow
}

# Clean up temp downloads
Remove-Item -LiteralPath $tmp -Recurse -Force

Write-Host ''
Write-Host 'SUCCESS! All 157 real-world vehicles are installed and verified.' -ForegroundColor Green
Write-Host 'Tip: In Vodka settings, set Vehicle HD Count to 8-16 so nearby cars stay in full HD.' -ForegroundColor Cyan
Write-Host 'You can now launch GTA VI through Vodka.' -ForegroundColor Green
