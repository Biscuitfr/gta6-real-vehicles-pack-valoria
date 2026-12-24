# Windows PowerShell 5.1. Shared pack operations, based on Politohh's installer.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ReleaseUrl = 'https://github.com/Politohh/gta6-real-vehicles-pack/releases/download/v1.0.0-wip'
$PackFiles = @('levels.o6tail','packs.o6tail','levels.o6meta','packs.o6meta','opensix-lite.txt','e60.engine')
$LoaderKey = 'vodka/xinput1_4.dll'
$ListKey = 'vodka/mods/Kerosene/vehicles_captured.txt'
$Sizes = [ordered]@{
    'levels.o6tail.part1' = 1790623080
    'levels.o6tail.part2' = 1790623080
    'pack-extras.zip' = 128973936
}
$Hashes = @{}
foreach ($line in Get-Content -LiteralPath (Join-Path $PSScriptRoot 'payload.sha256')) {
    if ($line -notmatch '^([A-F0-9]{64})  (.+)$') { throw 'Invalid payload checksum manifest.' }
    $Hashes[$Matches[2]] = $Matches[1]
}

function Assert-Closed {
    if (Get-Process -Name 'vodka','game_scarlett_master','larp' -ErrorAction SilentlyContinue) {
        throw 'Close GTA VI and Vodka before changing the pack.'
    }
}

function Assert-LocalPath([string]$Path) {
    $current = [IO.Path]::GetFullPath($Path)
    while ($current) {
        if (Test-Path -LiteralPath $current) {
            $item = Get-Item -LiteralPath $current -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Link or junction not supported: $current"
            }
        }
        $current = [IO.Path]::GetDirectoryName($current)
    }
}

function Read-Folder([string]$Label, [string]$Default, [string[]]$Required) {
    $prompt = $Label
    if ($Default) { $prompt += " [Enter for $Default]" }
    $value = (Read-Host $prompt).Trim().Trim('"')
    if (-not $value) { $value = $Default }
    if ($value -notmatch '^[A-Za-z]:[\\/]') { throw "Enter the full local path for $Label." }
    $value = [IO.Path]::GetFullPath($value)
    Assert-LocalPath $value
    foreach ($name in $Required) {
        if (-not [IO.File]::Exists((Join-Path $value $name))) { throw "Missing $name in $value" }
    }
    return $value
}

