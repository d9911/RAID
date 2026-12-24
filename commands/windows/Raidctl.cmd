@echo off
rem Offline report tool. Example: Raidctl.cmd inspect C:\reports\controller.txt
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\..\app\windows\scripts\Raidctl.ps1" %*
if errorlevel 1 pause
if "%~1"=="" pause
