@echo off
rem Builds Valoria-Installer.exe with the C# compiler that comes with Windows. Nothing to install.
cd /d "%~dp0"
set F=%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319
"%F%\csc.exe" /nologo /target:winexe /platform:anycpu /optimize+ /utf8output /codepage:65001 /out:..\Valoria-Installer.exe /win32icon:art\icon.ico /win32manifest:app.manifest ^
 /r:"%F%\WPF\PresentationFramework.dll" /r:"%F%\WPF\PresentationCore.dll" /r:"%F%\WPF\WindowsBase.dll" /r:"%F%\System.Xaml.dll" ^
 /res:window.xaml,window.xaml /res:art\background.jpg,background.jpg /res:art\glass.png,glass.png /res:art\icon.ico,icon.ico Valoria.cs
