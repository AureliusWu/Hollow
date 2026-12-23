@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Start the development candidate with a separate save and settings folder.
rem Optional first argument: the path to another Godot 4.7.2 Standard binary.
set "ENGINE=%LOCALAPPDATA%\Programs\Godot\4.7.2-Standard\Godot_v4.7.2-stable_win64.exe"
if not "%~1"=="" set "ENGINE=%~1"
if not exist "%ENGINE%" (
  echo Godot 4.7.2 Standard not found. Pass the editor executable as the first argument.
  pause
  exit /b 1
)
set "APPDATA=%LOCALAPPDATA%\AureliusWu\Hollow-Narrative-RC\profile"
if not exist "%APPDATA%\." mkdir "%APPDATA%"
if not exist "%APPDATA%\." exit /b 1
if /i "%~2"=="--smoke" (
  "%ENGINE%" --headless --rendering-method gl_compatibility --path "%~dp0.." --quit-after 5
  exit /b
)
start "" "%ENGINE%" --rendering-method gl_compatibility --path "%~dp0.."
exit /b
