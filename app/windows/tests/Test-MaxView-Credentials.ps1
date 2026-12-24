# Synthetic regression tests. Never calls ADSI or changes a Windows account.
$ErrorActionPreference='Stop'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'scripts\MaxView-Credentials.ps1')
function Assert-True($Value,[string]$Message){if(!$Value){throw $Message}}
$ownerSid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$testRoot=Join-Path ([IO.Path]::GetTempPath()) ('raid-maxview-test-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot | Out-Null
$realEnv=[IO.Path]::GetFullPath([IO.Path]::Combine($PSScriptRoot,'..','..','..','.env'))
$realHash=if(Test-Path -LiteralPath $realEnv){(Get-FileHash -LiteralPath $realEnv -Algorithm SHA256).Hash}else{$null}
try {
    $envPath=Join-Path $testRoot '.env'
    $password='test-only-quote"slash\# space $value'
    $script:calls=0
    $fakeChange={param($value) Assert-True ($value -ceq $password) 'Password changed during handoff';$script:calls++}
    [IO.File]::WriteAllText($envPath,"# keep comment`r`nOTHER_SETTING=keep-me`r`nMAXVIEW_PASSWORD=old-placeholder`r`nMAXVIEW_USERNAME=old`r`nMAXVIEW_PASSWORD=duplicate`r`n")
    $result=Invoke-MaxViewPasswordChange -EnvPath $envPath -Password $password -OwnerSid $ownerSid -ChangeAccount $fakeChange
    Assert-True ($result -eq $envPath -and $script:calls -eq 1) 'Change callback did not run exactly once'
    $saved=[IO.File]::ReadAllText($envPath)
    Assert-True ($saved.Contains('OTHER_SETTING=keep-me') -and $saved.Contains('# keep comment')) 'Other settings lost'
    $lines=@($saved -split "\r?\n" | Where-Object {$_ -match '^MAXVIEW_PASSWORD='})
    Assert-True ($lines.Count -eq 1) 'Duplicate password lines remain'
    Assert-True ((ConvertFrom-Json ($lines[0].Substring('MAXVIEW_PASSWORD='.Length))) -ceq $password) 'Special characters failed roundtrip'
    $acl=Get-Acl -LiteralPath $envPath
    Assert-True ($acl.AreAccessRulesProtected -and @($acl.Access).Count -eq 3) 'Private file ACL was not retained'
    Write-Output 'PASS: explicit callback, special characters, preserved settings and restricted ACL'

    $freshPath=Join-Path $testRoot 'new.env'
    [void](Invoke-MaxViewPasswordChange -EnvPath $freshPath -Password 'test-only-new-file' -OwnerSid $ownerSid -ChangeAccount {})
    Assert-True ((Test-Path -LiteralPath $freshPath) -and (Get-Acl -LiteralPath $freshPath).AreAccessRulesProtected) 'New credentials file was not created privately'
    Write-Output 'PASS: first save creates a private credentials file'

    $before=[IO.File]::ReadAllBytes($envPath)
    $failed=$false
    try {Invoke-MaxViewPasswordChange -EnvPath $envPath -Password 'test-only-rejected' -OwnerSid $ownerSid -ChangeAccount {throw 'synthetic password rejection'} | Out-Null}
    catch {$failed=$true}
    Assert-True $failed 'Rejected account update incorrectly succeeded'
    Assert-True ([Convert]::ToBase64String([IO.File]::ReadAllBytes($envPath)) -eq [Convert]::ToBase64String($before)) 'Old credentials changed after rejection'
    Assert-True (@(Get-ChildItem -LiteralPath $testRoot -Filter '.env.pending-*' -Force).Count -eq 0) 'Failed change left prepared credentials'
    Write-Output 'PASS: account failure preserves existing credentials and removes prepared file'

    $originalComplete=(Get-Item Function:Complete-MaxViewCredentialStage).ScriptBlock
    Set-Item Function:Complete-MaxViewCredentialStage -Value {throw 'synthetic file replacement failure'}
    $failed=$false
    try {Invoke-MaxViewPasswordChange -EnvPath $envPath -Password 'test-only-pending' -OwnerSid $ownerSid -ChangeAccount {} | Out-Null}
    catch {$failed=$_.Exception.Message.StartsWith('Password changed, but saving did not finish.')}
    finally {Set-Item Function:Complete-MaxViewCredentialStage -Value $originalComplete}
    Assert-True $failed 'Saving failure did not explain that the account changed'
    $pending=@(Get-ChildItem -LiteralPath $testRoot -Filter '.env.pending-*' -Force)
    Assert-True ($pending.Count -eq 1 -and (Get-Acl -LiteralPath $pending[0].FullName).AreAccessRulesProtected) 'Prepared recovery credentials were not retained privately'
    Write-Output 'PASS: file replacement failure keeps private prepared credentials for recovery'

    $script:calls=0
    try {Invoke-MaxViewPasswordChange -EnvPath $envPath -Password "test-only`nnewline" -OwnerSid $ownerSid -ChangeAccount {$script:calls++} | Out-Null;throw 'Invalid password accepted'}
    catch {Assert-True ($script:calls -eq 0 -and $_.Exception.Message -ne 'Invalid password accepted') 'Invalid input reached account callback'}
    Write-Output 'PASS: multiline input rejected before account modification'
    $script:calls=0
    $failed=$false
    try {Invoke-MaxViewPasswordChange -EnvPath (Join-Path $testRoot 'missing/credentials.env') -Password 'test-only-not-written' -OwnerSid $ownerSid -ChangeAccount {$script:calls++} | Out-Null}
    catch {$failed=$true}
    Assert-True ($failed -and $script:calls -eq 0) 'Account modified before credentials could be prepared'
    Write-Output 'PASS: unwritable destination fails before the account callback'
    $afterHash=if(Test-Path -LiteralPath $realEnv){(Get-FileHash -LiteralPath $realEnv -Algorithm SHA256).Hash}else{$null}
    Assert-True ($realHash -ceq $afterHash) 'Actual project credentials changed during tests'
    Write-Output 'PASS: actual project .env unchanged; no real account operation executed'
} finally {
    $resolved=[IO.Path]::GetFullPath($testRoot)
    $tempParent=[IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')+'\'
    if(!$resolved.StartsWith($tempParent,[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($resolved) -notlike 'raid-maxview-test-*'){throw 'Unexpected test cleanup path'}
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
