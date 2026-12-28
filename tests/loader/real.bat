@echo off
rem real.bat <empty folder>: builds the loader and real.c there. Then copy larp_runtime.dll, dstorage.dll and dstoragecore.dll of a LARP More Better 0.9+ beside real.exe and run it.
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul 2>nul
cd /d "%~1" || exit /b 1
if not exist mods mkdir mods
cl /nologo /O2 /W3 /MT /LD "%~dp0..\..\loader\carpacks.c" /Fe:mods\VODKA-CarPacks.dll /link /Brepro psapi.lib || exit /b 1
cl /nologo /W3 /MT /LD /DHAL "%~dp0real.c" /Fe:larp_hal.dll /link psapi.lib || exit /b 1
cl /nologo /W3 /MT "%~dp0real.c" /Fe:real.exe || exit /b 1
