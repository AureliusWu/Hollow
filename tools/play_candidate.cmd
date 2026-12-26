@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Start the development candidate with a separate save and settings folder.
rem Optional first argument: the path to another Godot 4.7.2 Standard binary.
if not "%~1"=="" set "GODOT_EXE=%~1"
set "ENGINE="
for /f "usebackq delims=" %%G in (`powershell.exe -NonInteractive -File "%~dp0find_godot.ps1" -Gui`) do set "ENGINE=%%G"
if not exist "%ENGINE%" (
  echo Godot 4.7.2 Standard not found. Pass the editor executable as the first argument.
  pause
  exit /b 1
)
set "APPDATA=%LOCALAPPDATA%\AureliusWu\Hollow-Street-6\profile"
if not exist "%APPDATA%\." mkdir "%APPDATA%"
if not exist "%APPDATA%\." exit /b 1
if /i "%~2"=="--smoke" (
  "%ENGINE%" --headless --rendering-method gl_compatibility --path "%~dp0.." --quit-after 5
  exit /b
)
start "" "%ENGINE%" --rendering-method gl_compatibility --path "%~dp0.."
exit /b
