@echo off
setlocal
if not exist "%~dp0setup.ps1" (
  echo Please extract the entire SOMVote ZIP first.
  pause
  exit /b 1
)
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1" -Action Uninstall
set "code=%errorlevel%"
pause
exit /b %code%
