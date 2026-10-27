# Copyright (c) 2026 d9911. SPDX-License-Identifier: MIT
# Passwords are entered by the user, never passed on a command line or saved.
param([switch]$Elevated)
$ErrorActionPreference='Stop'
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
$principal=New-Object Security.Principal.WindowsPrincipal($identity)
if(!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    if($Elevated){throw 'Administrator elevation did not succeed.'}
    try {
        $child=Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList @('-NoProfile','-STA','-ExecutionPolicy','Bypass','-File',('"'+$PSCommandPath+'"'),'-Elevated') -Wait -PassThru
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
    $account=Get-LocalUser -Name 'maxview' -ErrorAction SilentlyContinue
    if($account -and ($account.PrincipalSource.ToString() -ne 'Local' -or $account.Description -ne $accountDescription)) {
        throw 'An unrelated maxview account already exists. It will not be changed.'
    }
    $dialog=New-Object Windows.Forms.Form
    $dialog.Text='maxView - Set local account password'
    $dialog.ClientSize=New-Object Drawing.Size(520,310)
    $dialog.StartPosition='CenterScreen'; $dialog.TopMost=$true
    $dialog.ShowInTaskbar=$true
    $dialog.FormBorderStyle='FixedDialog'; $dialog.MaximizeBox=$false; $dialog.MinimizeBox=$false
    $dialog.Font=New-Object Drawing.Font('Segoe UI',10)
    $label=New-Object Windows.Forms.Label
    $label.Text="Login: maxview (local Windows administrator)`r`nThis grants administrator rights for the whole PC.`r`nExisting d9911 account is never changed."
    $label.SetBounds(16,15,490,65); $dialog.Controls.Add($label)
    $passwordLabel=New-Object Windows.Forms.Label; $passwordLabel.Text='Password'; $passwordLabel.SetBounds(16,85,480,22); $dialog.Controls.Add($passwordLabel)
    $passwordBox=New-Object Windows.Forms.TextBox; $passwordBox.UseSystemPasswordChar=$true; $passwordBox.SetBounds(16,110,485,28); $dialog.Controls.Add($passwordBox)
    $confirmLabel=New-Object Windows.Forms.Label; $confirmLabel.Text='Repeat password'; $confirmLabel.SetBounds(16,145,480,22); $dialog.Controls.Add($confirmLabel)
    $confirmBox=New-Object Windows.Forms.TextBox; $confirmBox.UseSystemPasswordChar=$true; $confirmBox.SetBounds(16,170,485,28); $dialog.Controls.Add($confirmBox)
    $status=New-Object Windows.Forms.Label; $status.SetBounds(16,205,485,36); $dialog.Controls.Add($status)
    $ok=New-Object Windows.Forms.Button; $ok.Text=if($account){'Reset maxview password'}else{'Create maxview admin'}; $ok.SetBounds(150,255,220,34); $dialog.Controls.Add($ok)
    $cancel=New-Object Windows.Forms.Button; $cancel.Text='Cancel'; $cancel.DialogResult='Cancel'; $cancel.SetBounds(380,255,120,34); $dialog.Controls.Add($cancel)
    $dialog.AcceptButton=$ok; $dialog.CancelButton=$cancel
    $ok.Add_Click({
        if($passwordBox.Text.Length -eq 0 -or $passwordBox.Text -cne $confirmBox.Text) {
            $status.Text='Enter the same non-empty password in both fields.'; return
        }
        if($account -and [Windows.Forms.MessageBox]::Show('Replace the existing password for maxview?','Confirm password reset','OKCancel','Warning') -ne 'OK'){return}
        $securePassword=New-Object Security.SecureString
        try {
            $ok.Enabled=$false
            foreach($character in $passwordBox.Text.ToCharArray()){$securePassword.AppendChar($character)}
            $securePassword.MakeReadOnly()
            if($account) { Set-LocalUser -Name 'maxview' -Password $securePassword }
            else {
                New-LocalUser -Name 'maxview' -Password $securePassword -Description $accountDescription | Out-Null
            }
            $localAccount=Get-LocalUser -Name 'maxview'
            $adminGroup=Get-LocalGroup -SID 'S-1-5-32-544'
            if(!(Get-LocalGroupMember -Group $adminGroup | Where-Object { $_.SID.Value -eq $localAccount.SID.Value })) {
                Add-LocalGroupMember -Group $adminGroup -Member $localAccount
            }
            $passwordBox.Clear(); $confirmBox.Clear()
            [Windows.Forms.MessageBox]::Show('Ready. Login: maxview. Use the password you just entered.','maxView account') | Out-Null
            Start-Process 'https://127.0.0.1:8443/maxview/manager/login.xhtml'
            $dialog.DialogResult='OK'; $dialog.Close()
        } catch {
            [Windows.Forms.MessageBox]::Show($_.Exception.Message,'Could not finish account setup','OK','Error') | Out-Null
        } finally { $securePassword.Dispose(); $ok.Enabled=$true }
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
