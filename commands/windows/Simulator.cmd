@echo off
rem RAID simulator: 16 virtual disks in memory. Real disks are not used.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\..\app\windows\scripts\Start-Simulation.ps1"
if errorlevel 1 pause
