@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Unpack beside Hollow-5.pck. Uses your existing Godot 4.7.2 Standard.
set "ENGINE=%LOCALAPPDATA%\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64.exe"
if not "%~1"=="" set "ENGINE=%~1"
if not exist "%ENGINE%" (
  echo Godot 4.7.2 Standard not found. Drag its EXE onto this CMD or run the project launcher.
  pause
  exit /b 1
)
if not exist "%~dp0Hollow-5.pck" (
  echo Please fully extract all files from the ZIP before starting.
  pause
  exit /b 1
)
set "APPDATA=%LOCALAPPDATA%\AureliusWu\Hollow-Narrative-RC\profile"
if not exist "%APPDATA%\." mkdir "%APPDATA%"
if not exist "%APPDATA%\." exit /b 1
start "" "%ENGINE%" --main-pack "%~dp0Hollow-5.pck" --rendering-method gl_compatibility
exit /b