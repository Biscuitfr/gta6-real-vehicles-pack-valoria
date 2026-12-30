# Checks VODKA-CarPacks.dll against stand-in engines, without the game: run.bat <folder> first, then this with the same folder.
param([Parameter(Mandatory)][string]$Built,[string]$Dll,[switch]$Slow)
$ErrorActionPreference='Stop';if(!$Dll){$Dll=Join-Path $Built 'VODKA-CarPacks.dll'}
$T=Join-Path ([IO.Path]::GetTempPath()) ('valoria-loader-'+[guid]::NewGuid().ToString('N'));$bad=0;$n=0
function Put($d,$n,$t){[void](New-Item -ItemType Directory -Force $d);[IO.File]::WriteAllText("$d\$n",$t)}
function Pack($cars,$name,$text){Put "$cars\$name" 'patches.txt' "# test`nlevels.rpf`t0x40`t8`ta.bin`nlevels.rpf`t0x60`t8`tb.bin`n";Put "$cars\$name" 'a.bin' $text;Put "$cars\$name" 'b.bin' 'PLAINNEW'}
# $more: larp.exe's third argument; $log: what the log has to say; $prep: changes the folder first; $sub: a folder of its own
function Test($name,$mode,$bin,$mods,$cars,$want,$more,$log,$prep,$sub){
  $script:n++;$d="$T\$script:n$sub";$b=if($bin){"$d\bin"}else{$d};[void](New-Item -ItemType Directory -Force $b,"$d\$mods");$exe=if($mode -like 'suspect'){'suspect-classic.exe'}else{'larp.exe'};Copy-Item $Built\larp.exe "$b\$exe"
  if($mode -eq 'hosted'){Copy-Item $Built\storage.dll,$Built\larp-image-test.dll $b}elseif($mode -eq 'suspect'){Copy-Item $Built\storage.dll $b;Copy-Item $Built\larp-image-test.dll $b\suspect-image-test.dll}else{Copy-Item $Built\larp_hal.dll $b}
  Copy-Item $Dll "$d\$mods\VODKA-CarPacks.dll";foreach($c in $cars){Pack "$d\$($c[0])" $c[1] $c[2]}
  Put "$d\game" 'levels.rpf' (('.'*0x50)+'STOCK-50'+('.'*8)+'STOCK-60'+('.'*32))
  if($prep){& $prep $d}
  $r=& "$b\$exe" $mode "$d\game\levels.rpf" $more;$ok=$r -eq $want -and (!$log -or [IO.File]::ReadAllText("$d\$mods\VODKA-CarPacks.log") -match $log);if(!$ok){$script:bad++}
  Write-Host ("{0} {1}: {2}" -f $(if($ok){'ok  '}else{'FAIL'}),$name,$r);if(!$ok){Get-Content "$d\$mods\VODKA-CarPacks.log" -ErrorAction SilentlyContinue}
}
# a native engine: levels.rpf holds 8 stored bytes at 0x40 and 0x60; a.z and b.z are the packs' stored forms
function TestNative($name,$bin,$mods,$archive,$z,$want,$exe='test-native.exe',$log,$prep){
  $script:n++;$d="$T\$script:n";$b=if($bin){"$d\native"}else{$d};[void](New-Item -ItemType Directory -Force $b,"$d\mods");Copy-Item $Built\$exe $b;if($exe -eq 'tequila.exe'){Copy-Item $Built\tequila_native.dll $b}
  Copy-Item $Dll "$d\mods\VODKA-CarPacks.dll";Pack "$d\cars" 'P' 'NEWCAR-1';if($z){Put "$d\cars\P" 'a.z' 'packed-A';Put "$d\cars\P" 'b.z' 'packed-B'}
  if($archive -eq 'audio.rpf'){Put "$d\cars\P" 'patches.txt' "audio.rpf`t0x40`t8`ta.bin`n"}
  Put "$d\game" $archive (('.'*0x40)+'STOCK-40'+('.'*8)+'STOCK-50'+('.'*8)+'STOCK-60'+('.'*32))
  if($prep){& $prep $d}
  $r=& "$b\$exe" "$d\game\$archive";$ok=$r -eq $want -and (!$log -or [IO.File]::ReadAllText("$d\mods\VODKA-CarPacks.log") -match $log);if(!$ok){$script:bad++}
  Write-Host ("{0} {1}: {2}" -f $(if($ok){'ok  '}else{'FAIL'}),$name,$r);if(!$ok){Get-Content "$d\mods\VODKA-CarPacks.log" -ErrorAction SilentlyContinue}
}
$new='NEWCAR-1|PLAINNEW|STOCK-50';$stock='zzzzzzzz|STOCK-60|STOCK-50'
try{
  Test 'hosted, all beside the exe (VODKA, LARP bin)' hosted $true 'bin\mods' @(,@('bin\cars','P','NEWCAR-1')) $new
  Test 'hosted, all one level up (LMB before its setup)' hosted $true 'mods' @(,@('cars','P','NEWCAR-1')) $new
  Test 'hosted, dll one level up, cars beside the exe' hosted $true 'mods' @(,@('bin\cars','P','NEWCAR-1')) $new
  Test 'native larp.exe (LMB 0.9)' native $false 'mods' @(,@('cars','P','NEWCAR-1')) $new
  Test 'same pack in both folders: the one beside mods wins' hosted $true 'mods' @(@('cars','P','NEWCAR-1'),@('bin\cars','P','OLDCAR-1')) $new
  Test 'no pack: stock game' native $false 'mods' @() $stock
  Test 'Suspect Classic: its own image name' suspect $true 'mods' @(,@('cars','P','NEWCAR-1')) $new
  $s='STOCK-40|........STOCK-40........STOCK-50........STOCK-60|K-40....|STOCK-40|STOCK-40|STOCK-40'
  $w='packed-A|........packed-A........STOCK-50........packed-B|ed-A....|packed-A|packed-A|packed-A'
  TestNative 'native engine in native\, mods beside its launcher' $true 'mods' 'levels.rpf' $true $w
  TestNative 'native engine beside its mods' $false 'mods' 'levels.rpf' $true $w
  TestNative 'native engine, pack without .z files: stock game' $true 'mods' 'levels.rpf' $false $s
  TestNative 'native engine, the same places in another file: untouched' $true 'mods' 'other.rpf' $true $s
  TestNative 'native engine, sound bank' $true 'mods' 'audio.rpf' $false $s.Replace('STOCK-40','NEWCAR-1').Replace('K-40','AR-1')
  $one=@(,@('cars','P','NEWCAR-1'))
  Test 'another mod puts its hook back over ours (VISE)' hosted $true 'mods' $one $new 'rehook' 'took our place'
  Test 'a file object that was another file''s before' hosted $true 'mods' $one $new 'reuse' '' {param($d)Copy-Item "$d\game\levels.rpf" "$d\game\levels.rpf.other"}
  Test 'the DLL in mods and in bin\mods' hosted $true 'mods' $one $new 'twice' '' {param($d)[void](New-Item -ItemType Directory "$d\bin\mods");Copy-Item $Dll "$d\bin\mods\VODKA-CarPacks.dll"}
  $far=' '+[char]0x141+'ukasz '+[char]0x416+[char]0x430+[char]0x43D+[char]0x65E5+[char]0x672C
  Test 'a folder with letters of other languages, whole in the log' hosted $true 'mods' $one $new '' ('read 1 replaced: .*'+$far+'.*a\.bin') $null $far
  Test 'a manifest with a path that is too long, and a bad line' hosted $true 'mods' $one $new '' '2 lines .* not understood' {param($d)[IO.File]::AppendAllText("$d\cars\P\patches.txt","levels.rpf`t0x70`t8`tcar\"+('x'*245)+".bin`nlevels.rpf 0x80 8 a.bin`n")}
  Test 'a manifest that begins with a byte order mark' hosted $true 'mods' $one $new '' '2 reads' {param($d)[IO.File]::WriteAllText("$d\cars\P\patches.txt","levels.rpf`t0x40`t8`ta.bin`nlevels.rpf`t0x60`t8`tb.bin`n",(New-Object Text.UTF8Encoding $true))}
  Test 'a manifest saved as UTF-16: said, stock game' hosted $true 'mods' $one $stock '' 'P: .*UTF-16' {param($d)[IO.File]::WriteAllText("$d\cars\P\patches.txt","levels.rpf`t0x40`t8`ta.bin`n",[Text.Encoding]::Unicode)}
  Test 'a replacement that is missing: said, that block stock' hosted $true 'mods' $one 'zzzzzzzz|PLAINNEW|STOCK-50' '' 'cannot open .*a\.bin' {param($d)Remove-Item "$d\cars\P\a.bin"}
  $held=@{};Test 'a replacement another program has open for writing' hosted $true 'mods' $one $new '' '' {param($d)$held.f=[IO.File]::Open("$d\cars\P\a.bin",'Open','ReadWrite','ReadWrite')};if($held.f){$held.f.Close()}
  Test 'a replacement that an antivirus holds for a moment' hosted $true 'mods' $one $new 'held' 'held by another program'
  $two=@(@('cars','A','NEWCAR-1'),@('cars','B','NEWCAR-2'),@('cars','C','NEWCAR-3'))
  Test 'one block in three packs: the first pack wins' hosted $true 'mods' $two $new '' 'also in'
  $more={param($d)foreach($x in 'Q','R'){Pack "$d\cars" $x 'x';foreach($y in 'a','b'){Put "$d\cars\$x" "$y.z" ('packed-'+$x)}}}
  TestNative 'one block in three packs, native: the first pack wins too' $true 'mods' 'levels.rpf' $true $w 'test-native.exe' '' $more
  TestNative 'Tequila Native: its library reads, its exe goes by the launcher''s path' $true 'mods' 'levels.rpf' $true $w 'tequila.exe' 'tequila_native\.dll: \d imports hooked'
  TestNative 'a native engine that imports ReadFile from its API set' $false 'mods' 'levels.rpf' $true $w 'apiset-native.exe'
  if($Slow){Test 'an engine that maps the game two minutes after its mods' hosted $true 'mods' $one $new 'late'}
}finally{Remove-Item -LiteralPath $T -Recurse -Force}
if($bad){Write-Host "$bad failed";exit 1};Write-Host 'all passed'
