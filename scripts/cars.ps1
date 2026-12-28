# Valoria Real Vehicles - car pack installer. Windows PowerShell 5.1.
# Adds cars\<pack> and mods\VODKA-CarPacks.dll beside a launcher's engine. levels.rpf and audio.rpf are only read, to rebuild each car and engine sound on this PC. They are never changed.
# Cars come from the cars folder, engine sounds from the sounds folder (packs named Valoria-Sound-...). The player picks both, or one of them.
param([ValidateSet('install','uninstall')][string]$Action='install',[string[]]$Launcher,[string]$Cars,[string]$Sounds,[ValidateSet('both','cars','sounds')][string]$Content,[string]$Game,[switch]$Yes)
$ErrorActionPreference='Stop'
$Root=Split-Path -Parent $PSScriptRoot
if(!$Cars){$Cars=Join-Path $Root 'cars'};if(!$Sounds){$Sounds=Join-Path $Root 'sounds'}
$Dll=Join-Path $Root 'loader\VODKA-CarPacks.dll'
$DllName='VODKA-CarPacks.dll';$RecordName='valoria-cars.json'
$Engines=[ordered]@{'vodka.exe'='VODKA';'larp.exe'='LARP / LARP More Better';'shadder-v11-engine.exe'='SHADDER'}
$OldLoaders='2CACD2DB672AB26AC11065D13E317610D85F24FD704A472C5818AB1D83728794'   # our 1.0.0: replaced by the one in this download
$NativeKind='LARP More Better 0.9 or later'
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
function Resolve-Engine([string]$dir){
  $dir=$dir.Trim().Trim('"');if(!$dir -or !(Test-Path -LiteralPath $dir -PathType Container)){return}
  $dir=(Get-Item -LiteralPath $dir).FullName.TrimEnd('\')
  $up=if((Split-Path -Leaf $dir) -eq 'bin'){Split-Path -Parent $dir};foreach($d in $dir,$up){if($d -and (Test-Native $d)){return [pscustomobject]@{Dir=$d;Kind=$NativeKind}}}
  foreach($d in $dir,(Join-Path $dir 'bin'),(Join-Path $dir 'engine')){if(Test-Path -LiteralPath $d -PathType Container){$k=Get-Kind $d;if($k){return [pscustomobject]@{Dir=$d;Kind=$k}}}}
}
function Find-Launchers{
  $roots=@("$env:USERPROFILE\Desktop","$env:USERPROFILE\Downloads","$env:USERPROFILE\Documents","$env:LOCALAPPDATA\Programs")
  foreach($d in [IO.DriveInfo]::GetDrives()|Where-Object{$_.IsReady -and $_.DriveType -eq 'Fixed'}){$roots+=Get-ChildItem -LiteralPath $d.RootDirectory.FullName -Directory -ErrorAction SilentlyContinue|Where-Object{$_.Name -match 'vodka|larp|shadder|gta|games|launcher'}|ForEach-Object FullName}
  $seen=@{};$queue=New-Object Collections.Queue;foreach($r in $roots){$queue.Enqueue(@($r,0))}
  $clock=[Diagnostics.Stopwatch]::StartNew()
  while($queue.Count -and $clock.Elapsed.TotalSeconds -lt 20){
    $r,$depth=$queue.Dequeue();if($seen[$r]){continue};$seen[$r]=1
    if(Test-Native $r){[pscustomobject]@{Dir=$r;Kind=$NativeKind};$seen[(Join-Path $r 'bin')]=1}
    else{foreach($e in $Engines.Keys){if(Test-Path -LiteralPath (Join-Path $r $e) -PathType Leaf){[pscustomobject]@{Dir=$r;Kind=$Engines[$e]};break}}}
    if($depth -lt 4){Get-ChildItem -LiteralPath $r -Directory -ErrorAction SilentlyContinue|Where-Object{$_.Name -notmatch '^(cache|logs|shaders|node_modules|\.git|Backup|mods)$|backup' -and !($_.Attributes -band [IO.FileAttributes]::ReparsePoint)}|ForEach-Object{$queue.Enqueue(@($_.FullName,($depth+1)))}}
  }
}
function Select-Folder([string]$text='Choose your launcher folder (VODKA, LARP More Better, SHADDER...)'){
  Add-Type -AssemblyName System.Windows.Forms
  $d=New-Object Windows.Forms.FolderBrowserDialog;$d.Description=$text
  if($d.ShowDialog() -eq 'OK'){$d.SelectedPath}
}
$GameSize=76155065056
function Find-Game([string[]]$near){
  # levels.rpf of build 1.0.2.1, by name and exact size
  $queue=New-Object Collections.Queue;$seen=@{}
  foreach($d in $near){$p=$d;for($i=0;$i -lt 3 -and $p;$i++){$p=Split-Path -Parent $p;if($p -and $p.Length -gt 3){$queue.Enqueue(@($p,3))}}}
  foreach($d in [IO.DriveInfo]::GetDrives()|Where-Object{$_.IsReady -and $_.DriveType -eq 'Fixed'}){$queue.Enqueue(@($d.RootDirectory.FullName,0))}
  $clock=[Diagnostics.Stopwatch]::StartNew()
  while($queue.Count -and $clock.Elapsed.TotalSeconds -lt 40){
    $r,$depth=$queue.Dequeue();if($seen[$r]){continue};$seen[$r]=1
    $f=Join-Path $r 'levels.rpf';if((Test-Path -LiteralPath $f -PathType Leaf) -and (Get-Item -LiteralPath $f).Length -eq $GameSize){$f}
    if($depth -lt 5){Get-ChildItem -LiteralPath $r -Directory -ErrorAction SilentlyContinue|Where-Object{$_.Name -notmatch '^(Windows|ProgramData|AppData|\$.*|System Volume Information|WinSxS|node_modules|\.git|cache|logs)$' -and !($_.Attributes -band [IO.FileAttributes]::ReparsePoint)}|ForEach-Object{$queue.Enqueue(@($_.FullName,($depth+1)))}}
  }
}
function Resolve-Game([string]$g){
  $g=$g.Trim().Trim('"');if(Test-Path -LiteralPath $g -PathType Container){$g=Join-Path $g 'levels.rpf'}
  if(!(Test-Path -LiteralPath $g -PathType Leaf)){throw 'No levels.rpf there. Choose the folder that contains GTA6.exe and levels.rpf. Nothing was changed.'};(Get-Item -LiteralPath $g).FullName
}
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
  Add-Type -TypeDefinition ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'recipe.cs')))
  foreach($p in $rec){
    Write-Host "  building $($p.Name)...";$o=Join-Path $to $p.Name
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
  $n=@($dir,(Join-Path $dir 'bin')|Where-Object{Test-Path -LiteralPath $_}|ForEach-Object{Get-ChildItem -LiteralPath $_ -Filter *.exe -File}|ForEach-Object BaseName)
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
function Install-Cars([string]$dir){
  Assert-Closed $dir
  $packs=@(Get-ChildItem -LiteralPath $Cars -Directory|Where-Object{$_.Name -notmatch '^[._-]' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'patches.txt'))})
  if(!$packs){throw "No car or sound found. Extract the whole ZIP again."}
  $tc=Join-Path $dir 'cars';$tm=Join-Path $dir 'mods';foreach($d in $dir,$tc,$tm){if(Test-Link $d){throw "$d is a link. Choose the real folder."}}
  # everything is checked before anything is written
  $used=@{};if(Test-Path -LiteralPath $tc){foreach($o in Get-ChildItem -LiteralPath $tc -Directory|Where-Object{$_.Name -notmatch '^[._-]'}){$r=Read-Pack $o.FullName;if($r){foreach($k in $r.Keys){$used[$k]=$o.Name}}}}
  $todo=@();$mine=@{}
  foreach($p in $packs){
    $r=Read-Pack $p.FullName
    foreach($k in $r.Keys){
      if(!(Test-Path -LiteralPath $r[$k].File) -or (Get-Item -LiteralPath $r[$k].File).Length -ne $r[$k].Size){throw "$($p.Name) is incomplete. Extract the whole ZIP again."}
      if($used[$k] -and $used[$k] -ne $p.Name){throw "$($p.Name) replaces the same car or sound as '$($used[$k])', already in this launcher. Nothing was changed."}
      if($mine[$k]){throw "$($p.Name) and $($mine[$k]) replace the same car or sound. Nothing was changed."};$mine[$k]=$p.Name
    }
    $to=Join-Path $tc $p.Name
    if(Test-Path -LiteralPath $to){
      foreach($f in Get-ChildItem -LiteralPath $p.FullName -Recurse -File){$q=$to+$f.FullName.Substring($p.FullName.Length);if(!(Test-Path -LiteralPath $q) -or (Get-Sha $q) -ne (Get-Sha $f.FullName)){throw "A different '$($p.Name)' is already installed. Run uninstall.bat first. Nothing was changed."}}
      Write-Host "  already installed: $($p.Name)"
    }else{$todo+=$p}
  }
  $td=Join-Path $tm $DllName;$need=!(Test-Path -LiteralPath $td)
  if((Split-Path -Leaf $dir) -match '^(bin|engine)$'){$up=Join-Path (Split-Path -Parent $dir) "mods\$DllName";if(Test-Path -LiteralPath $up){if(!$need){throw "$DllName is in two mods folders. Keep only one, then try again. Nothing was changed."};$td=$up;$need=$false}}   # LARP also loads the mods folder one level up
  $renew=!$need -and $OldLoaders -contains (Get-Sha $td)
  if(!$need -and !$renew -and (Get-Sha $td) -ne (Get-Sha $Dll)){throw "Another version of $DllName is already in mods. Nothing was changed."}
  $old=Get-Record $dir;$files=@();if($old){$files+=$old.files};$ours=$need -or ($old -and $old.loader)
  [void](New-Item -ItemType Directory -Force -Path $tc,$tm)
  foreach($p in $todo){
    $tmp=Join-Path $tc ('_valoria-tmp-'+$p.Name);$to=Join-Path $tc $p.Name   # the loader skips folders that start with _
    if(Test-Path -LiteralPath $tmp){throw "$tmp was left by an interrupted install. Remove that folder, then try again."}
    Copy-Item -LiteralPath $p.FullName -Destination $tmp -Recurse;$add=@()
    foreach($f in Get-ChildItem -LiteralPath $p.FullName -Recurse -File){$rel=$f.FullName.Substring($p.FullName.Length);$h=Get-Sha $f.FullName;if((Get-Sha ($tmp+$rel)) -ne $h){throw "Copy error on $($f.Name)"};$add+=[pscustomobject]@{path='cars\'+$p.Name+$rel;sha256=$h}}
    $files+=$add;Save-Record $dir $files $ours;Move-Item -LiteralPath $tmp -Destination $to
    Write-Host "  installed: $($p.Name)" -ForegroundColor Green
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
  Write-Host "`nValoria Real Vehicles - $Action`n" -ForegroundColor Cyan
  $list=@()
  if($Launcher){foreach($l in $Launcher){$e=Resolve-Engine $l;if(!$e){throw "No supported launcher in: $l"};$list+=$e}}
  else{
    Write-Host 'Looking for your launchers...';$found=@(Find-Launchers|Sort-Object Dir -Unique)
    if($Action -eq 'uninstall'){$found=@($found|Where-Object{Get-Installed $_.Dir})}
    for($i=0;$i -lt $found.Count;$i++){Write-Host ("  [{0}] {1}  {2}" -f ($i+1),$found[$i].Kind,$found[$i].Dir)}
    Write-Host '  [F] Choose another folder';$a=(Read-Host "`nType a number (several: 1,3) or F").Trim()
    if($a -match '^[fF]$'){$s=Select-Folder;if(!$s){Write-Host 'Cancelled.';exit 0};$e=Resolve-Engine $s;if(!$e){throw 'No supported launcher in this folder.'};$list+=$e}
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
  if($Action -eq 'install'){foreach($e in $list){Assert-Closed $e.Dir};$Work=Join-Path ([IO.Path]::GetTempPath()) ('valoria-build-'+[guid]::NewGuid().ToString('N'));Build-Cars $Work;$Cars=$Work}
  foreach($e in $list){Write-Host "`n$($e.Kind)  $($e.Dir)";if($Action -eq 'install'){Install-Cars $e.Dir}else{$at=@(Get-Installed $e.Dir);if(!$at){$at=@($e.Dir)};foreach($d in $at){Uninstall-Cars $d}}}
  Write-Host "`nDone. Start the game with your usual launcher.`n" -ForegroundColor Green;$code=0
}catch{Write-Host "`nStopped: $($_.Exception.Message)`n" -ForegroundColor Red;$code=1}
finally{if($Work -and (Test-Path -LiteralPath $Work)){Remove-Item -LiteralPath $Work -Recurse -Force}}
exit $code
