# Copyright (c) 2026 d9911. SPDX-License-Identifier: MIT
# Pure file helpers; dot-sourcing does not change accounts or write credentials.
function Get-MaxViewEnvironmentText {
    param([string]$ExistingText='', [Parameter(Mandatory=$true)][string]$Password)
    if([string]::IsNullOrEmpty($Password) -or $Password.IndexOfAny([char[]]"`r`n`0") -ge 0){
        throw 'Enter a non-empty password without line breaks or NUL.'
    }
    $lines=@([regex]::Split($ExistingText,"\r?\n") | Where-Object {
        $_ -notmatch '^\s*(?:export\s+)?MAXVIEW_(?:URL|USERNAME|PASSWORD)\s*='
    })
    $prefix=($lines -join "`r`n").TrimEnd("`r","`n")
    if(!$prefix){$prefix='# Private local credentials. Ignored by Git. Password uses JSON double-quote escaping.'}
    $encoded=ConvertTo-Json -InputObject $Password -Compress
    return $prefix+"`r`nMAXVIEW_URL=https://localhost:8443/maxview/manager/login.xhtml`r`nMAXVIEW_USERNAME=maxview`r`nMAXVIEW_PASSWORD="+$encoded+"`r`n"
}

function Set-MaxViewCredentialAcl {
    param([Parameter(Mandatory=$true)][string]$Path,[Parameter(Mandatory=$true)][string]$OwnerSid)
    $item=Get-Item -LiteralPath $Path -Force
    if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Credential files must not be links.'}
    $acl=New-Object Security.AccessControl.FileSecurity
    $acl.SetAccessRuleProtection($true,$false)
    $owner=New-Object Security.Principal.SecurityIdentifier($OwnerSid)
    $acl.SetOwner($owner)
    foreach($sidText in @($OwnerSid,'S-1-5-18','S-1-5-32-544')){
        $sid=New-Object Security.Principal.SecurityIdentifier($sidText)
        $rule=New-Object Security.AccessControl.FileSystemAccessRule($sid,[Security.AccessControl.FileSystemRights]::FullControl,[Security.AccessControl.AccessControlType]::Allow)
        [void]$acl.AddAccessRule($rule)
    }
    Set-Acl -LiteralPath $Path -AclObject $acl
}

function Complete-MaxViewCredentialStage {
    param([string]$StagePath,[string]$EnvPath,[string]$OwnerSid)
    if(Test-Path -LiteralPath $EnvPath){
        Set-MaxViewCredentialAcl -Path $EnvPath -OwnerSid $OwnerSid
        [IO.File]::Replace($StagePath,$EnvPath,[Management.Automation.Language.NullString]::Value)
    } else {
        [IO.File]::Move($StagePath,$EnvPath)
    }
}

function Invoke-MaxViewPasswordChange {
    param([Parameter(Mandatory=$true)][string]$EnvPath,
          [Parameter(Mandatory=$true)][string]$Password,
          [Parameter(Mandatory=$true)][string]$OwnerSid,
          [Parameter(Mandatory=$true)][scriptblock]$ChangeAccount)
    $existing=''
    if(Test-Path -LiteralPath $EnvPath){
        if((Get-Item -LiteralPath $EnvPath -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Credential files must not be links.'}
        $existing=[IO.File]::ReadAllText($EnvPath)
    }
    $text=Get-MaxViewEnvironmentText -ExistingText $existing -Password $Password
    $stage=$EnvPath+'.pending-'+[Guid]::NewGuid().ToString('N')
    $changed=$false
    try {
        $stream=[IO.File]::Open($stage,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
        $stream.Dispose()
        Set-MaxViewCredentialAcl -Path $stage -OwnerSid $OwnerSid
        [IO.File]::WriteAllText($stage,$text,(New-Object Text.UTF8Encoding($false)))
        & $ChangeAccount $Password | Out-Null
        $changed=$true
        Complete-MaxViewCredentialStage -StagePath $stage -EnvPath $EnvPath -OwnerSid $OwnerSid
        return $EnvPath
    } catch {
        if($_.Exception.Data['PasswordChanged']){$changed=$true}
        if($changed){
            # Retain the protected prepared file if the account already changed.
            throw ('Password changed, but saving did not finish. Prepared credentials: '+$stage)
        }
        throw 'Password was not changed; existing credentials were preserved. Check the Windows password policy and account permissions.'
    } finally {
        if(!$changed -and (Test-Path -LiteralPath $stage)){
            Remove-Item -LiteralPath $stage -Force
        }
        $text=$null
    }
}
