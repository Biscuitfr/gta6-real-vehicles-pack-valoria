# Offline tests on fake launchers, in a temporary folder. No real launcher or game file is touched.
# -Part launchers, content or update runs a third of them; the three can run at the same time.
param([ValidateSet('all','launchers','content','update')][string]$Part='all')
$ErrorActionPreference='Stop';$S=Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts\cars.ps1';$T=Join-Path ([IO.Path]::GetTempPath()) ('valoria-cars-'+[guid]::NewGuid().ToString('N'));$script:bad=0
$ps="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
function Run($action,$dir,$cars,$game,$content,$sounds="$T\no sounds"){$x=@('-Sounds',$sounds);if($game){$x+='-Game',$game};if($content){$x+='-Content',$content};$o=& $ps -NoProfile -ExecutionPolicy Bypass -File $S -Action $action -Launcher $dir -Cars $cars -Yes @x|Out-String;$script:out=$o;$LASTEXITCODE}
function Check($n,$ok){if($ok){"ok    $n"}else{"FAIL  $n";$script:out;$script:bad++}}
function Snap($d){(Get-ChildItem -LiteralPath $d -Recurse -File -Force|Sort-Object FullName|ForEach-Object{$_.FullName+(Get-FileHash -LiteralPath $_.FullName).Hash}) -join "`n"}
function Pack($root,$name,$off,$text){$d=Join-Path $root $name;[void](New-Item -ItemType Directory -Force "$d\car");[IO.File]::WriteAllText("$d\car\a.bin",$text);[IO.File]::WriteAllText("$d\patches.txt","# test`r`nlevels.rpf`t$off`t$($text.Length)`tcar\a.bin`r`n")}
function New-Launcher($rel,$exe,$text='x'){$d=Join-Path $T $rel;[void](New-Item -ItemType Directory -Force "$d\mods");[IO.File]::WriteAllText("$d\$exe",$text);[IO.File]::WriteAllText("$d\mods\other.dll",'other');$d}
try{
  [void](New-Item -ItemType Directory "$T\temp");$env:TEMP="$T\temp";$env:TMP=$env:TEMP;$env:SUSPECT_HOME="$T\no suspect"
  $dll=Join-Path (Split-Path -Parent $PSScriptRoot) 'loader\VODKA-CarPacks.dll'
  $c="$T\cars src";Pack $c 'Car-A' '0x10' 'aaaa';Pack $c 'Car-B' '0x20' 'bbbbbb'
  if($Part -in 'all','launchers'){
  $cases=@(@('VODKA','vodka.exe',''),@('Larp More\bin','larp.exe','Larp More'),@('SHADDER\engine','shadder-v11-engine.exe','SHADDER'),@('Jaxe\bin','jaxe.exe','Jaxe'))
  foreach($k in $cases){
    $d=New-Launcher $k[0] $k[1];$sel=if($k[2]){Join-Path $T $k[2]}else{$d};$before=Snap $d
    Check "$($k[1]) install" ((Run install $sel $c) -eq 0 -and (Test-Path "$d\cars\Car-A\patches.txt") -and (Test-Path "$d\cars\Car-B\car\a.bin") -and (Test-Path "$d\mods\VODKA-CarPacks.dll"))
    $mid=Snap $d;Check "$($k[1]) second install changes nothing" ((Run install $sel $c) -eq 0 -and (Snap $d) -eq $mid)
    Check "$($k[1]) uninstall restores the folder" ((Run uninstall $sel $c) -eq 0 -and (Snap $d) -eq $before -and !(Test-Path "$d\cars"))
  }
  $d=New-Launcher 'Other' 'new.exe' (('z'*5MB)+'larp-image-'+'DStorageGetFactory');Check 'unknown engine of the same family' ((Run install $d $c) -eq 0 -and $script:out -match 'untested')
  $d=New-Launcher 'Jaxe trick\bin' 'jaxe.exe';[IO.File]::WriteAllText("$d\vodka.exe",'x');Check 'Jaxe with a vodka.exe added by hand: still Jaxe' ((Run install $d $c) -eq 0 -and $script:out -match '(?m)^Jaxe  ')
  $d=New-Launcher 'Wrong' 'game.exe';$b=Snap $d;Check 'unrelated folder refused' ((Run install $d $c) -eq 1 -and (Snap $d) -eq $b)
  $d=New-Launcher 'Clash' 'vodka.exe';Pack "$d\cars" 'Someone' '0x20' 'other!';$b=Snap $d;Check 'same car from another mod: nothing changed' ((Run install $d $c) -eq 1 -and (Snap $d) -eq $b)
  $d=New-Launcher 'Loader' 'vodka.exe';[IO.File]::WriteAllText("$d\mods\VODKA-CarPacks.dll",'other version');$b=Snap $d;Check 'different loader kept, nothing changed' ((Run install $d $c) -eq 1 -and (Snap $d) -eq $b)
  $d=New-Launcher 'Up\bin' 'larp.exe';[void](New-Item -ItemType Directory "$T\Up\mods");Copy-Item (Join-Path (Split-Path -Parent $PSScriptRoot) 'loader\VODKA-CarPacks.dll') "$T\Up\mods"
  Check 'loader already one level up: not added twice' ((Run install $d $c) -eq 0 -and !(Test-Path "$d\mods\VODKA-CarPacks.dll") -and (Run uninstall $d $c) -eq 0 -and (Test-Path "$T\Up\mods\VODKA-CarPacks.dll"))
  # LARP More Better 0.9: old engine in bin, new one made in the main folder by its setup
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
  foreach($v in '1.0.0','1.1.1'){$old=Join-Path $PSScriptRoot "loader\VODKA-CarPacks-$v.dll"
  if(Test-Path $old){
    $d=New-Launcher "Renew $v" 'vodka.exe';$b=Snap $d;[void](Run install $d $c);Copy-Item $old "$d\mods\VODKA-CarPacks.dll" -Force
    Check "our loader $v is updated, cars kept" ((Run install $d $c) -eq 0 -and $script:out -match 'loader updated' -and (Get-FileHash "$d\mods\VODKA-CarPacks.dll").Hash -eq (Get-FileHash $dll).Hash)
    Copy-Item $old "$d\mods\VODKA-CarPacks.dll" -Force;Check "our loader $v is removed by uninstall" ((Run uninstall $d $c) -eq 0 -and (Snap $d) -eq $b)
  }else{Check 'old loader present for the test' $false}}
  $d=New-Launcher 'Keep' 'vodka.exe';Pack "$d\cars" 'Someone' '0x99' 'mine';[void](Run install $d $c);[IO.File]::WriteAllText("$d\cars\Car-A\car\a.bin",'edit')
  Check 'uninstall keeps other cars, edited files and the loader' ((Run uninstall $d $c) -eq 0 -and (Test-Path "$d\cars\Someone\patches.txt") -and (Test-Path "$d\cars\Car-A\car\a.bin") -and !(Test-Path "$d\cars\Car-B") -and (Test-Path "$d\mods\VODKA-CarPacks.dll"))
  $d=New-Launcher 'Broken' 'vodka.exe';$b=Snap $d;$x="$T\bad download";Pack $x 'Car-A' '0x10' 'aaaa';[IO.File]::WriteAllText("$x\Car-A\car\a.bin",'aa');Check 'incomplete download refused' ((Run install $d $x) -eq 1 -and (Snap $d) -eq $b)
  $d=New-Launcher 'Empty' 'vodka.exe';[void](New-Item -ItemType Directory "$T\none");Check 'no car: clear message' ((Run install $d "$T\none") -eq 1 -and $script:out -match 'No car or sound found')
  # the graphical installer: its exact command line, output read through a pipe, folders with accents, spaces, apostrophes and brackets
  function Lit($s){"'"+[Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent($s)+"'"}
  function Exe($tail,$script=$S){
    $i=New-Object Diagnostics.ProcessStartInfo($ps,('-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "'+"& $(Lit $script) $tail; exit `$LASTEXITCODE".Replace('"','\"')+'"'));$i.UseShellExecute=$false;$i.CreateNoWindow=$true;$i.RedirectStandardOutput=$true
    $p=[Diagnostics.Process]::Start($i);$script:out=$p.StandardOutput.ReadToEnd();$p.WaitForExit();$p.ExitCode
  }
  function Fields($tag){foreach($l in $script:out -split "`r?`n"){if($l.StartsWith("@$tag|")){,@($l.Split('|')|Select-Object -Skip 1|ForEach-Object{[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($_))})}}}
  function Left{@(Get-ChildItem -LiteralPath "$T\temp" -Directory -Filter 'valoria-build-*').Count}
  $odd="$([char]0xC9)t$([char]0xE9) d'ici $([char]0x2019) [1]";$d1=New-Launcher "$odd\un" 'vodka.exe';$d2=New-Launcher "$odd\deux" 'tequila.exe';$b1=Snap $d1;$b2=Snap $d2;$two="$(Lit $d1),$(Lit $d2)"
  $src="-Cars $(Lit $c) -Sounds $(Lit "$T\no sounds") -Yes";[void](Run install $d1 $c);$m=Snap $d1
  $r=Exe "-Action launchers -Launcher $two";$f=@(Fields launcher)
  Check 'exe: list, given folders with what is installed' ($r -eq 0 -and $f.Count -eq 2 -and ($f[0] -join '|') -ceq "$d1|VODKA|Car-A,Car-B" -and ($f[1] -join '|') -ceq "$d2|Tequila|" -and $script:out.Trim() -cmatch '^@launcher\|\S+\r?\n@launcher\|\S+$' -and (Snap $d1) -eq $m)
  $env:VALORIA_TEST=$T;$x='"%VALORIA_TEST%\'+$odd+'\un\vodka.exe"';$r=Exe "-Action launchers -Launcher $(Lit $x)";$f=@(Fields launcher);Check 'exe: list, quoted path of the exe with a variable' ($r -eq 0 -and $f.Count -eq 1 -and $f[0][0] -ceq $d1)
  $x=New-Launcher "$odd\rien" 'game.exe';Check 'exe: list, unsupported folder refused' ((Exe "-Action launchers -Launcher $(Lit $d1),$(Lit $x)") -eq 1 -and $script:out -match 'Stopped: No supported launcher in: ' -and !(Fields launcher))
  Check 'exe: list, missing folder refused' ((Exe "-Action launchers -Launcher $(Lit "$T\nowhere")") -eq 1 -and $script:out -match 'No supported launcher in: ')
  [void](Run uninstall $d1 $c);$x=New-Launcher "$odd\abime" 'vodka.exe';[void](New-Item -ItemType Directory "$x\cars");[IO.File]::WriteAllText("$x\cars\valoria-cars.json",'{broken')
  $r=Exe "-Action launchers -Launcher $(Lit $x),$(Lit $d2)";$f=@(Fields launcher);Check 'exe: list, a damaged record does not hide the others' ($r -eq 0 -and $f.Count -eq 2 -and $f[0][2] -ceq '' -and $f[1][0] -ceq $d2)
  # a tiny fake game and a recipe that replaces its only block
  $own=[Text.Encoding]::ASCII.GetBytes('stock data');$new=[Text.Encoding]::ASCII.GetBytes('new car!!!');$h=[Security.Cryptography.SHA256]::Create();$gd="$T\$odd\jeu";$rs="$T\$odd\recipes";[void](New-Item -ItemType Directory $gd,"$rs\Car-R")
  $m=New-Object IO.MemoryStream;$z=New-Object IO.Compression.DeflateStream($m,[IO.Compression.CompressionMode]::Compress,$true);$z.Write($own,0,10);$z.Close();$st=[byte[]](0x78,0xda)+$m.ToArray()+(New-Object byte[] 9);[IO.File]::WriteAllBytes("$gd\levels.rpf",[byte[]]((New-Object byte[] 64)+$st+(New-Object byte[] 40)))
  $m=New-Object IO.MemoryStream;$z=New-Object IO.Compression.DeflateStream($m,[IO.Compression.CompressionMode]::Compress,$true);$w=New-Object IO.BinaryWriter($z);$w.Write('levels.rpf');$w.Write([byte[]](1,64,$st.Length,10));$w.Write([byte[]]$h.ComputeHash($own));$w.Write([byte[]]$h.ComputeHash($new));$w.Write([byte]10);$w.Write($new);$w.Write([byte]0);$w.Flush();$z.Close()
  [IO.File]::WriteAllBytes("$rs\Car-R\recipe.bin",[Text.Encoding]::ASCII.GetBytes('VRV1')+$m.ToArray());$gs=Snap $gd
  Check 'exe: game of another size refused' ((Exe "-Action game -Game $(Lit $gd)") -eq 1 -and $script:out -match 'not from build 1\.0\.2\.1' -and !(Fields game))
  Check 'exe: folder without a game refused' ((Exe "-Action game -Game $(Lit $d1)") -eq 1 -and $script:out -match 'No levels\.rpf there')
  # the right size, in a copy of the installer that expects the fake game's
  $q="$T\$odd\copy";[void](New-Item -ItemType Directory $q);$x=[IO.File]::ReadAllText($S);$y=$x.Replace('$GameSize=76155065056',"`$GameSize=$((Get-Item -LiteralPath "$gd\levels.rpf").Length)");[IO.File]::WriteAllText("$q\cars.ps1",$y)
  $x1='"'+$gd+'"';$r=Exe "-Action game -Game $(Lit $x1)" "$q\cars.ps1";$f=@(Fields game);Check 'exe: right game accepted, full path given' ($x -ne $y -and $r -eq 0 -and $f.Count -eq 1 -and $f[0][0] -ceq "$gd\levels.rpf" -and $script:out.Trim() -cmatch '^@game\|\S+$')
  # -Cancel: the file is there before the first car is built, or (packs that need no building) at the last check
  $stop="$T\$odd\stop";$car="-Content both -Cars $(Lit $rs) -Sounds $(Lit "$T\no sounds") -Game $(Lit $gd) -Yes";[IO.File]::WriteAllText($stop,'')
  Check 'exe: cancel before a car is built, nothing changed or left' ((Exe "-Action install -Launcher $two $car -Cancel $(Lit $stop)") -eq 1 -and $script:out -match 'Stopped: Cancelled\. Nothing was changed\.' -and $script:out -match 'Building on your PC' -and $script:out -notmatch 'building Car-R|@install' -and (Snap $d1) -eq $b1 -and (Snap $d2) -eq $b2 -and !(Left))
  Check 'exe: cancel just before the install, nothing changed or left' ((Exe "-Action install -Launcher $two $src -Cancel $(Lit $stop)") -eq 1 -and $script:out -match 'Cancelled\. Nothing was changed\.' -and $script:out -notmatch '@install' -and (Snap $d1) -eq $b1 -and (Snap $d2) -eq $b2 -and !(Left))
  Remove-Item -LiteralPath $stop
  Check 'exe: two launchers at once, @install between build and install' ((Exe "-Action install -Launcher $two $car -Cancel $(Lit $stop)") -eq 0 -and $script:out -match '(?s)building Car-R.*\n@install\r?\n.*installed: Car-R.*installed: Car-R.*Done\.' -and ([regex]::Matches($script:out,'@install')).Count -eq 1 -and !@($d1,$d2|Where-Object{[IO.File]::ReadAllText("$_\cars\Car-R\car\40.bin") -cne 'new car!!!'}) -and !(Left))
  Check 'exe: without -Cancel no @install line' ((Exe "-Action install -Launcher $two $car") -eq 0 -and $script:out -match 'already installed: Car-R' -and $script:out -notmatch '@install')
  Check 'exe: two launchers uninstalled, folders and game as before' ((Exe "-Action uninstall -Launcher $two -Yes") -eq 0 -and (Snap $d1) -eq $b1 -and (Snap $d2) -eq $b2 -and (Snap $gd) -eq $gs)
    # the search itself, on a made-up user: where VODKA-Setup.exe installs, a Desktop in OneDrive, folders noted in the launchers' settings, a folder in the user's home
    $keep=@{};foreach($v in 'USERPROFILE','LOCALAPPDATA','APPDATA','OneDrive'){$keep[$v]=[Environment]::GetEnvironmentVariable($v)}
    $u="$T\user";$env:USERPROFILE=$u;$env:LOCALAPPDATA="$u\AppData\Local";$env:APPDATA="$u\AppData\Roaming";$env:OneDrive="$u\OneDrive"
    $w=@(New-Launcher 'user\AppData\Local\VODKA' 'vodka.exe')+@(New-Launcher 'user\OneDrive\Bureau\Mon VODKA' 'vodka.exe')+@(New-Launcher 'user\Stuff\Tequila' 'tequila.exe')+@(New-Launcher 'far\1\2\3\4\5\6\nothing special' 'vodka-continued.exe')
    foreach($n in 'app.a','app.b','app.c'){[void](New-Item -ItemType Directory -Force "$env:APPDATA\$n")}
    [IO.File]::WriteAllText("$env:APPDATA\app.a\launcher-config.json",(@{paths=@{larpExe="$($w[3])\vodka-continued.exe";gameDir="$T\nowhere"}}|ConvertTo-Json));[IO.File]::WriteAllText("$env:APPDATA\app.b\launcher-config.json",'{ damaged');[IO.File]::WriteAllText("$env:APPDATA\app.c\launcher-config.json",'{"paths":{"larpExe":"Z:\\gone\\vodka.exe"}}')
    $r=Exe '-Action launchers';$f=@(Fields 'launcher'|ForEach-Object{$_[0]})
    foreach($d in $w){Check "search: finds $($d.Substring($T.Length+1))" ($r -eq 0 -and @($f|Where-Object{$_ -eq $d}).Count -eq 1)}
    $r=Exe "-Action launchers -Launcher $(Lit "$u\Stuff")";$f=@(Fields 'launcher');Check 'search: the folder above the launcher is enough' ($r -eq 0 -and $f.Count -eq 1 -and $f[0][0] -eq $w[2])
    foreach($v in $keep.Keys){[Environment]::SetEnvironmentVariable($v,$keep[$v])}
  }
  if($Part -in 'all','content'){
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
  $z40="$d\cars\Car-R\car\40.z";$ok=(Test-Path $z40) -and (Get-Item $z40).Length -eq $st.Length;if($ok){$q=[IO.File]::ReadAllBytes($z40);$i=New-Object IO.Compression.DeflateStream((New-Object IO.MemoryStream(,[byte[]]$q[2..($q.Length-1)])),[IO.Compression.CompressionMode]::Decompress);$ok=(New-Object IO.StreamReader($i)).ReadToEnd() -ceq 'stock NEW! of the game'}
  Check 'recipe: stored form for native engines, in the same space' $ok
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
  # a pasted path, in a hidden folder that the Windows folder window does not show. These look for real launchers first, read only.
  function Paste($action,$answers){$o=($answers -join "`n")|& $ps -NoProfile -ExecutionPolicy Bypass -File $S -Action $action -Cars $c -Sounds "$T\no sounds" -Yes|Out-String;$script:out=$o;$LASTEXITCODE}
  $h=New-Launcher 'App Data, hidden\my launcher' 'vodka.exe';(Get-Item -LiteralPath (Split-Path -Parent $h)).Attributes='Directory,Hidden';$hb=Snap $h;$env:VALORIA_TEST=$T
  Check 'paste: quoted path in a hidden folder' ((Paste install @("`"$h`"")) -eq 0 -and (Test-Path "$h\cars\Car-A\patches.txt"))
  Check 'paste: F, wrong path, then the path of the exe with a variable' ((Paste uninstall @('F',"$T\nowhere",'"%VALORIA_TEST%\App Data, hidden\my launcher\vodka.exe"')) -eq 0 -and $script:out -match 'Folder not found' -and (Snap $h) -eq $hb)
  Check 'paste: wrong path at the menu changes nothing' ((Paste install @("$T\nowhere")) -eq 1 -and $script:out -match 'Folder not found' -and (Snap $h) -eq $hb)
  Check 'paste: folder without a launcher, clear message' ((Paste install @("$T\game")) -eq 1 -and $script:out -match 'No supported launcher in')
  $h2=New-Launcher 'Hidden itself' 'vodka.exe';(Get-Item -LiteralPath $h2).Attributes='Directory,Hidden';(Get-Item -LiteralPath "$T\game").Attributes='Directory,Hidden'
  Check 'launcher and game folders hidden themselves' ((Run install $h2 "$T\recipes" "$T\game") -eq 0 -and (Test-Path "$h2\cars\Car-R\patches.txt"))
  (Get-Item -LiteralPath "$T\game" -Force).Attributes='Directory'
  [IO.File]::WriteAllText("$T\game\audio.rpf",'....the other build sound....');Check 'other game sound file refused' ((Run install $d "$T\recipes" "$T\game" both $sr) -eq 1 -and $script:out -match '1\.0\.2\.1' -and (Snap $d) -eq $b)
  Remove-Item "$T\game\audio.rpf";Check 'missing audio.rpf: clear message' ((Run install $d "$T\recipes" "$T\game" sounds $sr) -eq 1 -and $script:out -match 'no audio.rpf' -and (Snap $d) -eq $b)
  Check 'no build folder left behind' (!(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'valoria-build-*'))
  $q=Split-Path -Parent $PSScriptRoot;$bi=[IO.File]::ReadAllText("$q\install.bat");$bu=[IO.File]::ReadAllText("$q\uninstall.bat")
  Check 'install.bat opens the Discord invite, uninstall.bat does not' ($bi.Contains('start "" "https://discord.gg/JAhaAT8bnj"') -and !$bu.Contains('discord'))
  }
  if($Part -in 'all','update'){
  # Tequila and Vodka Continued: the mods folder is beside the launcher, the native engine one folder below
  foreach($k in @(@('Tequila','tequila.exe','tequila-native.exe'),@('Vodka Continued','vodka-continued.exe','hustler.exe'))){
    $d=New-Launcher $k[0] $k[1];[void](New-Item -ItemType Directory "$d\native");[IO.File]::WriteAllText("$d\native\$($k[2])",'x');$b=Snap $d
    Check "$($k[0]): installed beside the launcher" ((Run install $d $c) -eq 0 -and $script:out -match $k[0] -and (Test-Path "$d\cars\Car-A\patches.txt") -and (Test-Path "$d\mods\VODKA-CarPacks.dll"))
    Check "$($k[0]): its native folder gives the same place" ((Run install "$d\native" $c) -eq 0 -and !(Test-Path "$d\native\cars"))
    Check "$($k[0]): uninstall restores the folder" ((Run uninstall $d $c) -eq 0 -and (Snap $d) -eq $b)
  }
  # Suspect: engines in its data folder, the launcher anywhere
  $h="$T\Suspect data";$l="$T\Suspect launcher";[void](New-Item -ItemType Directory $l,"$h\launcher");[IO.File]::WriteAllText("$l\Suspect-Launcher.exe",'x');$env:SUSPECT_HOME=$h;$real=$env:LOCALAPPDATA;$env:LOCALAPPDATA="$T\temp"
  Check 'Suspect without an engine: clear message' ((Run install $l $c) -eq 1 -and $script:out -match 'no engine yet' -and !(Test-Path "$h\cars"))
  [void](New-Item -ItemType Directory "$h\versions\v3.1.0","$h\native");[IO.File]::WriteAllText("$h\versions\v3.1.0\suspect-classic.exe",'x');[IO.File]::WriteAllText("$h\native\suspect-native.exe",'x');$b=Snap $h
  $i=0;foreach($p in $l,$h,"$h\versions\v3.1.0","$h\native"){$i++;Check "Suspect, folder $i of 4: installed in its data folder" ((Run install $p $c) -eq 0 -and (Test-Path "$h\cars\Car-A\patches.txt") -and (Test-Path "$h\mods\VODKA-CarPacks.dll") -and !(Test-Path "$h\versions\v3.1.0\cars") -and !(Test-Path "$h\native\cars"));Check "Suspect, folder $i of 4: uninstall" ((Run uninstall $p $c) -eq 0 -and (Snap $h) -eq $b)}
  $env:LOCALAPPDATA=$real;$env:SUSPECT_HOME="$T\no suspect"
  # a newer download over an older install
  $n="$T\cars new";Pack $n 'Car-A' '0x10' 'AAAA';Pack $n 'Car-B' '0x20' 'bbbbbb';Pack $n 'Car-C' '0x30' 'cc';[IO.File]::WriteAllText("$n\Car-A\car\a.z",'z')
  $d=New-Launcher 'Update' 'vodka.exe';$b=Snap $d;[void](Run install $d $c)
  Check 'update: changed car replaced, same car kept, new car added' ((Run install $d $n) -eq 0 -and $script:out -match 'updated: Car-A' -and $script:out -match 'already installed: Car-B' -and $script:out -match 'installed: Car-C' -and [IO.File]::ReadAllText("$d\cars\Car-A\car\a.bin") -ceq 'AAAA' -and (Test-Path "$d\cars\Car-A\car\a.z") -and !(Get-ChildItem "$d\cars" -Directory -Filter '_*'))
  $m=Snap $d;Check 'update: again changes nothing' ((Run install $d $n) -eq 0 -and (Snap $d) -eq $m)
  Move-Item "$d\cars\Car-A" "$d\cars\_valoria-old-Car-A";Check 'update interrupted half way: put right by the next one' ((Run install $d $n) -eq 0 -and (Snap $d) -eq $m)
  Check 'update: uninstall restores the folder' ((Run uninstall $d $n) -eq 0 -and (Snap $d) -eq $b)
  [void](Run install $d $c);[IO.File]::WriteAllText("$d\cars\Car-A\car\a.bin",'edit');$m=Snap $d;Check 'update: edited car is not replaced, nothing changed' ((Run install $d $n) -eq 1 -and $script:out -match "different 'Car-A'" -and (Snap $d) -eq $m)
  $d=New-Launcher 'Not ours' 'vodka.exe';Pack "$d\cars" 'Car-A' '0x10' 'mine';$m=Snap $d;Check 'update: car with our name but not from us is kept' ((Run install $d $n) -eq 1 -and (Snap $d) -eq $m)
  # two cars with lamps in the same block
  function Pack2($root,$name,$off,$text,$lamps){Pack $root $name $off $text;$q="$root\$name";[IO.File]::WriteAllText("$q\car\l.bin",$lamps);[IO.File]::WriteAllText("$q\car\l.z","z$lamps");[IO.File]::AppendAllText("$q\patches.txt","levels.rpf`t0x77`t$($lamps.Length)`tcar\l.bin`r`n")}
  $e="$T\cars lamps";Pack2 $e 'Car-L1' '0x1' 'one' 'both lamps';Pack2 $e 'Car-L2' '0x2' 'two' 'both lamps'
  $d=New-Launcher 'Lamps' 'vodka.exe';$b=Snap $d;Check 'shared lamps: the same block in two cars is fine' ((Run install $d $e) -eq 0 -and (Run install $d $e) -eq 0 -and (Run uninstall $d $e) -eq 0 -and (Snap $d) -eq $b)
  $f="$T\cars lamps 2";Pack2 $f 'Car-L1' '0x1' 'one' 'both lamps';Pack2 $f 'Car-L2' '0x2' 'two' 'other lamp';Check 'shared lamps: two different blocks refused' ((Run install $d $f) -eq 1 -and (Snap $d) -eq $b)
  $o="$T\cars old lamps";Pack2 $o 'Car-Old' '0x3' 'old' 'only mine!';[void](Run install $d $o);$m=Snap $d;Check 'shared lamps: unknown block of another car is kept, nothing changed' ((Run install $d $e) -eq 1 -and (Snap $d) -eq $m)
  # the same with that block known as one of our older ones, in a copy of the installer
  $q=Split-Path -Parent $PSScriptRoot;[void](New-Item -ItemType Directory "$T\copy");Copy-Item "$q\scripts","$q\loader" "$T\copy" -Recurse;$S0=$S;$S="$T\copy\scripts\cars.ps1"
  $x=[IO.File]::ReadAllText($S);$y=$x.Replace("`$OldBlocks='","`$OldBlocks='$((Get-FileHash "$o\Car-Old\car\l.bin").Hash)','");[IO.File]::WriteAllText($S,$y)
  Check 'shared lamps: our older block becomes the common one' ($x -ne $y -and (Run install $d $e) -eq 0 -and $script:out -match 'shared lamps updated: Car-Old' -and [IO.File]::ReadAllText("$d\cars\Car-Old\car\l.bin") -ceq 'both lamps' -and [IO.File]::ReadAllText("$d\cars\Car-Old\car\l.z") -ceq 'zboth lamps' -and [IO.File]::ReadAllText("$d\cars\Car-Old\car\a.bin") -ceq 'old')
  $m=Snap $d;Check 'shared lamps: again changes nothing, uninstall removes all' ((Run install $d $e) -eq 0 -and (Snap $d) -eq $m -and (Run uninstall $d $e) -eq 0 -and (Snap $d) -eq $b);$S=$S0
  # packs from two downloads, each with its own rows of one lamp table: recipes on a tiny fake game, that block listed in a copy of the installer
  $asc=[Text.Encoding]::ASCII;$own='game lamps: aaaa bbbb cccc end';$m=New-Object IO.MemoryStream;$z=New-Object IO.Compression.DeflateStream($m,[IO.Compression.CompressionMode]::Compress,$true);$z.Write($asc.GetBytes($own),0,30);$z.Close();$st=[byte[]](0x78,0xda)+$m.ToArray()+(New-Object byte[] 9)
  [void](New-Item -ItemType Directory "$T\game l","$T\copy l");[IO.File]::WriteAllBytes("$T\game l\levels.rpf",(New-Object byte[] 64)+$st+(New-Object byte[] 400))
  function Rec($root,$name,$lamps){
    $m=New-Object IO.MemoryStream;$z=New-Object IO.Compression.DeflateStream($m,[IO.Compression.CompressionMode]::Compress,$true);$w=New-Object IO.BinaryWriter($z);$h=[Security.Cryptography.SHA256]::Create();$n=$asc.GetBytes($lamps)
    $w.Write('levels.rpf');$w.Write([byte[]](1,64,$st.Length,30));$w.Write([byte[]]$h.ComputeHash($asc.GetBytes($own)));$w.Write([byte[]]$h.ComputeHash($n));$w.Write([byte]30);$w.Write($n);$w.Write([byte]0);$w.Flush();$z.Close()
    [void](New-Item -ItemType Directory "$root\$name");[IO.File]::WriteAllBytes("$root\$name\recipe.bin",$asc.GetBytes('VRV1')+$m.ToArray())
  }
  function Lamp($d,$n){$q="$d\cars\$n\car\40";$y=[IO.File]::ReadAllBytes("$q.z");$i=New-Object IO.Compression.DeflateStream((New-Object IO.MemoryStream(,[byte[]]$y[2..($y.Length-1)])),[IO.Compression.CompressionMode]::Decompress);$t=[IO.File]::ReadAllText("$q.bin");if($t -cne (New-Object IO.StreamReader($i)).ReadToEnd() -or $y.Length -ne $st.Length){'bin and z differ'}else{$t}}
  $r1="$T\rows 1";$r2="$T\rows 2";$r3="$T\rows 3";Rec $r1 'Car-M1' 'game lamps: XXXX bbbb cccc end';Rec $r1 'Car-M2' 'game lamps: XXXX bbbb cccc end';Rec $r2 'Car-N' 'game lamps: aaaa bbbb ZZZZ end';Rec $r3 'Car-O' 'game lamps: YYYY bbbb cccc end'
  $q=Split-Path -Parent $PSScriptRoot;Copy-Item "$q\scripts","$q\loader" "$T\copy l" -Recurse;$S="$T\copy l\scripts\cars.ps1";$x=[IO.File]::ReadAllText($S);$y=$x.Replace("`$LampBlocks='","`$LampBlocks='levels.rpf|0x40','");[IO.File]::WriteAllText($S,$y);$g="$T\game l";$both='game lamps: XXXX bbbb ZZZZ end'
  foreach($o in @(@('one then two',$r1,$r2),@('two then one',$r2,$r1))){
    $d=New-Launcher "Rows $($o[0])" 'vodka.exe';$b=Snap $d;[void](Run install $d $o[1] $g)
    Check "joined lamps, $($o[0]): all three cars get both rows" ($x -ne $y -and (Run install $d $o[2] $g) -eq 0 -and $script:out -match 'shared lamps updated' -and (Lamp $d 'Car-M1') -ceq $both -and (Lamp $d 'Car-M2') -ceq $both -and (Lamp $d 'Car-N') -ceq $both)
    $m=Snap $d;Check "joined lamps, $($o[0]): again changes nothing, both downloads" ((Run install $d $o[1] $g) -eq 0 -and $script:out -notmatch 'updated' -and (Run install $d $o[2] $g) -eq 0 -and (Snap $d) -eq $m)
    Check "joined lamps, $($o[0]): same row in two ways refused, nothing changed" ((Run install $d $r3 $g) -eq 1 -and $script:out -match 'replaces the same car' -and (Snap $d) -eq $m)
    Check "joined lamps, $($o[0]): uninstall restores the folder" ((Run uninstall $d $r1) -eq 0 -and (Snap $d) -eq $b)
  }
  $d=New-Launcher 'Rows edited' 'vodka.exe';[void](Run install $d $r1 $g);[IO.File]::WriteAllText("$d\cars\Car-M1\car\40.bin",'game lamps: xxxx bbbb cccc end');$m=Snap $d;Check 'joined lamps: an edited block is kept, nothing changed' ((Run install $d $r2 $g) -eq 1 -and (Snap $d) -eq $m)
  $d1=New-Launcher 'Rows first' 'vodka.exe';$d2=New-Launcher 'Rows second' 'vodka.exe';[void](Run install $d1 $r1 $g)
  $script:out=& $ps -NoProfile -ExecutionPolicy Bypass -Command "& '$S' -Action install -Launcher '$d1','$d2' -Cars '$r2' -Sounds '$T\no sounds' -Game '$g' -Yes"|Out-String
  Check 'joined lamps: two launchers at once, each gets its own' ((Lamp $d1 'Car-N') -ceq $both -and (Lamp $d2 'Car-N') -ceq 'game lamps: aaaa bbbb ZZZZ end');$S=$S0
  }
}finally{Remove-Item -LiteralPath $T -Recurse -Force}
if($bad){"$bad failure(s)";exit 1};'all passed'
