@echo off
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0scripts\Configure-MaxView-Account.ps1"
if errorlevel 1 pause
