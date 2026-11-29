$ErrorActionPreference = 'Stop'
if ([Console]::IsInputRedirected) { return }
if ((Read-Host 'Start Familybook automatically when you sign in after restarting this PC? [y/N]') -notin 'y','yes') { return }
$user = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$name = 'Familybook Server (current user)'
if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) {
    Write-Host 'An existing Familybook login task was left unchanged.'
    return
}
$script = Join-Path $PSScriptRoot 'boot.ps1'
$action = New-ScheduledTaskAction -Execute "$PSHOME\powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal -Settings $settings | Out-Null
Write-Host 'Registered for your next Windows login. Keep this installation folder in place.'
