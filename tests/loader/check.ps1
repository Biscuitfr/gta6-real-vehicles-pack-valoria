# Checks VODKA-CarPacks.dll against stand-in engines, without the game: run.bat <folder> first, then this with the same folder.
param([Parameter(Mandatory)][string]$Built,[string]$Dll)
$ErrorActionPreference='Stop';if(!$Dll){$Dll=Join-Path $Built 'VODKA-CarPacks.dll'}
$T=Join-Path ([IO.Path]::GetTempPath()) ('valoria-loader-'+[guid]::NewGuid().ToString('N'));$bad=0;$n=0
function Put($d,$n,$t){[void](New-Item -ItemType Directory -Force $d);[IO.File]::WriteAllText("$d\$n",$t)}
function Pack($cars,$name,$text){Put "$cars\$name" 'patches.txt' "# test`nlevels.rpf`t0x40`t8`ta.bin`nlevels.rpf`t0x60`t8`tb.bin`n";Put "$cars\$name" 'a.bin' $text;Put "$cars\$name" 'b.bin' 'PLAINNEW'}
function Test($name,$mode,$bin,$mods,$cars,$want){
  $script:n++;$d="$T\$script:n";$b=if($bin){"$d\bin"}else{$d};[void](New-Item -ItemType Directory -Force $b,"$d\$mods");Copy-Item $Built\larp.exe $b
  if($mode -eq 'hosted'){Copy-Item $Built\storage.dll,$Built\larp-image-test.dll $b}else{Copy-Item $Built\larp_hal.dll $b}
  Copy-Item $Dll "$d\$mods\VODKA-CarPacks.dll";foreach($c in $cars){Pack "$d\$($c[0])" $c[1] $c[2]}
  Put "$d\game" 'levels.rpf' (('.'*0x50)+'STOCK-50'+('.'*8)+'STOCK-60'+('.'*32))
  $r=& "$b\larp.exe" $mode "$d\game\levels.rpf";$ok=$r -eq $want;if(!$ok){$script:bad++}
  Write-Host ("{0} {1}: {2}" -f $(if($ok){'ok  '}else{'FAIL'}),$name,$r);if(!$ok){Get-Content "$d\$mods\VODKA-CarPacks.log" -ErrorAction SilentlyContinue}
}
$new='NEWCAR-1|PLAINNEW|STOCK-50';$stock='zzzzzzzz|STOCK-60|STOCK-50'
try{
  Test 'hosted, all beside the exe (VODKA, LARP bin)' hosted $true 'bin\mods' @(,@('bin\cars','P','NEWCAR-1')) $new
  Test 'hosted, all one level up (LMB before its setup)' hosted $true 'mods' @(,@('cars','P','NEWCAR-1')) $new
  Test 'hosted, dll one level up, cars beside the exe' hosted $true 'mods' @(,@('bin\cars','P','NEWCAR-1')) $new
  Test 'native larp.exe (LMB 0.9)' native $false 'mods' @(,@('cars','P','NEWCAR-1')) $new
  Test 'same pack in both folders: the one beside mods wins' hosted $true 'mods' @(@('cars','P','NEWCAR-1'),@('bin\cars','P','OLDCAR-1')) $new
  Test 'no pack: stock game' native $false 'mods' @() $stock
}finally{Remove-Item -LiteralPath $T -Recurse -Force}
if($bad){Write-Host "$bad failed";exit 1};Write-Host 'all passed'
