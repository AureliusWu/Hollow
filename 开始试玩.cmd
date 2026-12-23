@echo off
setlocal EnableExtensions DisableDelayedExpansion
call "%~dp0tools\play_candidate.cmd" %*
exit /b %ERRORLEVEL%
