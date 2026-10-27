@echo off
setlocal
set "RAID_PANEL_ROOT=%~dp0"
powershell.exe -NoProfile -Command "$p=Join-Path $env:RAID_PANEL_ROOT 'RAID Panel\RaidPanel.exe'; $a=Join-Path $env:RAID_PANEL_ROOT 'Common\ARCCONF-3.07.23980\windows_x64\cmdline\arcconf.exe'; if (!(Test-Path -LiteralPath $p) -or !(Test-Path -LiteralPath $a)) { Write-Error 'Keep the whole kit folder together'; exit 1 }; $s=Get-AuthenticodeSignature -LiteralPath $a; if ($s.Status -ne 'Valid' -or $s.SignerCertificate.Subject -notmatch 'Microchip') { Write-Error 'ARCCONF signature verification failed'; exit 1 }; Start-Process -FilePath $p -Verb RunAs -WorkingDirectory (Split-Path $p)"
if errorlevel 1 pause
