$ErrorActionPreference='Stop'
$windowsRoot=Split-Path $PSScriptRoot -Parent
& (Join-Path $PSScriptRoot 'Build.ps1')
$backend=Join-Path $windowsRoot 'vendor\arcconf\arcconf.exe'
if (!(Test-Path -LiteralPath $backend)) { throw 'Official ARCCONF missing. See app\windows\vendor\README.md.' }
$signature=Get-AuthenticodeSignature -LiteralPath $backend
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'Microchip') { throw 'ARCCONF signature verification failed.' }
Start-Process -FilePath (Join-Path $windowsRoot 'bin\RaidPanel.exe') -Verb RunAs -WorkingDirectory $windowsRoot
