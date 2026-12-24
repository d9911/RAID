@echo off
rem Read-only panel for a real Adaptec controller. Needs ARCCONF and administrator rights.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\..\app\windows\scripts\Start-Panel.ps1"
if errorlevel 1 pause
