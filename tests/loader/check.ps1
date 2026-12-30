# Checks VODKA-CarPacks.dll against stand-in engines, without the game: run.bat <folder> first, then this with the same folder.
param([Parameter(Mandatory)][string]$Built,[string]$Dll)
$ErrorActionPreference='Stop';if(!$Dll){$Dll=Join-Path $Built 'VODKA-CarPacks.dll'}
$T=Join-Path ([IO.Path]::GetTempPath()) ('valoria-loader-'+[guid]::NewGuid().ToString('N'));$bad=0;$n=0
function Put($d,$n,$t){[void](New-Item -ItemType Directory -Force $d);[IO.File]::WriteAllText("$d\$n",$t)}
function Pack($cars,$name,$text){Put "$cars\$name" 'patches.txt' "# test`nlevels.rpf`t0x40`t8`ta.bin`nlevels.rpf`t0x60`t8`tb.bin`n";Put "$cars\$name" 'a.bin' $text;Put "$cars\$name" 'b.bin' 'PLAINNEW'}
function Test($name,$mode,$bin,$mods,$cars,$want){
  $script:n++;$d="$T\$script:n";$b=if($bin){"$d\bin"}else{$d};[void](New-Item -ItemType Directory -Force $b,"$d\$mods");$exe=if($mode -like 'suspect'){'suspect-classic.exe'}else{'larp.exe'};Copy-Item $Built\larp.exe "$b\$exe"
  if($mode -eq 'hosted'){Copy-Item $Built\storage.dll,$Built\larp-image-test.dll $b}elseif($mode -eq 'suspect'){Copy-Item $Built\storage.dll $b;Copy-Item $Built\larp-image-test.dll $b\suspect-image-test.dll}else{Copy-Item $Built\larp_hal.dll $b}
  Copy-Item $Dll "$d\$mods\VODKA-CarPacks.dll";foreach($c in $cars){Pack "$d\$($c[0])" $c[1] $c[2]}
  Put "$d\game" 'levels.rpf' (('.'*0x50)+'STOCK-50'+('.'*8)+'STOCK-60'+('.'*32))
  $r=& "$b\$exe" $mode "$d\game\levels.rpf";$ok=$r -eq $want;if(!$ok){$script:bad++}
  Write-Host ("{0} {1}: {2}" -f $(if($ok){'ok  '}else{'FAIL'}),$name,$r);if(!$ok){Get-Content "$d\$mods\VODKA-CarPacks.log" -ErrorAction SilentlyContinue}
}
# a native engine: levels.rpf holds 8 stored bytes at 0x40 and 0x60; a.z and b.z are the packs' stored forms
function TestNative($name,$bin,$mods,$archive,$z,$want){
  $script:n++;$d="$T\$script:n";$b=if($bin){"$d\native"}else{$d};[void](New-Item -ItemType Directory -Force $b,"$d\mods");Copy-Item $Built\test-native.exe $b
  Copy-Item $Dll "$d\mods\VODKA-CarPacks.dll";Pack "$d\cars" 'P' 'NEWCAR-1';if($z){Put "$d\cars\P" 'a.z' 'packed-A';Put "$d\cars\P" 'b.z' 'packed-B'}
  if($archive -eq 'audio.rpf'){Put "$d\cars\P" 'patches.txt' "audio.rpf`t0x40`t8`ta.bin`n"}
  Put "$d\game" $archive (('.'*0x40)+'STOCK-40'+('.'*8)+'STOCK-50'+('.'*8)+'STOCK-60'+('.'*32))
  $r=& "$b\test-native.exe" "$d\game\$archive";$ok=$r -eq $want;if(!$ok){$script:bad++}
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
}finally{Remove-Item -LiteralPath $T -Recurse -Force}
if($bad){Write-Host "$bad failed";exit 1};Write-Host 'all passed'
