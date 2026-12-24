$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Build.ps1')
Start-Process -FilePath (Join-Path (Split-Path $PSScriptRoot -Parent) 'bin\RaidPanel.exe') -ArgumentList '--simulate'
