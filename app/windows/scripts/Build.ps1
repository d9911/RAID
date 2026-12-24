param([switch]$Verify)
$ErrorActionPreference='Stop'
$windowsRoot=Split-Path $PSScriptRoot -Parent
$appRoot=Split-Path $windowsRoot -Parent
$repoRoot=Split-Path $appRoot -Parent
$compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$sources=@('RaidPanel.cs','RaidSimulation.cs','SimulationWindow.cs') | ForEach-Object { Join-Path $windowsRoot $_ }
$binary=Join-Path $windowsRoot 'bin\RaidPanel.exe'
$icon=Join-Path $appRoot 'assets\app.ico'
$buildInputs=@($sources)+@($icon,$PSCommandPath)
if (!(Test-Path -LiteralPath $compiler)) { throw '.NET Framework x64 C# compiler not found.' }
New-Item -ItemType Directory -Path (Split-Path $binary) -Force | Out-Null
if (!(Test-Path -LiteralPath $binary) -or @($buildInputs | Where-Object { (Get-Item -LiteralPath $_).LastWriteTimeUtc -gt (Get-Item -LiteralPath $binary).LastWriteTimeUtc }).Count -gt 0) {
    & $compiler /nologo /target:winexe /platform:x64 /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.Core.dll ('/out:'+$binary) ('/win32icon:'+$icon) @sources
    if ($LASTEXITCODE -ne 0) { throw 'C# build failed.' }
}
if ($Verify) {
    $fixture=Join-Path $appRoot 'raidctl\tests\fixtures\controller-empty.txt'
    $preview=Join-Path $windowsRoot 'bin\preview.png'
    $check=Start-Process -FilePath $binary -ArgumentList @('--check',('"'+$fixture+'"'),('"'+$preview+'"')) -Wait -PassThru -WindowStyle Hidden
    if ($check.ExitCode -ne 0) { throw "Validation failed: $($check.ExitCode)" }
    $simulationPreview=Join-Path $windowsRoot 'bin\simulation-preview.png'
    $check=Start-Process -FilePath $binary -ArgumentList @('--check-simulation',('"'+$simulationPreview+'"')) -Wait -PassThru -WindowStyle Hidden
    if ($check.ExitCode -ne 0) { throw "Simulation validation failed: $($check.ExitCode)" }
    Write-Host 'Parser, simulation and UI checks passed. No controller queried.'
}
foreach ($notice in @('LICENSE','docs\THIRD-PARTY-NOTICES.md')) {
    Copy-Item -LiteralPath (Join-Path $repoRoot $notice) -Destination (Split-Path $binary) -Force
}
Write-Host "Built: $binary"
