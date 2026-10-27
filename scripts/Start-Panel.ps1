$ErrorActionPreference='Stop'
$projectRoot=Split-Path $PSScriptRoot -Parent
& (Join-Path $PSScriptRoot 'Build.ps1')
$backend=Join-Path $projectRoot 'vendor\arcconf\arcconf.exe'
if (!(Test-Path -LiteralPath $backend)) { throw 'Official ARCCONF missing. See vendor\README.md.' }
$signature=Get-AuthenticodeSignature -LiteralPath $backend
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'Microchip') { throw 'ARCCONF signature verification failed.' }
Start-Process -FilePath (Join-Path $projectRoot 'bin\RaidPanel.exe') -Verb RunAs -WorkingDirectory $projectRoot
