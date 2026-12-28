# Offline tests on fake launchers, in a temporary folder. No real launcher or game file is touched.
$ErrorActionPreference='Stop';$S=Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts\cars.ps1';$T=Join-Path ([IO.Path]::GetTempPath()) ('valoria-cars-'+[guid]::NewGuid().ToString('N'));$script:bad=0
$ps="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
function Run($action,$dir,$cars,$game,$content,$sounds="$T\no sounds"){$x=@('-Sounds',$sounds);if($game){$x+='-Game',$game};if($content){$x+='-Content',$content};$o=& $ps -NoProfile -ExecutionPolicy Bypass -File $S -Action $action -Launcher $dir -Cars $cars -Yes @x|Out-String;$script:out=$o;$LASTEXITCODE}
function Check($n,$ok){if($ok){"ok    $n"}else{"FAIL  $n";$script:out;$script:bad++}}
function Snap($d){(Get-ChildItem -LiteralPath $d -Recurse -File -Force|Sort-Object FullName|ForEach-Object{$_.FullName+(Get-FileHash -LiteralPath $_.FullName).Hash}) -join "`n"}
function Pack($root,$name,$off,$text){$d=Join-Path $root $name;[void](New-Item -ItemType Directory -Force "$d\car");[IO.File]::WriteAllText("$d\car\a.bin",$text);[IO.File]::WriteAllText("$d\patches.txt","# test`r`nlevels.rpf`t$off`t$($text.Length)`tcar\a.bin`r`n")}
function New-Launcher($rel,$exe,$text='x'){$d=Join-Path $T $rel;[void](New-Item -ItemType Directory -Force "$d\mods");[IO.File]::WriteAllText("$d\$exe",$text);[IO.File]::WriteAllText("$d\mods\other.dll",'other');$d}
try{
  $c="$T\cars src";Pack $c 'Car-A' '0x10' 'aaaa';Pack $c 'Car-B' '0x20' 'bbbbbb'
  $cases=@(@('VODKA','vodka.exe',''),@('Larp More\bin','larp.exe','Larp More'),@('SHADDER\engine','shadder-v11-engine.exe','SHADDER'))
  foreach($k in $cases){
    $d=New-Launcher $k[0] $k[1];$sel=if($k[2]){Join-Path $T $k[2]}else{$d};$before=Snap $d
    Check "$($k[1]) install" ((Run install $sel $c) -eq 0 -and (Test-Path "$d\cars\Car-A\patches.txt") -and (Test-Path "$d\cars\Car-B\car\a.bin") -and (Test-Path "$d\mods\VODKA-CarPacks.dll"))
    $mid=Snap $d;Check "$($k[1]) second install changes nothing" ((Run install $sel $c) -eq 0 -and (Snap $d) -eq $mid)
    Check "$($k[1]) uninstall restores the folder" ((Run uninstall $sel $c) -eq 0 -and (Snap $d) -eq $before -and !(Test-Path "$d\cars"))
  }
  $d=New-Launcher 'Other' 'new.exe' (('z'*5MB)+'larp-image-'+'DStorageGetFactory');Check 'unknown engine of the same family' ((Run install $d $c) -eq 0 -and $script:out -match 'untested')
  $d=New-Launcher 'Wrong' 'game.exe';$b=Snap $d;Check 'unrelated folder refused' ((Run install $d $c) -eq 1 -and (Snap $d) -eq $b)
  $d=New-Launcher 'Clash' 'vodka.exe';Pack "$d\cars" 'Someone' '0x20' 'other!';$b=Snap $d;Check 'same car from another mod: nothing changed' ((Run install $d $c) -eq 1 -and (Snap $d) -eq $b)
  $d=New-Launcher 'Loader' 'vodka.exe';[IO.File]::WriteAllText("$d\mods\VODKA-CarPacks.dll",'other version');$b=Snap $d;Check 'different loader kept, nothing changed' ((Run install $d $c) -eq 1 -and (Snap $d) -eq $b)
  $d=New-Launcher 'Up\bin' 'larp.exe';[void](New-Item -ItemType Directory "$T\Up\mods");Copy-Item (Join-Path (Split-Path -Parent $PSScriptRoot) 'loader\VODKA-CarPacks.dll') "$T\Up\mods"
  Check 'loader already one level up: not added twice' ((Run install $d $c) -eq 0 -and !(Test-Path "$d\mods\VODKA-CarPacks.dll") -and (Run uninstall $d $c) -eq 0 -and (Test-Path "$T\Up\mods\VODKA-CarPacks.dll"))
  # LARP More Better 0.9: old engine in bin, new one made in the main folder by its setup
  $dll=Join-Path (Split-Path -Parent $PSScriptRoot) 'loader\VODKA-CarPacks.dll'
  function New-Lmb($rel,[switch]$setup){$b=New-Launcher "$rel\bin" 'larp.exe';$h=Join-Path $T $rel;[void](New-Item -ItemType Directory "$h\tools");[IO.File]::WriteAllText("$h\tools\larp-convert.exe",'x');[IO.File]::WriteAllText("$h\launcher.exe",'x');if($setup){[IO.File]::WriteAllText("$h\larp.exe",'x');[IO.File]::WriteAllText("$h\larp-manifest.json",'{}')};$h}
  foreach($v in 0,1){
    $h=New-Lmb "LMB 0.9 $v" -setup:($v -eq 1);$b=Snap $h;$n=if($v){'after its setup'}else{'before its setup'}
    Check "LMB 0.9 $n`: installed in the main folder" ((Run install $h $c) -eq 0 -and (Test-Path "$h\cars\Car-A\patches.txt") -and (Test-Path "$h\mods\VODKA-CarPacks.dll") -and !(Test-Path "$h\bin\cars"))
    Check "LMB 0.9 $n`: bin chosen gives the same place" ((Run install "$h\bin" $c) -eq 0 -and !(Test-Path "$h\bin\cars"))
    Check "LMB 0.9 $n`: uninstall restores the folder" ((Run uninstall $h $c) -eq 0 -and (Snap $h) -eq $b)
  }
  $b0=New-Launcher 'LMB old\bin' 'larp.exe';$h="$T\LMB old";$b=Snap $h;[void](Run install $h $c);$o1=Test-Path "$h\bin\cars\Car-A"
  [void](New-Item -ItemType Directory "$h\tools");[IO.File]::WriteAllText("$h\tools\larp-convert.exe",'x');[IO.File]::WriteAllText("$h\larp.exe",'x')
  Check 'LMB updated to 0.9 after a first install: installed again in the main folder' ($o1 -and (Run install $h $c) -eq 0 -and (Test-Path "$h\cars\Car-A\patches.txt") -and (Test-Path "$h\mods\VODKA-CarPacks.dll"))
  $u=(Run uninstall $h $c) -eq 0;Remove-Item "$h\tools\larp-convert.exe","$h\larp.exe","$h\tools";Check 'then uninstall: both places cleaned' ($u -and (Snap $h) -eq $b)
  $old=Join-Path $PSScriptRoot 'loader\VODKA-CarPacks-1.0.0.dll'
  if(Test-Path $old){
    $d=New-Launcher 'Renew' 'vodka.exe';$b=Snap $d;[void](Run install $d $c);Copy-Item $old "$d\mods\VODKA-CarPacks.dll" -Force
    Check 'our old loader is updated, cars kept' ((Run install $d $c) -eq 0 -and $script:out -match 'loader updated' -and (Get-FileHash "$d\mods\VODKA-CarPacks.dll").Hash -eq (Get-FileHash $dll).Hash)
    Copy-Item $old "$d\mods\VODKA-CarPacks.dll" -Force;Check 'our old loader is removed by uninstall' ((Run uninstall $d $c) -eq 0 -and (Snap $d) -eq $b)
  }else{Check 'old loader present for the test' $false}
  $d=New-Launcher 'Keep' 'vodka.exe';Pack "$d\cars" 'Someone' '0x99' 'mine';[void](Run install $d $c);[IO.File]::WriteAllText("$d\cars\Car-A\car\a.bin",'edit')
  Check 'uninstall keeps other cars, edited files and the loader' ((Run uninstall $d $c) -eq 0 -and (Test-Path "$d\cars\Someone\patches.txt") -and (Test-Path "$d\cars\Car-A\car\a.bin") -and !(Test-Path "$d\cars\Car-B") -and (Test-Path "$d\mods\VODKA-CarPacks.dll"))
  $d=New-Launcher 'Broken' 'vodka.exe';$b=Snap $d;$x="$T\bad download";Pack $x 'Car-A' '0x10' 'aaaa';[IO.File]::WriteAllText("$x\Car-A\car\a.bin",'aa');Check 'incomplete download refused' ((Run install $d $x) -eq 1 -and (Snap $d) -eq $b)
  $d=New-Launcher 'Empty' 'vodka.exe';[void](New-Item -ItemType Directory "$T\none");Check 'no car: clear message' ((Run install $d "$T\none") -eq 1 -and $script:out -match 'No car or sound found')
  # recipe: a tiny fake levels.rpf with one block at 0x40; the recipe keeps 'stock ', adds 'NEW!' and copies the end
  function Sha($b){,([Security.Cryptography.SHA256]::Create().ComputeHash([byte[]]$b))}
  $asc=[Text.Encoding]::ASCII;$o=$asc.GetBytes('stock data of the game');$n=$asc.GetBytes('stock NEW! of the game')
  $m=New-Object IO.MemoryStream;$z=New-Object IO.Compression.DeflateStream($m,[IO.Compression.CompressionMode]::Compress,$true);$z.Write($o,0,$o.Length);$z.Close();$st=[byte[]](0x78,0xda)+$m.ToArray()+(New-Object byte[] 9)
  [void](New-Item -ItemType Directory "$T\game","$T\recipes\Car-R");$g=(New-Object byte[] 64)+$st+(New-Object byte[] 40);[IO.File]::WriteAllBytes("$T\game\levels.rpf",$g)
  $m=New-Object IO.MemoryStream;$z=New-Object IO.Compression.DeflateStream($m,[IO.Compression.CompressionMode]::Compress,$true);$w=New-Object IO.BinaryWriter($z)
  $w.Write('levels.rpf');$w.Write([byte[]](1,64,$st.Length,$o.Length));$w.Write([byte[]](Sha $o));$w.Write([byte[]](Sha $n));$w.Write([byte[]](0,6,0));$w.Write([byte]4);$w.Write($asc.GetBytes('NEW!'));$w.Write([byte[]](12,10));$w.Flush();$z.Close()
  $rb=$asc.GetBytes('VRV1')+$m.ToArray();[IO.File]::WriteAllBytes("$T\recipes\Car-R\recipe.bin",$rb);$gs=Snap "$T\game"
  $d=New-Launcher 'Recipe' 'vodka.exe';$b=Snap $d
  Check 'recipe: car rebuilt from the game' ((Run install $d "$T\recipes" "$T\game") -eq 0 -and (Test-Path "$d\cars\Car-R\car\40.bin") -and [IO.File]::ReadAllText("$d\cars\Car-R\car\40.bin") -ceq 'stock NEW! of the game' -and [IO.File]::ReadAllText("$d\cars\Car-R\patches.txt") -match "levels.rpf`t0x40`t22`tcar\\40.bin")
  Check 'recipe: game file unchanged' ((Snap "$T\game") -eq $gs)
  Check 'recipe: second install then uninstall' ((Run install $d "$T\recipes" "$T\game") -eq 0 -and (Run uninstall $d "$T\recipes") -eq 0 -and (Snap $d) -eq $b)
  $g2=[byte[]]$g.Clone();$g2[70]=$g2[70] -bxor 1;[void](New-Item -ItemType Directory "$T\game2");[IO.File]::WriteAllBytes("$T\game2\levels.rpf",$g2)
  Check 'recipe: modified game refused, nothing changed' ((Run install $d "$T\recipes" "$T\game2") -eq 1 -and $script:out -match '1\.0\.2\.1' -and (Snap $d) -eq $b)
  Check 'recipe: wrong game folder refused' ((Run install $d "$T\recipes" $T) -eq 1 -and (Snap $d) -eq $b)
  $rb[$rb.Length-6]=$rb[$rb.Length-6] -bxor 255;[IO.File]::WriteAllBytes("$T\recipes\Car-R\recipe.bin",$rb);Check 'recipe: damaged download refused' ((Run install $d "$T\recipes" "$T\game") -eq 1 -and (Snap $d) -eq $b);$rb[$rb.Length-6]=$rb[$rb.Length-6] -bxor 255;[IO.File]::WriteAllBytes("$T\recipes\Car-R\recipe.bin",$rb)
  # sounds: a tiny fake audio.rpf, stored without compression
  $so=$asc.GetBytes('....the game engine sound....');$sn=$asc.GetBytes('game V8!!!');[IO.File]::WriteAllBytes("$T\game\audio.rpf",$so)
  $m=New-Object IO.MemoryStream;$z=New-Object IO.Compression.DeflateStream($m,[IO.Compression.CompressionMode]::Compress,$true);$w=New-Object IO.BinaryWriter($z)
  $w.Write('audio.rpf');$w.Write([byte[]](1,8,10,10));$w.Write([byte[]](Sha ([byte[]]$so[8..17])));$w.Write([byte[]](Sha $sn));$w.Write([byte[]](0,5,0));$w.Write([byte]5);$w.Write($asc.GetBytes('V8!!!'));$w.Write([byte]0);$w.Flush();$z.Close()
  $sr="$T\sounds src";[void](New-Item -ItemType Directory "$sr\Valoria-Sound-S");[IO.File]::WriteAllBytes("$sr\Valoria-Sound-S\recipe.bin",$asc.GetBytes('VRV1')+$m.ToArray());$gs=Snap "$T\game"
  $car='cars\Car-R\patches.txt';$snd='cars\Valoria-Sound-S\patches.txt'
  function Has($d,$c,$s){(Test-Path "$d\$car") -eq $c -and (Test-Path "$d\$snd") -eq $s}
  $d=New-Launcher 'Both' 'vodka.exe';$b=Snap $d
  Check 'choice both: car and sound' ((Run install $d "$T\recipes" "$T\game" both $sr) -eq 0 -and (Has $d $true $true) -and [IO.File]::ReadAllText("$d\cars\Valoria-Sound-S\sound\8.bin") -ceq 'game V8!!!' -and [IO.File]::ReadAllText("$d\$snd") -match "audio.rpf`t0x8`t10`tsound\\8.bin")
  Check 'remove sounds only: car and loader stay' ((Run uninstall $d "$T\recipes" '' sounds) -eq 0 -and (Has $d $true $false) -and (Test-Path "$d\mods\VODKA-CarPacks.dll"))
  Check 'then remove cars: folder restored' ((Run uninstall $d "$T\recipes" '' cars) -eq 0 -and (Snap $d) -eq $b)
  Check 'choice cars: no sound' ((Run install $d "$T\recipes" "$T\game" cars $sr) -eq 0 -and (Has $d $true $false))
  Check 'sounds added later beside the cars' ((Run install $d "$T\recipes" "$T\game" sounds $sr) -eq 0 -and (Has $d $true $true))
  Check 'remove cars only: sound and loader stay' ((Run uninstall $d "$T\recipes" '' cars) -eq 0 -and (Has $d $false $true) -and (Test-Path "$d\mods\VODKA-CarPacks.dll"))
  Check 'then remove everything: folder restored' ((Run uninstall $d "$T\recipes") -eq 0 -and (Snap $d) -eq $b)
  Check 'choice sounds: no car' ((Run install $d "$T\recipes" "$T\game" sounds $sr) -eq 0 -and (Has $d $false $true) -and (Run uninstall $d "$T\recipes") -eq 0 -and (Snap $d) -eq $b)
  Check 'sounds asked but not in the download' ((Run install $d "$T\recipes" "$T\game" sounds) -eq 1 -and $script:out -match 'has no sounds' -and (Snap $d) -eq $b)
  Check 'game files unchanged' ((Snap "$T\game") -eq $gs)
  # the menus, answered through standard input
  function Ask($action,$answers,$dir){$o=($answers -join "`n")|& $ps -NoProfile -ExecutionPolicy Bypass -File $S -Action $action -Launcher $dir -Cars "$T\recipes" -Sounds $sr -Game "$T\game"|Out-String;$script:out=$o;$LASTEXITCODE}
  Check 'menu: 3 then Y installs sounds only' ((Ask install @('3','Y') $d) -eq 0 -and (Has $d $false $true) -and $script:out -match 'want to install\?')
  Check 'menu: 1 then Y completes with the cars' ((Ask install @('1','Y') $d) -eq 0 -and (Has $d $true $true))
  Check 'menu: remove, 2 takes the cars away' ((Ask uninstall @('2') $d) -eq 0 -and (Has $d $false $true))
  Check 'menu: nothing to choose, removes the rest' ((Ask uninstall @() $d) -eq 0 -and (Snap $d) -eq $b)
  Check 'menu: unknown answer changes nothing' ((Ask install @('9') $d) -eq 1 -and (Snap $d) -eq $b)
  Check 'menu: N changes nothing' ((Ask install @('1','N') $d) -eq 0 -and (Snap $d) -eq $b)
  [IO.File]::WriteAllText("$T\game\audio.rpf",'....the other build sound....');Check 'other game sound file refused' ((Run install $d "$T\recipes" "$T\game" both $sr) -eq 1 -and $script:out -match '1\.0\.2\.1' -and (Snap $d) -eq $b)
  Remove-Item "$T\game\audio.rpf";Check 'missing audio.rpf: clear message' ((Run install $d "$T\recipes" "$T\game" sounds $sr) -eq 1 -and $script:out -match 'no audio.rpf' -and (Snap $d) -eq $b)
  Check 'no build folder left behind' (!(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'valoria-build-*'))
  $q=Split-Path -Parent $PSScriptRoot;$bi=[IO.File]::ReadAllText("$q\install.bat");$bu=[IO.File]::ReadAllText("$q\uninstall.bat")
  Check 'install.bat opens the Discord invite, uninstall.bat does not' ($bi.Contains('start "" "https://discord.gg/JAhaAT8bnj"') -and !$bu.Contains('discord'))
}finally{Remove-Item -LiteralPath $T -Recurse -Force}
if($bad){"$bad failure(s)";exit 1};'all passed'
