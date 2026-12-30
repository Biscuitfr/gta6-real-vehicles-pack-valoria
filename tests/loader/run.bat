@echo off
rem Builds the loader and the stand-in engine in %1, then checks both ways an engine runs the game. Needs Visual Studio 2022.
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d "%~1" || exit /b 1
set S=%~dp0
cl /nologo /O2 /W3 /MT /LD "%S%..\..\loader\carpacks.c" /Fe:VODKA-CarPacks.dll /link /Brepro psapi.lib || exit /b 1
cl /nologo /W3 /MT /LD /DHAL "%S%engine.c" /Fe:larp_hal.dll || exit /b 1
cl /nologo /W3 /MT /LD /DHAL /DREADY "%S%engine.c" /Fe:storage.dll || exit /b 1
cl /nologo /W3 /MT /LD /DIMAGE "%S%engine.c" /Fe:larp-image-test.dll /link storage.lib || exit /b 1
cl /nologo /W3 /MT "%S%engine.c" /Fe:larp.exe || exit /b 1
cl /nologo /W3 /MT /DNATIVE "%S%engine.c" /Fe:test-native.exe /link ntdll.lib || exit /b 1
cl /nologo /W3 /MT /LD /DNATIVE /DLIB "%S%engine.c" /Fe:tequila_native.dll /link ntdll.lib || exit /b 1
cl /nologo /W3 /MT /DNATIVE_EXE "%S%engine.c" /Fe:tequila.exe || exit /b 1
cl /nologo /W3 /MT /DNATIVE "%S%engine.c" /Fe:apiset-native.exe /link /NODEFAULTLIB:kernel32.lib onecore_apiset.lib ntdll.lib || exit /b 1
