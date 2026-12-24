# Windows PowerShell 5.1 offline smoke tests. Uses only synthetic data inside a new temp folder.
param([string]$PackageRoot = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
. (Join-Path $PackageRoot 'scripts\valoria.ps1')
function Assert-Test([bool]$Condition, [string]$Label) {
    if (-not $Condition) { throw "FAILED: $Label" }
    Write-Host "PASS: $Label"
}
function Assert-Blocked([scriptblock]$Operation, [string]$Message) {
    try { & $Operation } catch {
        if ($_.Exception.Message -like "*$Message*") { Write-Host "PASS: blocked $Message"; return }
        throw
    }
    throw "Expected a failure: $Message"
}
function Assert-Closed { } # No need to inspect any real process in the fixture.
function Set-Sample([string]$Path, [string]$Content) {
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path)) | Out-Null
    [IO.File]::WriteAllText($Path,$Content)
}
function New-TestCache {
    Set-Sample (Join-Path $cache 'levels.o6tail.part1') 'first'
    Set-Sample (Join-Path $cache 'levels.o6tail.part2') 'second'
    $extras = Join-Path $cache 'pack-extras.zip'
    [IO.Compression.ZipFile]::CreateFromDirectory($sourceFolder,$extras)
    foreach ($name in @($Sizes.Keys)) {
        $path = Join-Path $cache $name
        $Hashes[$name] = Get-Digest $path
        $Sizes[$name] = (Get-Item -LiteralPath $path).Length
    }
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('Valoria fixture ' + [guid]::NewGuid().ToString('N'))
$game = Join-Path $testRoot 'Synthetic game'
$vodka = Join-Path $testRoot 'Synthetic launcher'
$cache = Join-Path $testRoot 'Cache'
$sourceFolder = Join-Path $testRoot 'Synthetic extras'
$main = Join-Path $game 'levels.rpf'
$mods = Join-Path $game 'mods'
$off = Join-Path $game 'mods.real-vehicles-off'
$list = Join-Path $vodka 'mods\Kerosene\vehicles_captured.txt'
$loader = Join-Path $vodka 'xinput1_4.dll'
$marker = Join-Path $game '.valoria-157.json'
$batch = [IO.File]::ReadAllText((Join-Path $PackageRoot 'install.bat'))
Assert-Test ($batch.Contains('start "" "https://discord.gg/JAhaAT8bnj"')) 'Discord invitation in install.bat'
foreach ($name in 'install','toggle','uninstall') {
    $bat = [IO.File]::ReadAllText((Join-Path $PackageRoot "$name.bat"))
    Assert-Test ($bat.Contains('WindowsPowerShell\v1.0\powershell.exe') -and $bat.Contains("scripts\$name.ps1")) "$name entry point"
    $null = [scriptblock]::Create([IO.File]::ReadAllText((Join-Path $PackageRoot "scripts\$name.ps1")))
}
Assert-Test ($Hashes.Count -eq 11) 'payload manifest'
try {
    Set-Sample $main 'base-levels'
    Set-Sample (Join-Path $game 'packs.rpf') 'base-packs'
    Set-Sample (Join-Path $vodka 'vodka.exe') 'dummy'
    Set-Sample (Join-Path $mods 'unrelated.txt') 'keep'
    Set-Sample (Join-Path $off 'another.txt') 'keep'
    Set-Sample $loader 'old loader'
    Set-Sample $list 'old list'
    $tail = Join-Path $testRoot 'joined'
    Set-Sample $tail 'firstsecond'
    $Hashes['levels.o6tail'] = Get-Digest $tail
    foreach ($key in @($Hashes.Keys)) {
        if ($key -notmatch '^(mods|vodka)/') { continue }
        $path = Join-Path $sourceFolder $key
        Set-Sample $path $key
        if ($key.EndsWith('.o6meta')) {
            [IO.File]::WriteAllBytes($path,(New-Object byte[] 168))
            $Normalized[[IO.Path]::GetFileName($path)] = Get-Digest $path
        }
        $Hashes[$key] = Get-Digest $path
    }
    New-TestCache
    Set-Sample (Join-Path $cache 'levels.o6tail.part1') 'wrong'
    Assert-Blocked { Install-Pack $game $vodka $cache } 'Bad checksum'
    Assert-Test ([IO.File]::ReadAllText($loader) -eq 'old loader') 'bad cache leaves original loader alone'
    Set-Sample (Join-Path $cache 'levels.o6tail.part1') 'first'
    Install-Pack $game $vodka $cache
    Assert-Test ([IO.File]::ReadAllText((Join-Path $mods 'levels.o6tail')) -eq 'firstsecond') 'reassembly'
    Assert-Test ([IO.File]::ReadAllText($list) -eq $ListKey) 'optional Kerosene list'
    Assert-Blocked { Install-Pack $game $vodka $cache } 'already installed'
    $conflict = Join-Path $off 'e60.engine'
    Set-Sample $conflict 'unrelated'
    Assert-Blocked { Switch-Pack (Get-PackLayout $game $vodka) } 'Move'
    Assert-Test ([IO.File]::ReadAllText($conflict) -eq 'unrelated') 'toggle conflict preserves other file'
    Assert-Overlay $mods
    [IO.File]::Delete($conflict)
    Switch-Pack (Get-PackLayout $game $vodka)
    Assert-Test ([IO.File]::Exists("$list.real-vehicles-off") -and [IO.File]::Exists((Join-Path $mods 'unrelated.txt'))) 'disable only pack files'
    # Exercise the actual prompt and locking entry point using only the two fixture paths.
    $answers = [Collections.Queue]::new()
    $answers.Enqueue($game)
    $answers.Enqueue($vodka)
    $answers.Enqueue('y')
    function Read-Host { return $answers.Dequeue() }
    Invoke-Valoria -Action Toggle
    Assert-Overlay $mods
    Set-Sample $loader 'another loader'
    Assert-Blocked { Uninstall-Pack $game (Get-PackLayout $game $vodka) } 'Unexpected SHA-256'
    Set-Sample $loader $LoaderKey
    Switch-Pack (Get-PackLayout $game $vodka)
    Uninstall-Pack $game (Get-PackLayout $game $vodka)
    Assert-Test ([IO.File]::ReadAllText($list) -eq 'old list' -and [IO.File]::ReadAllText($loader) -eq 'old loader') 'disabled uninstall restores backups'
    Assert-Test ([IO.File]::ReadAllText((Join-Path $off 'another.txt')) -eq 'keep') 'unrelated disabled files preserved'
    [IO.File]::Delete($list)
    [IO.Directory]::Delete([IO.Path]::GetDirectoryName($list),$false)
    [IO.File]::Delete($loader)
    New-TestCache
    Install-Pack $game $vodka $cache
    Assert-Test (-not [IO.File]::Exists($list)) 'install without Kerosene'
    Uninstall-Pack $game (Get-PackLayout $game $vodka)
    Assert-Test (-not [IO.File]::Exists($loader) -and -not [IO.File]::Exists($marker)) 'clean uninstall without previous loader'
    New-TestCache
    Install-Pack $game $vodka $cache
    [IO.File]::Delete($marker)
    Switch-Pack (Get-PackLayout $game $vodka)
    Uninstall-Pack $game (Get-PackLayout $game $vodka)
    Assert-Test ([IO.File]::Exists($loader)) 'legacy loader preserved without backup'
    Assert-Test ([IO.File]::ReadAllText($main) -eq 'base-levels' -and [IO.File]::ReadAllText((Join-Path $game 'packs.rpf')) -eq 'base-packs') 'both synthetic base files unchanged'
} finally {
    $resolved = [IO.Path]::GetFullPath($testRoot)
    if ([IO.Path]::GetDirectoryName($resolved) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and
        [IO.Path]::GetFileName($resolved) -match '^Valoria fixture [a-f0-9]{32}$' -and [IO.Directory]::Exists($resolved)) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
