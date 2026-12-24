# Copyright (c) 2026 d9911. SPDX-License-Identifier: MIT
# Passwords are entered by the user; only the private ignored .env stores them.
param([switch]$Elevated,[string]$OwnerSid)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'MaxView-Credentials.ps1')
# .env lives in the project root, three levels above this script.
$projectRoot=[IO.Path]::GetFullPath([IO.Path]::Combine($PSScriptRoot,'..','..','..'))
$envPath=Join-Path $projectRoot '.env'
$accountDescription='Local admin for maxView Storage Manager'
if($accountDescription.Length -gt 48){throw 'Account description exceeds Windows limit (48).'}
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$wakeName='Local\RAIDPanelMaxViewAccountWake'
# A repeat invocation asks the existing form to show itself, before requesting UAC.
try {
    $existingWake=[Threading.EventWaitHandle]::OpenExisting($wakeName)
    try { $existingWake.Set() | Out-Null } finally { $existingWake.Dispose() }
    Write-Output 'Existing maxView password window requested to show.'
    exit 0
} catch [Threading.WaitHandleCannotBeOpenedException] { }
catch [UnauthorizedAccessException] { }
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
if(!$OwnerSid){$OwnerSid=$identity.User.Value}
[void](New-Object Security.Principal.SecurityIdentifier($OwnerSid))
$principal=New-Object Security.Principal.WindowsPrincipal($identity)
if(!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    if($Elevated){throw 'Administrator elevation did not succeed.'}
    try {
        $child=Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList @('-NoProfile','-STA','-ExecutionPolicy','Bypass','-File',('"'+$PSCommandPath+'"'),'-Elevated','-OwnerSid',$OwnerSid) -Wait -PassThru
        exit $child.ExitCode
    } catch {
        [Windows.Forms.MessageBox]::Show('Administrator permission was cancelled or unavailable. No account was changed.','maxView account') | Out-Null
        exit 1
    }
}
$mutex=New-Object Threading.Mutex($false,'Local\RAIDPanelMaxViewAccountSetupV2')
$ownsMutex=$false
try { $ownsMutex=$mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $ownsMutex=$true }
if(!$ownsMutex) {
    try {
        $existingWake=[Threading.EventWaitHandle]::OpenExisting($wakeName)
        try { $existingWake.Set() | Out-Null } finally { $existingWake.Dispose() }
    } catch { Write-Error 'Account setup is starting. Try the launcher again in a moment.' }
    $mutex.Dispose(); exit 0
}
$dialog=$null
$wake=New-Object Threading.EventWaitHandle($false,[Threading.EventResetMode]::AutoReset,$wakeName)
$wakeTimer=$null
try {
    $machine=[ADSI]("WinNT://"+$env:COMPUTERNAME+",computer")
    $account=$null
    try {$account=$machine.psbase.Children.Find('maxview','user')}
    catch {
        if(($_.Exception.GetBaseException().HResult -band 0xffff) -ne 2221){throw}
    }
    if($account -and [string]$account.Description -ne $accountDescription) {
        throw 'An unrelated maxview account already exists. It will not be changed.'
    }
    $dialog=New-Object Windows.Forms.Form
    $dialog.Text='maxView - Set local account password'
    $dialog.ClientSize=New-Object Drawing.Size(560,345)
    $dialog.StartPosition='CenterScreen'; $dialog.TopMost=$true
    $dialog.ShowInTaskbar=$true
    $dialog.FormBorderStyle='FixedDialog'; $dialog.MaximizeBox=$false; $dialog.MinimizeBox=$false
    $dialog.Font=New-Object Drawing.Font('Segoe UI',10)
    $label=New-Object Windows.Forms.Label
    $label.Text="Login: maxview`r`nEnter your own new password twice. Saved to the private .env.`r`nCreating an account grants local administrator rights."
    $label.SetBounds(16,15,525,65); $dialog.Controls.Add($label)
    $passwordLabel=New-Object Windows.Forms.Label; $passwordLabel.Text='Password'; $passwordLabel.SetBounds(16,85,480,22); $dialog.Controls.Add($passwordLabel)
    $passwordBox=New-Object Windows.Forms.TextBox; $passwordBox.UseSystemPasswordChar=$true; $passwordBox.SetBounds(16,110,485,28); $dialog.Controls.Add($passwordBox)
    $confirmLabel=New-Object Windows.Forms.Label; $confirmLabel.Text='Repeat password'; $confirmLabel.SetBounds(16,145,480,22); $dialog.Controls.Add($confirmLabel)
    $confirmBox=New-Object Windows.Forms.TextBox; $confirmBox.UseSystemPasswordChar=$true; $confirmBox.SetBounds(16,170,485,28); $dialog.Controls.Add($confirmBox)
    $show=New-Object Windows.Forms.CheckBox; $show.Text='Show password'; $show.SetBounds(16,204,180,24); $dialog.Controls.Add($show)
    $show.Add_CheckedChanged({$passwordBox.UseSystemPasswordChar=!$show.Checked; $confirmBox.UseSystemPasswordChar=!$show.Checked})
    $status=New-Object Windows.Forms.Label; $status.Text='Saved only after you confirm. Existing .env settings are preserved.'; $status.SetBounds(16,235,525,42); $dialog.Controls.Add($status)
    $ok=New-Object Windows.Forms.Button; $ok.Text=if($account){'Change password and save'}else{'Create maxview admin'}; $ok.SetBounds(150,292,220,34); $dialog.Controls.Add($ok)
    $cancel=New-Object Windows.Forms.Button; $cancel.Text='Cancel'; $cancel.DialogResult='Cancel'; $cancel.SetBounds(380,292,120,34); $dialog.Controls.Add($cancel)
    $dialog.AcceptButton=$ok; $dialog.CancelButton=$cancel
    $ok.Add_Click({
        if($passwordBox.Text.Length -eq 0 -or $passwordBox.Text -cne $confirmBox.Text) {
            $status.Text='Enter the same non-empty password in both fields.'; return
        }
        if($account -and [Windows.Forms.MessageBox]::Show('Replace the existing password for maxview?','Confirm password reset','OKCancel','Warning') -ne 'OK'){return}
        try {
            $ok.Enabled=$false
            $change={param($newPassword)
                if($account){[void]$account.SetPassword($newPassword)}
                else {
                    $newAccount=$machine.Create('user','maxview')
                    [void]$newAccount.SetPassword($newPassword)
                    $newAccount.Put('Description',$accountDescription)
                    $newAccount.SetInfo()
                    try {
                        $adminSid=New-Object Security.Principal.SecurityIdentifier('S-1-5-32-544')
                        $adminName=$adminSid.Translate([Security.Principal.NTAccount]).Value.Split('\')[-1]
                        $adminGroup=[ADSI]("WinNT://"+$env:COMPUTERNAME+'/'+$adminName+',group')
                        [void]$adminGroup.Add("WinNT://"+$env:COMPUTERNAME+'/maxview,user')
                    } catch {$_.Exception.Data['PasswordChanged']=$true;throw}
                }
            }.GetNewClosure()
            $saved=Invoke-MaxViewPasswordChange -EnvPath $envPath -Password $passwordBox.Text -OwnerSid $OwnerSid -ChangeAccount $change
            $passwordBox.Clear(); $confirmBox.Clear()
            [Windows.Forms.MessageBox]::Show("Ready. Login: maxview.`r`nYour password was saved to: $saved",'maxView account') | Out-Null
            Start-Process 'https://127.0.0.1:8443/maxview/manager/login.xhtml'
            $dialog.DialogResult='OK'; $dialog.Close()
        } catch {
            [Windows.Forms.MessageBox]::Show($_.Exception.Message,'Could not finish account setup','OK','Error') | Out-Null
        } finally { $ok.Enabled=$true }
    })
    $wakeTimer=New-Object Windows.Forms.Timer
    $wakeTimer.Interval=300
    $wakeTimer.Add_Tick({
        if($wake.WaitOne(0)) {
            $dialog.WindowState='Normal'; $dialog.Show(); $dialog.BringToFront(); $dialog.Activate()
        }
    })
    $wakeTimer.Start()
    $dialog.Add_Shown({$dialog.WindowState='Normal'; $dialog.BringToFront(); $dialog.Activate(); $passwordBox.Focus()})
    $dialog.ShowDialog() | Out-Null
} catch {
    [Windows.Forms.MessageBox]::Show($_.Exception.Message,'maxView account','OK','Error') | Out-Null
    exit 1
} finally {
    if($wakeTimer){$wakeTimer.Stop(); $wakeTimer.Dispose()}
    $wake.Dispose()
    if($dialog){$dialog.Dispose()}
    $mutex.ReleaseMutex(); $mutex.Dispose()
}
