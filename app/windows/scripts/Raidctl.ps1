param(
    [ValidateSet('help','build','test','doctor','inspect','cache-import','cache-show')][string]$Task='help',
    [string]$InputFile
)
$ErrorActionPreference='Stop'
$appRoot=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$projectRoot=Join-Path $appRoot 'raidctl'
# Resolve the report against the caller's folder before moving to the crate.
if ($InputFile) { $InputFile=(Resolve-Path -LiteralPath $InputFile).ProviderPath }
Set-Location -LiteralPath $projectRoot
if ($Task -eq 'help') {
    Write-Host 'Raidctl.cmd inspect [file] | cache-import [file] | cache-show [file] | doctor | build | test'
    Write-Host 'Offline only. No toolchain/dependency downloads, driver installation or RAID changes.'
    exit 0
}
# Prefer installed tools directly; never install or update a Rust toolchain here.
$cargoCommand=Get-Command cargo.exe -ErrorAction SilentlyContinue
$cargoPath=if ($cargoCommand) { $cargoCommand.Source } else { $null }
$rustupRoot=if ($env:RUSTUP_HOME) { $env:RUSTUP_HOME } else { Join-Path $env:USERPROFILE '.rustup' }
$installed=Join-Path $rustupRoot 'toolchains\stable-x86_64-pc-windows-msvc\bin'
if (Test-Path -LiteralPath (Join-Path $installed 'cargo.exe')) {
    $cargoPath=Join-Path $installed 'cargo.exe'
    $env:RUSTC=Join-Path $installed 'rustc.exe'; $env:RUSTDOC=Join-Path $installed 'rustdoc.exe'
}
if (!$cargoPath) { throw 'Rust is not installed. Get it at https://www.rust-lang.org/tools/install Nothing downloaded.' }
if ($Task -eq 'test') {
    $env:TEMP=Join-Path $projectRoot 'data\test-temp'
    $env:TMP=$env:TEMP
    New-Item -ItemType Directory -Path $env:TEMP -Force | Out-Null
    & $cargoPath test --frozen --offline
    exit $LASTEXITCODE
}
& $cargoPath build --frozen --offline
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
if ($Task -eq 'build') { exit 0 }
if ($Task -in @('inspect','cache-import') -and !$InputFile) { $InputFile=Join-Path $projectRoot 'tests\fixtures\controller-empty.txt' }
$binary=Join-Path $projectRoot 'target\debug\raidctl.exe'
if ($InputFile) { & $binary $Task $InputFile } else { & $binary $Task }
exit $LASTEXITCODE
