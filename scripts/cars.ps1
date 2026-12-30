# Valoria Real Vehicles - car pack installer. Windows PowerShell 5.1.
# Adds cars\<pack> and mods\VODKA-CarPacks.dll beside a launcher's engine. levels.rpf and audio.rpf are only read, to rebuild each car and engine sound on this PC. They are never changed.
# Cars come from the cars folder, engine sounds from the sounds folder (packs named Valoria-Sound-...). The player picks both, or one of them.
# For the graphical installer: -Action launchers and -Action game only look and print lines (@launcher|folder|kind|installed packs, @game|levels.rpf; each field is base64 of UTF-8).
# -Cancel names a file: if it appears before the first launcher is changed, everything stops. @install is printed once that is no longer possible.
param([ValidateSet('install','uninstall','launchers','game')][string]$Action='install',[string[]]$Launcher,[string]$Cars,[string]$Sounds,[ValidateSet('both','cars','sounds')][string]$Content,[string]$Game,[string]$Cancel,[switch]$Yes)
$ErrorActionPreference='Stop'
$Root=Split-Path -Parent $PSScriptRoot
if(!$Cars){$Cars=Join-Path $Root 'cars'};if(!$Sounds){$Sounds=Join-Path $Root 'sounds'}
$Dll=Join-Path $Root 'loader\VODKA-CarPacks.dll'
$DllName='VODKA-CarPacks.dll';$RecordName='valoria-cars.json'
$Engines=[ordered]@{'jaxe.exe'='Jaxe';'vodka-continued.exe'='Vodka Continued';'vodka.exe'='VODKA';'tequila.exe'='Tequila';'suspect-classic.exe'='Suspect Classic';'larp.exe'='LARP / LARP More Better';'shadder-v11-engine.exe'='SHADDER'}
$OldLoaders='2CACD2DB672AB26AC11065D13E317610D85F24FD704A472C5818AB1D83728794','B8BBD11982D3353717CF0BF4552CDDEA6D9AEC82B1F07770D7D90D7D8A18128A'   # our 1.0.0 and 1.1.1: replaced by the one in this download
# Two cars can keep their lamps in one block of the game. A pack made before the other one existed holds only its own: that block is replaced by the common one.
$OldBlocks='B08786A785E0D8A455F531B82FA27B3A744A75F6E40E1FAF507F5C08E8E711F6','D5C4858FFE9858848922830DF813476896DDA65138A30150D26B5D17783A044E'   # v2.1.0: Porsche 911 GT3 RS, Ferrari Testarossa
# Lamp tables shared by several cars. When two of our packs come from two downloads, both get the block with the rows of the two.
$LampBlocks='levels.rpf|0x10dffe6220','levels.rpf|0x113dc84810','levels.rpf|0x114226d000','levels.rpf|0x1134f45140'
$NativeKind='LARP More Better 0.9 or later';$SuspectKind='Suspect'
function Get-Sha([string]$p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function Test-Link([string]$p){(Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)}
function Get-Kind([string]$dir){
  foreach($e in $Engines.Keys){if(Test-Path -LiteralPath (Join-Path $dir $e) -PathType Leaf){return $Engines[$e]}}
  # other launchers of the same family: the engine names its game image and its storage entry point
  foreach($f in Get-ChildItem -LiteralPath $dir -Filter *.exe -File -ErrorAction SilentlyContinue){
    if($f.Length -lt 5MB -or $f.Length -gt 200MB){continue}
    $t=[Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($f.FullName))
    if($t.IndexOf('larp-image-',[StringComparison]::Ordinal) -ge 0 -and $t.IndexOf('DStorageGetFactory',[StringComparison]::Ordinal) -ge 0){return "Compatible engine ($($f.Name)), untested"}
  }
}
# LARP More Better 0.9 runs the game from a larp.exe in its main folder, made by its own setup. The old engine in bin may still be there.
# Both load the main folder's mods, so the cars go there: they work before and after that setup.
function Test-Native([string]$dir){foreach($f in 'tools\larp-convert.exe','larp-manifest.json','tools\native-vi-convert.exe','native-vi-manifest.json'){if(Test-Path -LiteralPath (Join-Path $dir $f) -PathType Leaf){return $true}};$false}
# Suspect keeps its engines in %LOCALAPPDATA%\Suspect, one folder per version, and gives them all the mods folder there. Its launcher can be anywhere.
function Test-Suspect([string]$dir){(Test-Path -LiteralPath (Join-Path $dir 'native\suspect-native.exe') -PathType Leaf) -or [bool](Get-ChildItem -LiteralPath (Join-Path $dir 'versions') -Directory -ErrorAction SilentlyContinue|Where-Object{Test-Path -LiteralPath (Join-Path $_.FullName 'suspect-classic.exe') -PathType Leaf})}
function Get-SuspectHome{foreach($d in $env:SUSPECT_HOME,(Join-Path $env:LOCALAPPDATA 'Suspect')){if($d -and (Test-Path -LiteralPath $d -PathType Container) -and (Test-Suspect $d)){return (Get-Item -LiteralPath $d -Force).FullName.TrimEnd('\')}}}
function Resolve-Engine([string]$dir){
  $dir=$dir.Trim().Trim('"');if(!$dir -or !(Test-Path -LiteralPath $dir -PathType Container)){return}
  $dir=(Get-Item -LiteralPath $dir -Force).FullName.TrimEnd('\')
  $up=if((Split-Path -Leaf $dir) -eq 'bin'){Split-Path -Parent $dir};foreach($d in $dir,$up){if($d -and (Test-Native $d)){return [pscustomobject]@{Dir=$d;Kind=$NativeKind}}}
  # Suspect: its data folder, a version in it, or the folder of its launcher
  $u1=Split-Path -Parent $dir;$u2=if($u1){Split-Path -Parent $u1}
  foreach($d in $dir,$u1,$u2){if($d -and (Test-Suspect $d)){return [pscustomobject]@{Dir=$d.TrimEnd('\');Kind=$SuspectKind}}}
  if(Test-Path -LiteralPath (Join-Path $dir 'Suspect-Launcher.exe') -PathType Leaf){$d=Get-SuspectHome;if($d){return [pscustomobject]@{Dir=$d;Kind=$SuspectKind}};throw 'Suspect has no engine yet. Start its launcher once and let it install one, then try again. Nothing was changed.'}
  if((Split-Path -Leaf $dir) -eq 'native' -and $u1 -and (Get-Kind $u1)){$dir=$u1}   # Tequila and Vodka Continued: the native engine is one folder below
  foreach($d in $dir,(Join-Path $dir 'bin'),(Join-Path $dir 'engine')){if(Test-Path -LiteralPath $d -PathType Container){$k=Get-Kind $d;if($k){return [pscustomobject]@{Dir=$d;Kind=$k}}}}
}
# Where launchers say they are: their own settings (VODKA, Vodka Continued and Tequila note their engine and the game), and the list of installed programs.
function Get-Hints([string]$key){
  foreach($r in $env:APPDATA,$env:LOCALAPPDATA){if($r){foreach($d in Get-ChildItem -LiteralPath $r -Directory -ErrorAction SilentlyContinue){
    $f=Join-Path $d.FullName 'launcher-config.json';if(!(Test-Path -LiteralPath $f -PathType Leaf)){continue}
    try{$v=([IO.File]::ReadAllText($f)|ConvertFrom-Json).paths.$key;if($v -is [string] -and $v){$v}}catch{}}}}
}
function Get-Folders{
  foreach($v in Get-Hints 'larpExe'){try{Split-Path -Parent $v}catch{}}
  foreach($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'){
    Get-ItemProperty $k -ErrorAction SilentlyContinue|Where-Object{$_.DisplayName -match $LauncherName -and $_.InstallLocation}|ForEach-Object{$_.InstallLocation.Trim().Trim('"').TrimEnd('\')}}
}
$LauncherName='vodka|larp|shadder|tequil|suspect|jaxe';$Skip='^(cache|logs|shaders|node_modules|\.git|Backup|mods|Windows|ProgramData|\$.*|System Volume Information|WinSxS|steamapps|AppData)$|backup'
# looks for engines below the given folders, nearest first; each comes with the depth it starts at, 4 being the last one
function Find-Below($start,[int]$seconds){
  $seen=@{};$queue=New-Object Collections.Queue;foreach($r in $start){$queue.Enqueue($r)}
  $clock=[Diagnostics.Stopwatch]::StartNew()
  while($queue.Count -and $clock.Elapsed.TotalSeconds -lt $seconds){
    $r,$depth=$queue.Dequeue();if($seen[$r]){continue};$seen[$r]=1
    if(Test-Suspect $r){[pscustomobject]@{Dir=$r;Kind=$SuspectKind};continue}
    if(Test-Native $r){[pscustomobject]@{Dir=$r;Kind=$NativeKind};$seen[(Join-Path $r 'bin')]=1}
    else{foreach($e in $Engines.Keys){if(Test-Path -LiteralPath (Join-Path $r $e) -PathType Leaf){[pscustomobject]@{Dir=$r;Kind=$Engines[$e]};break}}}
    if($depth -lt 4){Get-ChildItem -LiteralPath $r -Directory -ErrorAction SilentlyContinue|Where-Object{$_.Name -notmatch $Skip -and !($_.Attributes -band [IO.FileAttributes]::ReparsePoint -and $_.FullName -notmatch 'OneDrive')}|ForEach-Object{$queue.Enqueue(@($_.FullName,($depth+1)))}}
  }
}
function Find-Launchers{
  $d=Get-SuspectHome;if($d){[pscustomobject]@{Dir=$d;Kind=$SuspectKind}}
  foreach($d in @(Get-Folders|Select-Object -Unique)){try{Resolve-Engine $d}catch{}}
  $at=New-Object Collections.ArrayList
  # the real Desktop and Documents can be in OneDrive
  foreach($r in "$env:USERPROFILE\Desktop","$env:USERPROFILE\Downloads","$env:USERPROFILE\Documents","$env:LOCALAPPDATA\Programs",[Environment]::GetFolderPath('Desktop'),[Environment]::GetFolderPath('MyDocuments'),$env:OneDrive){if($r -and (Test-Path -LiteralPath $r -PathType Container)){[void]$at.Add(@($r,0))}}
  foreach($r in $env:LOCALAPPDATA,$env:APPDATA){if($r){Get-ChildItem -LiteralPath $r -Directory -ErrorAction SilentlyContinue|Where-Object{$_.Name -match $LauncherName}|ForEach-Object{[void]$at.Add(@($_.FullName,2))}}}
  $rest=@(,@($env:USERPROFILE,2))
  foreach($d in [IO.DriveInfo]::GetDrives()|Where-Object{$_.IsReady -and $_.DriveType -ne 'Network' -and $_.DriveType -ne 'CDRom'}){foreach($f in Get-ChildItem -LiteralPath $d.RootDirectory.FullName -Directory -ErrorAction SilentlyContinue){
    if($f.Name -match "$LauncherName|gta|games|jeux|launcher"){[void]$at.Add(@($f.FullName,0))}elseif($f.Name -notmatch "$Skip|^Users$" -and !($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){$rest+=,@($f.FullName,2)}}}
  Find-Below (@($at)+$rest) 20
}
# A pasted path: with or without quotes, %LOCALAPPDATA% allowed, a file means its folder. Hidden folders work too.
function Resolve-Typed([string]$p){
  $p=$p.Trim().Trim('"').Trim();if(!$p){return}
  foreach($q in $p,[Environment]::ExpandEnvironmentVariables($p)){
    if(!(Test-Path -LiteralPath $q)){continue}
    $i=Get-Item -LiteralPath $q -Force;if($i -is [IO.FileInfo]){return $i.DirectoryName};if($i -is [IO.DirectoryInfo]){return $i.FullName}
  }
}
function Select-Folder([string]$text='Choose your launcher folder (VODKA, LARP More Better, Tequila, Suspect...)'){
  # the Windows folder window does not show hidden folders such as AppData: the path can be pasted instead
  Write-Host "`n$text`n  Paste its path here (Copy as path works, hidden folders like AppData too).`n  Or press Enter alone to browse."
  while($a=(Read-Host 'Path').Trim()){$p=Resolve-Typed $a;if($p){return $p};Write-Host '  Folder not found. Check the path and paste it again, or press Enter to browse.' -ForegroundColor Yellow}
  Add-Type -AssemblyName System.Windows.Forms
  $d=New-Object Windows.Forms.FolderBrowserDialog;$d.Description=$text
  if($d.ShowDialog() -eq 'OK'){$d.SelectedPath}
}
$GameSize=76155065056
function Find-Game([string[]]$near){
  # levels.rpf of build 1.0.2.1, by name and exact size
  $queue=New-Object Collections.Queue;$seen=@{};foreach($d in Get-Hints 'gameDir'){$queue.Enqueue(@($d.TrimEnd('\'),5))}
  foreach($d in $near){$p=$d;for($i=0;$i -lt 3 -and $p;$i++){$p=Split-Path -Parent $p;if($p -and $p.Length -gt 3){$queue.Enqueue(@($p,3))}}}
  foreach($d in [IO.DriveInfo]::GetDrives()|Where-Object{$_.IsReady -and $_.DriveType -eq 'Fixed'}){$queue.Enqueue(@($d.RootDirectory.FullName,0))}
  $clock=[Diagnostics.Stopwatch]::StartNew()
  while($queue.Count -and $clock.Elapsed.TotalSeconds -lt 40){
    $r,$depth=$queue.Dequeue();if($seen[$r]){continue};$seen[$r]=1
    $f=Join-Path $r 'levels.rpf';if((Test-Path -LiteralPath $f -PathType Leaf) -and (Get-Item -LiteralPath $f -Force).Length -eq $GameSize){$f}
    if($depth -lt 5){Get-ChildItem -LiteralPath $r -Directory -ErrorAction SilentlyContinue|Where-Object{$_.Name -notmatch '^(Windows|ProgramData|AppData|\$.*|System Volume Information|WinSxS|node_modules|\.git|cache|logs)$' -and !($_.Attributes -band [IO.FileAttributes]::ReparsePoint)}|ForEach-Object{$queue.Enqueue(@($_.FullName,($depth+1)))}}
  }
}
function Resolve-Game([string]$g){
  $g=$g.Trim().Trim('"');if(Test-Path -LiteralPath $g -PathType Container){$g=Join-Path $g 'levels.rpf'}
  if(!(Test-Path -LiteralPath $g -PathType Leaf)){throw 'No levels.rpf there. Choose the folder that contains GTA6.exe and levels.rpf. Nothing was changed.'};(Get-Item -LiteralPath $g -Force).FullName
}
function ConvertTo-Field([string]$s){[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s))}
function Assert-Going{if($Cancel -and (Test-Path -LiteralPath $Cancel)){throw 'Cancelled. Nothing was changed.'}}
function Test-Sound([string]$name){$name -like 'Valoria-Sound-*'}
function Get-Source([string]$dir){@(Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue|Where-Object{$_.Name -notmatch '^[._-]' -and ((Test-Path -LiteralPath (Join-Path $_.FullName 'recipe.bin')) -or (Test-Path -LiteralPath (Join-Path $_.FullName 'patches.txt')))})}
function Select-Content([string]$verb){
  Write-Host "`nWhat do you want to ${verb}?`n  [1] Cars and real engine sounds`n  [2] Cars only`n  [3] Real engine sounds only"
  switch((Read-Host "`nType 1, 2 or 3").Trim()){'1'{'both'}'2'{'cars'}'3'{'sounds'}default{throw 'Unknown choice. Nothing was changed.'}}
}
function Build-Cars([string]$to){
  # recipe.bin holds only the new data: the rest is copied from the player's own game
  $src=@();if($Content -ne 'sounds'){$src+=Get-Source $Cars};if($Content -ne 'cars'){$src+=Get-Source $Sounds};$rec=@($src|Where-Object{Test-Path -LiteralPath (Join-Path $_.FullName 'recipe.bin')})
  [void](New-Item -ItemType Directory -Path $to)
  foreach($p in $src|Where-Object{Test-Path -LiteralPath (Join-Path $_.FullName 'patches.txt')}){Copy-Item -LiteralPath $p.FullName -Destination (Join-Path $to $p.Name) -Recurse}
  if(!$rec){return}
  if($Game){$g=Resolve-Game $Game}
  else{
    Write-Host "`nLooking for your game (levels.rpf, read only)...";$found=@(Find-Game @($list|ForEach-Object Dir)|Sort-Object -Unique)
    if($found.Count -eq 1){$g=$found[0]}
    elseif($found.Count -gt 1){for($i=0;$i -lt $found.Count;$i++){Write-Host ("  [{0}] {1}" -f ($i+1),$found[$i])};$v=0;if(![int]::TryParse((Read-Host 'Which one do you play? Type a number'),[ref]$v) -or $v -lt 1 -or $v -gt $found.Count){throw 'Unknown choice. Nothing was changed.'};$g=$found[$v-1]}
    else{Write-Host '  not found, choose your GTA VI folder.';$d=Select-Folder 'Choose your GTA VI folder (the one with levels.rpf)';if(!$d){throw 'Cancelled. Nothing was changed.'};$g=Resolve-Game $d}
    Write-Host "  $g"
  }
  $script:GameFile=$g;Add-Type -TypeDefinition ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'recipe.cs')))
  Write-Host "`nBuilding on your PC. This takes a minute or two."
  foreach($p in $rec){
    Assert-Going;Write-Host "  building $($p.Name)...";$o=Join-Path $to $p.Name
    try{[void][ValoriaRecipe]::Build((Join-Path $p.FullName 'recipe.bin'),$g,$o,$p.Name)}catch{$e=$_.Exception;while($e.InnerException){$e=$e.InnerException};throw "$($p.Name): $($e.Message)"}
  }
}
function Read-Pack([string]$dir){
  # patches.txt: archive <tab> offset <tab> size <tab> file
  $m=Join-Path $dir 'patches.txt';if(!(Test-Path -LiteralPath $m)){return}
  $o=@{}
  foreach($l in [IO.File]::ReadAllLines($m)){
    $l=$l.Trim();if(!$l -or $l[0] -eq '#'){continue};$p=$l.Split("`t")
    if($p.Count -ne 4 -or $p[3] -match '(^|\\)\.\.(\\|$)|:|^\\'){throw "Bad line in ${m}: $l"}
    $o[$p[0].ToLower()+'|'+$p[1].ToLower()]=[pscustomobject]@{Size=[long]$p[2];File=Join-Path $dir $p[3]}
  }
  $o
}
function Assert-Closed([string]$dir){
  $n=@(@($dir,(Join-Path $dir 'bin'),(Join-Path $dir 'native'))+@(Get-ChildItem -LiteralPath (Join-Path $dir 'versions') -Directory -ErrorAction SilentlyContinue|ForEach-Object FullName)|Where-Object{Test-Path -LiteralPath $_}|ForEach-Object{Get-ChildItem -LiteralPath $_ -Filter *.exe -File}|ForEach-Object BaseName)
  if(!$n){return}
  if(Get-Process -Name $n -ErrorAction SilentlyContinue|Where-Object{!$_.Path -or $_.Path.StartsWith($dir+'\',[StringComparison]::OrdinalIgnoreCase)}){throw 'Close the game and this launcher first, then try again.'}
}
function Get-Record([string]$dir){$f=Join-Path $dir "cars\$RecordName";if(Test-Path -LiteralPath $f){[IO.File]::ReadAllText($f)|ConvertFrom-Json}}
# folders holding an install of ours: the launcher's, and bin for one made before LARP More Better 0.9
function Get-Installed([string]$dir){foreach($d in $dir,(Join-Path $dir 'bin')){if(Get-Record $d){$d}}}
function Save-Record([string]$dir,$files,[bool]$dllOurs){
  $f=Join-Path $dir "cars\$RecordName";$j=[pscustomobject]@{format=1;loader=$dllOurs;files=@($files)}|ConvertTo-Json -Depth 4
  [IO.File]::WriteAllText("$f.tmp",$j,(New-Object Text.UTF8Encoding $false));Move-Item -LiteralPath "$f.tmp" -Destination $f -Force
}
# whether a folder holds only files of ours, as we installed them
function Test-Ours([string]$dir,[string]$to,$rec){
  if(!$rec){return $false};$h=@{};foreach($f in $rec.files){$h[(Join-Path $dir $f.path)]=$f.sha256}
  foreach($f in Get-ChildItem -LiteralPath $to -Recurse -File -Force){if(!$h[$f.FullName] -or (Get-Sha $f.FullName) -ne $h[$f.FullName]){return $false}};$true
}
function Test-Same([string]$from,[string]$to){
  $x=@(Get-ChildItem -LiteralPath $from -Recurse -File);if($x.Count -ne @(Get-ChildItem -LiteralPath $to -Recurse -File -Force).Count){return $false}
  foreach($f in $x){$q=$to+$f.FullName.Substring($from.Length);if(!(Test-Path -LiteralPath $q) -or (Get-Sha $q) -ne (Get-Sha $f.FullName)){return $false}};$true
}
# rewrites a freshly built lamp block with the other pack's rows added; $Undo keeps it as it was, for the next launcher. False if they do not fit together.
function Join-Lamps([string]$k,[string]$file,[string]$other){
  if(!$GameFile -or $LampBlocks -notcontains $k){return $false}
  $new=[ValoriaRecipe]::Merge($GameFile,[Convert]::ToInt64($k.Split('|')[1],16),[IO.File]::ReadAllBytes($file),[IO.File]::ReadAllBytes($other));if(!$new){return $false}
  $z=[IO.Path]::ChangeExtension($file,'.z');foreach($f in $file,$z){if(!$Undo.ContainsKey($f) -and (Test-Path -LiteralPath $f)){$Undo[$f]=[IO.File]::ReadAllBytes($f)}}
  if(Test-Path -LiteralPath $z){$e=0;$q=[ValoriaDeflate]::Fit($new,[int](Get-Item -LiteralPath $z).Length,[ref]$e);if($q){[IO.File]::WriteAllBytes($z,$q)}}   # too big for its space: the native engines keep the pack's own rows
  [IO.File]::WriteAllBytes($file,$new);$true
}
function Install-Cars([string]$dir){
  Assert-Closed $dir
  $packs=@(Get-ChildItem -LiteralPath $Cars -Directory|Where-Object{$_.Name -notmatch '^[._-]' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'patches.txt'))})
  if(!$packs){throw "No car or sound found. Extract the whole ZIP again."}
  $tc=Join-Path $dir 'cars';$tm=Join-Path $dir 'mods';foreach($d in $dir,$tc,$tm){if(Test-Link $d){throw "$d is a link. Choose the real folder."}}
  $old=Get-Record $dir;$names=@($packs|ForEach-Object Name)
  # an update that was interrupted while it swapped folders: the old one goes back, or goes away if the new one is there
  if($old){foreach($n in $names){$o=Join-Path $tc "_valoria-old-$n";if((Test-Path -LiteralPath $o) -and !(Test-Link $o)){if(Test-Path -LiteralPath (Join-Path $tc $n)){Remove-Item -LiteralPath $o -Recurse -Force}else{Move-Item -LiteralPath $o -Destination (Join-Path $tc $n)}}}}
  # everything is checked before anything is written
  $used=@{};if(Test-Path -LiteralPath $tc){foreach($o in Get-ChildItem -LiteralPath $tc -Directory|Where-Object{$_.Name -notmatch '^[._-]' -and $names -notcontains $_.Name}){$r=Read-Pack $o.FullName;if($r){foreach($k in $r.Keys){$used[$k]=@($used[$k])+@([pscustomobject]@{Name=$o.Name;File=$r[$k].File})|Where-Object{$_}}}}}
  $todo=@();$mine=@{};$swap=@{}
  foreach($p in $packs){
    $r=Read-Pack $p.FullName
    foreach($k in $r.Keys){
      if(!(Test-Path -LiteralPath $r[$k].File) -or (Get-Item -LiteralPath $r[$k].File).Length -ne $r[$k].Size){throw "$($p.Name) is incomplete. Extract the whole ZIP again."}
      foreach($o in $used[$k]){
        $h=if(Test-Path -LiteralPath $o.File){Get-Sha $o.File};if($h -eq (Get-Sha $r[$k].File)){continue}   # the same block in both: nothing to choose
        $rel=$o.File.Substring($dir.Length+1);$byUs=$h -and $old -and @($old.files|Where-Object{$_.path -eq $rel -and $_.sha256 -eq $h}).Count
        if($byUs -and ($OldBlocks -contains $h -or (Join-Lamps $k $r[$k].File $o.File))){$swap[$rel]=$r[$k].File;continue}
        throw "$($p.Name) replaces the same car or sound as '$($o.Name)', already in this launcher. Nothing was changed."
      }
      if($mine[$k] -and (Get-Sha $mine[$k].File) -ne (Get-Sha $r[$k].File)){throw "$($p.Name) and $($mine[$k].Name) replace the same car or sound. Nothing was changed."};$mine[$k]=[pscustomobject]@{Name=$p.Name;File=$r[$k].File}
    }
    $to=Join-Path $tc $p.Name
    if(Test-Path -LiteralPath $to){
      if(Test-Same $p.FullName $to){Write-Host "  already installed: $($p.Name)"}
      elseif(Test-Ours $dir $to $old){$todo+=$p}
      else{throw "A different '$($p.Name)' is already installed. Run uninstall.bat first. Nothing was changed."}
    }else{$todo+=$p}
    if(Test-Path -LiteralPath (Join-Path $tc ('_valoria-tmp-'+$p.Name))){throw "$(Join-Path $tc ('_valoria-tmp-'+$p.Name)) was left by an interrupted install. Remove that folder, then try again."}
  }
  $td=Join-Path $tm $DllName;$need=!(Test-Path -LiteralPath $td)
  if((Split-Path -Leaf $dir) -match '^(bin|engine)$'){$up=Join-Path (Split-Path -Parent $dir) "mods\$DllName";if(Test-Path -LiteralPath $up){if(!$need){throw "$DllName is in two mods folders. Keep only one, then try again. Nothing was changed."};$td=$up;$need=$false}}   # LARP also loads the mods folder one level up
  $renew=!$need -and $OldLoaders -contains (Get-Sha $td)
  if(!$need -and !$renew -and (Get-Sha $td) -ne (Get-Sha $Dll)){throw "Another version of $DllName is already in mods. Nothing was changed."}
  $files=@();if($old){$files+=$old.files};$ours=$need -or ($old -and $old.loader)
  [void](New-Item -ItemType Directory -Force -Path $tc,$tm)
  foreach($p in $todo){
    $tmp=Join-Path $tc ('_valoria-tmp-'+$p.Name);$to=Join-Path $tc $p.Name;$was=Join-Path $tc ('_valoria-old-'+$p.Name)   # the loader skips folders that start with _
    Copy-Item -LiteralPath $p.FullName -Destination $tmp -Recurse;$add=@()
    foreach($f in Get-ChildItem -LiteralPath $p.FullName -Recurse -File){$rel=$f.FullName.Substring($p.FullName.Length);$h=Get-Sha $f.FullName;if((Get-Sha ($tmp+$rel)) -ne $h){throw "Copy error on $($f.Name)"};$add+=[pscustomobject]@{path='cars\'+$p.Name+$rel;sha256=$h}}
    $rest=@($files|Where-Object{!$_.path.StartsWith('cars\'+$p.Name+'\',[StringComparison]::OrdinalIgnoreCase)})
    if(Test-Path -LiteralPath $to){
      Save-Record $dir ($files+$add) $ours;Move-Item -LiteralPath $to -Destination $was;Move-Item -LiteralPath $tmp -Destination $to
      $files=$rest+$add;Save-Record $dir $files $ours;Remove-Item -LiteralPath $was -Recurse -Force;Write-Host "  updated: $($p.Name)" -ForegroundColor Green
    }else{$files=$rest+$add;Save-Record $dir $files $ours;Move-Item -LiteralPath $tmp -Destination $to;Write-Host "  installed: $($p.Name)" -ForegroundColor Green}
  }
  foreach($rel in $swap.Keys){
    if((Get-Sha $swap[$rel]) -eq (Get-Sha (Join-Path $dir $rel))){continue}
    foreach($x in '.bin','.z'){
      $s=[IO.Path]::ChangeExtension($swap[$rel],$x);$q=[IO.Path]::ChangeExtension($rel,$x);if(!(Test-Path -LiteralPath $s)){continue}
      $t=Join-Path $dir $q;Copy-Item -LiteralPath $s -Destination "$t.new" -Force;$h=Get-Sha $s;if((Get-Sha "$t.new") -ne $h){throw "Copy error on $q"}
      $files=@($files|Where-Object{$_.path -ne $q})+[pscustomobject]@{path=$q;sha256=$h};Move-Item -LiteralPath "$t.new" -Destination $t -Force;Save-Record $dir $files $ours
    }
    Write-Host "  shared lamps updated: $($rel.Split('\')[1])" -ForegroundColor Green
  }
  if($need -or $renew){
    Copy-Item -LiteralPath $Dll -Destination "$td.new" -Force;if((Get-Sha "$td.new") -ne (Get-Sha $Dll)){throw 'Copy error on the loader'}
    Move-Item -LiteralPath "$td.new" -Destination $td -Force;if($renew){Write-Host '  loader updated.' -ForegroundColor Green}
  }
  Save-Record $dir $files $ours
}
function Uninstall-Cars([string]$dir){
  Assert-Closed $dir;$rec=Get-Record $dir;if(!$rec){Write-Host '  nothing installed by Valoria here.';return}
  $tc=Join-Path $dir 'cars';if((Test-Link $tc) -or (Test-Link (Join-Path $dir 'mods'))){throw 'cars or mods is a link. Nothing was changed.'}
  $kept=@();$other=@();$dirs=@{}
  foreach($f in $rec.files){
    if($f.path -notmatch '^cars\\[A-Za-z0-9_-]+\\' -or $f.path -match '\.\.'){throw 'The install record was modified. Nothing more was removed.'}
    if($Content -and $Content -ne 'both' -and (Test-Sound $f.path.Split('\')[1]) -ne ($Content -eq 'sounds')){$other+=$f;continue}
    $p=Join-Path $dir $f.path;if(!(Test-Path -LiteralPath $p)){continue}
    if((Get-Sha $p) -eq $f.sha256){Remove-Item -LiteralPath $p -Force;$dirs[(Split-Path -Parent $p)]=1;$dirs[(Join-Path $tc $f.path.Split('\')[1])]=1}else{$kept+=$f}
  }
  foreach($d in $dirs.Keys|Sort-Object Length -Descending){if((Test-Path -LiteralPath $d) -and !(Get-ChildItem -LiteralPath $d -Force)){Remove-Item -LiteralPath $d}}
  $others=@(Get-ChildItem -LiteralPath $tc -Directory);$td=Join-Path $dir "mods\$DllName"
  if($rec.loader -and !$others -and (Test-Path -LiteralPath $td) -and (@($OldLoaders)+(Get-Sha $Dll)) -contains (Get-Sha $td)){Remove-Item -LiteralPath $td}elseif($others){Write-Host '  loader kept: other car folders use it.'}
  if($kept -or $other){Save-Record $dir ($kept+$other) $rec.loader;if($kept){Write-Host "  $($kept.Count) modified file(s) left in place." -ForegroundColor Yellow}}
  else{Remove-Item -LiteralPath (Join-Path $tc $RecordName);if(!(Get-ChildItem -LiteralPath $tc -Force)){Remove-Item -LiteralPath $tc}}
  Write-Host '  removed.' -ForegroundColor Green
}
try{
  if($Action -eq 'launchers'){
    # looked for: printed as they are found. Given: all of them or none
    $told=@{};$found=if($Launcher){@(foreach($l in $Launcher){$t=Resolve-Typed $l;$e=if($t){Resolve-Engine $t};if(!$e -and $t){$e=@(Find-Below @(,@($t,1)) 10|Sort-Object Dir -Unique)};if(!$e){throw "No supported launcher in: $l"};$e})}
    $(if($Launcher){$found}else{Find-Launchers})|ForEach-Object{
      $e=$_;if($told[$e.Dir] -and !$Launcher){return};$told[$e.Dir]=1   # below: a damaged record must not hide the other launchers
      $names=@(try{foreach($d in Get-Installed $e.Dir){(Get-Record $d).files|Where-Object{$_}|ForEach-Object{$_.path.Split('\')[1]}}}catch{})|Sort-Object -Unique
      Write-Host ('@launcher|{0}|{1}|{2}' -f (ConvertTo-Field $e.Dir),(ConvertTo-Field $e.Kind),(ConvertTo-Field ($names -join ',')))
    }
    exit 0
  }
  if($Action -eq 'game'){
    $found=@(if($Game){$g=Resolve-Game $Game;if((Get-Item -LiteralPath $g -Force).Length -ne $GameSize){throw 'This levels.rpf is not from build 1.0.2.1. Nothing was changed.'};$g}else{Find-Game @($Launcher|Where-Object{$_}|ForEach-Object{Resolve-Typed $_})|Sort-Object -Unique})
    foreach($g in $found){Write-Host "@game|$(ConvertTo-Field $g)"}
    exit 0
  }
  Write-Host "`nValoria Real Vehicles - $Action`n" -ForegroundColor Cyan
  $list=@()
  if($Launcher){foreach($l in $Launcher){$e=Resolve-Engine $l;if(!$e){throw "No supported launcher in: $l"};$list+=$e}}
  else{
    Write-Host 'Looking for your launchers...';$found=@(Find-Launchers|Sort-Object Dir -Unique)
    if($Action -eq 'uninstall'){$found=@($found|Where-Object{Get-Installed $_.Dir})}
    for($i=0;$i -lt $found.Count;$i++){Write-Host ("  [{0}] {1}  {2}" -f ($i+1),$found[$i].Kind,$found[$i].Dir)}
    Write-Host '  [F] Choose another folder, or paste its path here';$a=(Read-Host "`nType a number (several: 1,3), F or a path").Trim()
    $s=if($a -match '^[fF]$'){Select-Folder}elseif($a -match '[\\/:%]'){$t=Resolve-Typed $a;if(!$t){throw "Folder not found: $a. Nothing was changed."};$t}
    if($s){$e=Resolve-Engine $s;if(!$e){throw "No supported launcher in: $s. Choose the folder that contains $(@($Engines.Keys) -join ', '). Nothing was changed."};$list+=$e}
    elseif($a -match '^[fF]$'){Write-Host 'Cancelled.';exit 0}
    else{foreach($n in $a.Split(',')){$v=0;if(![int]::TryParse($n.Trim(),[ref]$v) -or $v -lt 1 -or $v -gt $found.Count){throw 'Unknown choice. Nothing was changed.'};$list+=$found[$v-1]}}
  }
  if($Action -eq 'install'){
    $nc=(Get-Source $Cars).Count;$ns=(Get-Source $Sounds).Count
    if(!$Content){$Content=if($nc -and $ns -and !$Yes){Select-Content 'install'}else{'both'}}
    if(($Content -eq 'cars' -and !$nc) -or ($Content -eq 'sounds' -and !$ns)){throw "This download has no $Content. Nothing was changed."}
  }elseif(!$Content -and !$Yes){
    $names=@($list|ForEach-Object{Get-Installed $_.Dir}|ForEach-Object{(Get-Record $_).files}|Where-Object{$_}|ForEach-Object{$_.path.Split('\')[1]})
    if(@($names|Where-Object{Test-Sound $_}).Count -and @($names|Where-Object{!(Test-Sound $_)}).Count){$Content=Select-Content 'remove'}
  }
  if($Action -eq 'install' -and !$Yes){Write-Host "`nMade for GTA VI build 1.0.2.1 only. Your game files are read, never modified.";if((Read-Host 'Continue? (Y/N)') -notmatch '^[yYoO]'){Write-Host 'Cancelled.';exit 0}}
  if($Action -eq 'install'){foreach($e in $list){Assert-Closed $e.Dir};$Work=Join-Path ([IO.Path]::GetTempPath()) ('valoria-build-'+[guid]::NewGuid().ToString('N'));Build-Cars $Work;$Cars=$Work;Assert-Going;if($Cancel){Write-Host '@install'}}
  foreach($e in $list){Write-Host "`n$($e.Kind)  $($e.Dir)";if($Action -eq 'install'){$Undo=@{};try{Install-Cars $e.Dir}finally{foreach($f in $Undo.Keys){[IO.File]::WriteAllBytes($f,$Undo[$f])}}}else{$at=@(Get-Installed $e.Dir);if(!$at){$at=@($e.Dir)};foreach($d in $at){Uninstall-Cars $d}}}
  Write-Host "`nDone. Start the game with your usual launcher.`n" -ForegroundColor Green;$code=0
}catch{Write-Host "`nStopped: $($_.Exception.Message)`n" -ForegroundColor Red;$code=1}
finally{if($Work -and (Test-Path -LiteralPath $Work)){Remove-Item -LiteralPath $Work -Recurse -Force}}
exit $code
