@echo off
rem Builds the Windows app and runs its checks. The controller is not queried.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\..\app\windows\scripts\Build.ps1" -Verify
pause