function Get-Digest([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

function Assert-Digest([string]$Path, [string]$Expected) {
    if (-not $Expected -or (Get-Digest $Path) -ne $Expected) {
        throw "Unexpected SHA-256 for $Path. File left untouched."
    }
}

function Get-Download([string]$Cache, [string]$Name) {
    $path = Join-Path $Cache $Name
    Assert-LocalPath $path
    $size = $Sizes[$Name]
    $curl = Join-Path $env:SystemRoot 'System32\curl.exe'
    if (-not [IO.File]::Exists($curl)) { throw 'Windows curl.exe is required.' }
    $have = if ([IO.File]::Exists($path)) { (Get-Item -LiteralPath $path).Length } else { 0 }
    if ($have -gt $size) { throw "Oversized cache file. Move it aside and retry: $path" }
    if ($have -lt $size) {
        Write-Host "Downloading $Name ($have of $size bytes cached)..." -ForegroundColor Cyan
        & $curl -q --proto '=https' --proto-redir '=https' -fL --retry 3 --connect-timeout 30 --progress-bar -C - -o $path "$ReleaseUrl/$Name"
        if ($LASTEXITCODE -ne 0) { throw "Download interrupted (curl $LASTEXITCODE). Run install.bat again to resume." }
    }
    if ((Get-Item -LiteralPath $path).Length -ne $size) { throw "Incomplete download: $Name. Retry to resume." }
    if ((Get-Digest $path) -ne $Hashes[$Name]) {
        throw "Bad checksum. Move this cache file aside and retry: $path"
    }
}

function New-StagedPack([string]$Cache, [string]$Stage, [string]$Game) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $tail = Join-Path $Stage 'levels.o6tail'
    $output = [IO.File]::Open($tail, 'CreateNew', 'Write', 'None')
    try {
        foreach ($part in 'levels.o6tail.part1','levels.o6tail.part2') {
            $source = [IO.File]::OpenRead((Join-Path $Cache $part))
            try { $source.CopyTo($output, 4194304) } finally { $source.Dispose() }
        }
    } finally { $output.Dispose() }
    Assert-Digest $tail $Hashes['levels.o6tail']
    $zip = [IO.Compression.ZipFile]::OpenRead((Join-Path $Cache 'pack-extras.zip'))
    try {
        $keys = @($PackFiles | Where-Object { $_ -ne 'levels.o6tail' } | ForEach-Object { "mods/$_" })
        foreach ($key in ($keys + @($LoaderKey, $ListKey))) {
            $entry = @($zip.Entries | Where-Object { $_.FullName.Replace('\','/') -eq $key })
            if ($entry.Count -ne 1) { throw "Missing or duplicate entry: $key" }
            $file = Join-Path $Stage ([IO.Path]::GetFileName($key))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry[0], $file, $false)
            Assert-Digest $file $Hashes[$key]
        }
    } finally { $zip.Dispose() }
    foreach ($base in 'levels','packs') {
        $meta = Join-Path $Stage "$base.o6meta"
        $bytes = [IO.File]::ReadAllBytes($meta)
        $time = [IO.File]::GetLastWriteTimeUtc((Join-Path $Game "$base.rpf")).ToFileTimeUtc()
        [Array]::Copy([BitConverter]::GetBytes([long]$time), 0, $bytes, 16, 8)
        [IO.File]::WriteAllBytes($meta, $bytes)
    }
}

# Both metadata files contain a per-install timestamp at offset 16.
$Normalized = @{
    'levels.o6meta' = '1F1FD8E18749C0358E5DDDB51BD2BD367DFE9C879BA6409E1196649A52E2C387'
    'packs.o6meta' = 'D9B20F0C348F958B2F39B565EA0544C87F5AF6410F7E7D46C275D4397AD7F0EE'
}

function Assert-Overlay([string]$Folder) {
    foreach ($name in $PackFiles) {
        $path = Join-Path $Folder $name
        Assert-LocalPath $path
        if (-not [IO.File]::Exists($path)) { throw "Incomplete pack. Missing $path" }
        if ($Normalized.ContainsKey($name)) {
            if ((Get-Item -LiteralPath $path).Length -ne 168) { throw "Unexpected metadata size: $path" }
            $data = [IO.File]::ReadAllBytes($path)
            [Array]::Clear($data, 16, 8)
            $sha = [Security.Cryptography.SHA256]::Create()
            try { $actual = [BitConverter]::ToString($sha.ComputeHash($data)).Replace('-','') }
            finally { $sha.Dispose() }
            if ($actual -ne $Normalized[$name]) { throw "Unrecognized metadata: $path" }
        } else {
            $key = if ($name -eq 'levels.o6tail') { $name } else { "mods/$name" }
            Assert-Digest $path $Hashes[$key]
        }
    }
}

# A journal keeps file moves reversible until all checks pass. No folder is deleted recursively.
function Move-PackFile($Journal, [string]$Source, [string]$Destination) {
    Assert-LocalPath $Source
    Assert-LocalPath $Destination
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Destination)) | Out-Null
    [IO.File]::Move($Source, $Destination)
    $Journal.Push(@{From=$Source; To=$Destination})
}

function Undo-PackMoves($Journal) {
    while ($Journal.Count) {
        $item = $Journal.Pop()
        try {
            if ($item.From) { [IO.File]::Move($item.To, $item.From) }
            else { [IO.File]::Delete($item.To) }
        } catch { Write-Warning "Manual recovery required for $($item.To): $_" }
    }
}

function Copy-PackFile($Journal, [string]$Source, [string]$Destination, [string]$Expected) {
    Assert-LocalPath $Destination
    [IO.File]::Copy($Source, $Destination, $false)
    $Journal.Push(@{From=$null; To=$Destination})
    Assert-Digest $Destination $Expected
}

function Install-Pack([string]$Game, [string]$Vodka, [string]$Cache) {
    $mods = Join-Path $Game 'mods'
    $off = Join-Path $Game 'mods.real-vehicles-off'
    $marker = Join-Path $Game '.valoria-157.json'
    if (Test-Path -LiteralPath $marker) { throw 'Valoria is already installed. Use toggle.bat or uninstall.bat.' }
    foreach ($dir in $mods,$off) {
        Assert-LocalPath $dir
        foreach ($name in $PackFiles) {
            if (Test-Path -LiteralPath (Join-Path $dir $name)) {
                throw "Existing overlay in $dir. No files replaced. Use toggle.bat or uninstall your previous pack first."
            }
        }
    }
    $list = Join-Path $Vodka 'mods\Kerosene\vehicles_captured.txt'
    $loader = Join-Path $Vodka 'xinput1_4.dll'
    $withList = [IO.Directory]::Exists([IO.Path]::GetDirectoryName($list))
    $targets = [ordered]@{loader=$loader}
    if ($withList) {
        if (Test-Path -LiteralPath "$list.real-vehicles-off") { throw 'Found a disabled Kerosene list. Check the previous installation.' }
        $targets['list'] = $list
    }
    $state = @{version=1; vodka=$Vodka; withList=$withList; loader=''; list=''}
    foreach ($path in $targets.Values) {
        Assert-LocalPath $path
        if (Test-Path -LiteralPath "$path.valoria-backup") { throw "Existing backup found for $path. Keep it safe and check the previous installation." }
    }
    Assert-LocalPath $Cache
    [IO.Directory]::CreateDirectory($Cache) | Out-Null
    foreach ($name in $Sizes.Keys) { Get-Download $Cache $name }
    $stage = Join-Path $Game ('.valoria-stage-' + [guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($stage) | Out-Null
    $journal = New-Object System.Collections.Stack
    try {
        Write-Host 'Assembling and checking the overlay before installation...'
        New-StagedPack $Cache $stage $Game
        Assert-Overlay $stage
        Assert-Closed
        foreach ($key in $targets.Keys) {
            $path = $targets[$key]
            if ([IO.File]::Exists($path)) {
                $state[$key] = Get-Digest $path
                Move-PackFile $journal $path "$path.valoria-backup"
            }
            $hashKey = if ($key -eq 'list') { $ListKey } else { $LoaderKey }
            Copy-PackFile $journal (Join-Path $stage ([IO.Path]::GetFileName($path))) $path $Hashes[$hashKey]
        }
        foreach ($name in $PackFiles) {
            Move-PackFile $journal (Join-Path $stage $name) (Join-Path $mods $name)
        }
        $json = Join-Path $stage 'state.json'
        [IO.File]::WriteAllText($json, ($state | ConvertTo-Json))
        Move-PackFile $journal $json $marker
    } catch {
        Undo-PackMoves $journal
        throw
    } finally {
        foreach ($name in ($PackFiles + @('xinput1_4.dll','vehicles_captured.txt','state.json'))) {
            try { [IO.File]::Delete((Join-Path $stage $name)) } catch { Write-Warning "Check staging file: $name" }
        }
        try { [IO.Directory]::Delete($stage, $false) } catch { Write-Warning "Check staging folder: $stage" }
    }
    foreach ($name in $Sizes.Keys) {
        try { [IO.File]::Delete((Join-Path $Cache $name)) } catch { Write-Warning "Cached file retained: $name" }
    }
    Write-Host 'Valoria 157-vehicle overlay installed. Base game archives were not modified.' -ForegroundColor Green
    if ($withList) { Write-Host 'Kerosene vehicle list installed.' }
    else { Write-Host 'Kerosene not detected. Skipped the optional menu list.' }
    Write-Host 'Tip: try Vehicle HD Count 8-16 in Vodka, depending on VRAM.'
}

function Get-PackLayout([string]$Game, [string]$Vodka) {
    $on = Join-Path $Game 'mods'
    $off = Join-Path $Game 'mods.real-vehicles-off'
    $marker = Join-Path $Game '.valoria-157.json'
    foreach ($path in $on,$off,$marker) { Assert-LocalPath $path }
    $enabled = [IO.File]::Exists((Join-Path $on 'levels.o6tail'))
    $disabled = [IO.File]::Exists((Join-Path $off 'levels.o6tail'))
    if ($enabled -eq $disabled) { throw 'Expected exactly one active or disabled overlay. Check the selected game folder.' }
    $from = if ($enabled) { $on } else { $off }
    $to = if ($enabled) { $off } else { $on }
    Write-Host 'Verifying the installed overlay. This can take a moment...'
    Assert-Overlay $from
    $list = Join-Path $Vodka 'mods\Kerosene\vehicles_captured.txt'
    $loader = Join-Path $Vodka 'xinput1_4.dll'
    Assert-LocalPath $list
    Assert-LocalPath $loader
    $aliasPath = if ($enabled) { $list } else { "$list.real-vehicles-off" }
    $aliasDestination = if ($enabled) { "$list.real-vehicles-off" } else { $list }
    $legacy = -not [IO.File]::Exists($marker)
    if ($legacy) {
        $withList = [IO.File]::Exists($aliasPath) -and (Get-Digest $aliasPath) -eq $Hashes[$ListKey]
        $state = $null
        Write-Host 'Recognized the original Politohh overlay.'
    } else {
        $state = [IO.File]::ReadAllText($marker) | ConvertFrom-Json
        if ($state.version -ne 1 -or $state.vodka.TrimEnd('\') -ne $Vodka.TrimEnd('\')) {
            throw 'Select the same Vodka folder used during installation.'
        }
        $withList = $state.withList
    }
    if ($withList) {
        Assert-LocalPath $aliasPath
        Assert-Digest $aliasPath $Hashes[$ListKey]
    }
    return @{From=$from; To=$to; Active=$enabled; WithList=$withList; AliasPath=$aliasPath;
             AliasDestination=$aliasDestination; Loader=$loader; List=$list; Marker=$marker;
             Legacy=$legacy; State=$state}
}

function Switch-Pack($Layout) {
    $journal = New-Object System.Collections.Stack
    Assert-Closed
    try {
        foreach ($name in $PackFiles) {
            Move-PackFile $journal (Join-Path $Layout.From $name) (Join-Path $Layout.To $name)
        }
        if ($Layout.WithList) { Move-PackFile $journal $Layout.AliasPath $Layout.AliasDestination }
    } catch {
        Undo-PackMoves $journal
        throw
    }
    if ($Layout.Active) { Write-Host 'Valoria overlay OFF.' -ForegroundColor Yellow }
    else { Write-Host 'Valoria overlay ON.' -ForegroundColor Green }
}

function Uninstall-Pack([string]$Game, $Layout) {
    $remove = @($PackFiles | ForEach-Object { Join-Path $Layout.From $_ })
    $restore = @()
    $legacyBackup = $null
    if ($Layout.Legacy) {
        $legacyBackup = Get-ChildItem -LiteralPath $Game -Directory -Filter 'mods-backup-*' |
            Where-Object { $_.Name -match '^mods-backup-\d{8}-\d{6}$' } |
            Sort-Object Name -Descending | Select-Object -First 1
    } else {
        $remove += $Layout.Marker
    }
    foreach ($key in 'loader','list') {
        if ($key -eq 'list' -and -not $Layout.WithList) { continue }
        $dest = $Layout[$key]
        $owned = if ($key -eq 'loader') { $dest } else { $Layout.AliasPath }
        $expected = if ($key -eq 'loader') { $Hashes[$LoaderKey] } else { $Hashes[$ListKey] }
        Assert-LocalPath $owned
        if ($Layout.Legacy) {
            $saved = $null
            if ($legacyBackup) {
                $rel = if ($key -eq 'list') { 'mods\Kerosene\vehicles_captured.txt' } else { 'xinput1_4.dll' }
                foreach ($choice in $rel,"vodka\$rel") {
                    $candidate = Join-Path $legacyBackup.FullName $choice
                    if ([IO.File]::Exists($candidate)) { $saved = $candidate; break }
                }
            }
            if ($key -eq 'loader' -and (-not $saved -or -not [IO.File]::Exists($owned) -or (Get-Digest $owned) -ne $expected)) {
                Write-Warning 'Legacy loader has changed or has no matching backup. Leaving it in place.'
                continue
            }
            if ($saved) {
                Assert-LocalPath $saved
                Write-Host "Legacy backup available: $saved"
                if ((Read-Host "Restore this backup to $dest ? [y/N]") -ne 'y') { throw 'Uninstall cancelled. Nothing changed.' }
                $restore += @{From=$saved; To=$dest; Hash=(Get-Digest $saved)}
            }
        } else {
            Assert-Digest $owned $expected
            $backupHash = $Layout.State.$key
            if ($backupHash) {
                $saved = "$dest.valoria-backup"
                Assert-LocalPath $saved
                Assert-Digest $saved $backupHash
                $restore += @{From=$saved; To=$dest; Hash=$backupHash}
            }
        }
        $remove += $owned
    }
    $journal = New-Object System.Collections.Stack
    $trash = @()
    $suffix = '.valoria-remove-' + [guid]::NewGuid().ToString('N')
    Assert-Closed
    try {
        foreach ($file in $remove) {
            Move-PackFile $journal $file "$file$suffix"
            $trash += "$file$suffix"
        }
        foreach ($entry in $restore) {
            if ($Layout.Legacy) { Copy-PackFile $journal $entry.From $entry.To $entry.Hash }
            else { Move-PackFile $journal $entry.From $entry.To }
        }
    } catch {
        Undo-PackMoves $journal
        throw
    }
    foreach ($file in $trash) {
        try { [IO.File]::Delete($file) } catch { Write-Warning "Could not remove temporary file: $file" }
    }
    Write-Host 'Valoria overlay removed. Unrelated mod files were preserved.' -ForegroundColor Green
}

function Invoke-Valoria([ValidateSet('Install','Toggle','Uninstall')][string]$Action) {
    Write-Host "VALORIA | Real Vehicles | 157 vehicles | $Action" -ForegroundColor Cyan
    Write-Host 'Based on the original pack by Politohh. Target: Xbox Series 1.0.2.1 / Vodka.'
    Assert-Closed
    $game = Read-Folder 'Game folder containing levels.rpf and packs.rpf' '' @('levels.rpf','packs.rpf')
    if ($Action -eq 'Install' -and (Get-Item -LiteralPath (Join-Path $game 'levels.rpf')).Length -ne 76155065056L) {
        throw 'Unexpected levels.rpf size. This installer targets build 1.0.2.1 only.'
    }
    $default = ''
    foreach ($candidate in (Join-Path $env:LOCALAPPDATA 'VODKA'),(Join-Path $game 'vodka')) {
        if ([IO.File]::Exists((Join-Path $candidate 'vodka.exe'))) { $default = $candidate; break }
    }
    $vodka = Read-Folder 'Vodka folder containing vodka.exe' $default @('vodka.exe')
    Write-Host "Game: $game"
    Write-Host "Vodka: $vodka"
    if ($Action -eq 'Install') {
        Write-Host 'Downloads 3.71 GB from Politohh on GitHub. Allow 9 GB free on a shared drive.'
        Write-Host 'Keep the installer outside the game and Vodka folders.'
    }
    if ((Read-Host "$Action Valoria? [y/N]") -ne 'y') { Write-Host 'Cancelled.'; return }
    $lock = New-Object System.Threading.Mutex($false, 'Local\Valoria157Pack')
    $acquired = $false
    try {
        try { $acquired = $lock.WaitOne(0) }
        catch [System.Threading.AbandonedMutexException] { $acquired = $true }
        if (-not $acquired) { throw 'Another Valoria operation is already running.' }
        if ($Action -eq 'Install') {
            $cache = Join-Path (Split-Path -Parent $PSScriptRoot) 'temp-download\valoria-1.0.0'
            Install-Pack $game $vodka $cache
        } else {
            $layout = Get-PackLayout $game $vodka
            if ($Action -eq 'Toggle') { Switch-Pack $layout }
            else { Uninstall-Pack $game $layout }
        }
    } finally {
        if ($acquired) { $lock.ReleaseMutex() }
        $lock.Dispose()
    }
}
