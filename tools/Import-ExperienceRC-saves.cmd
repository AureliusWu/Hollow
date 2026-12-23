@echo off
setlocal
rem Explicit opt-in. Does not launch a game or change any existing record.
powershell -NoLogo -NoProfile -File "%~dp0Import-ExperienceRC-saves.ps1"
set "RESULT=%ERRORLEVEL%"
pause
exit /b %RESULT%