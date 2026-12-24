@echo off
rem Creates the separate Windows account "maxview" or sets its new password.
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0..\..\app\windows\scripts\Configure-MaxView-Account.ps1"
if errorlevel 1 pause
