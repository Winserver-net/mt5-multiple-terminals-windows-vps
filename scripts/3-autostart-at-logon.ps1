# Starts all your MT5 terminals automatically when you sign in to Windows, and
# (by default) checks every 5 minutes and restarts any terminal that has closed or crashed.
# Run in Windows PowerShell as the Windows user who trades (the same one you use in Remote Desktop).
#
#   .\3-autostart-at-logon.ps1                     # start at sign-in + watchdog every 5 minutes
#   .\3-autostart-at-logon.ps1 -WatchdogMinutes 0  # start at sign-in only
#   .\3-autostart-at-logon.ps1 -Remove
#
# MT5 needs a signed-in Windows session. For terminals to come back after a restart
# with nobody connecting, Windows must also sign in automatically (see the README).

param(
    [int]$WatchdogMinutes = 5,
    [switch]$Remove,
    [string]$Root = "C:\MT5"
)

$ErrorActionPreference = "Stop"
$TaskName = "MT5 - start terminals"

if ($Remove) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    "Task '$TaskName' removed. Terminals will no longer start automatically."
    return
}

# Keep a copy of the start script next to the terminals, so the task doesn't depend on the download folder
$scriptDir = Join-Path $Root "_scripts"
New-Item -ItemType Directory -Path $scriptDir -Force | Out-Null
$startScript = Join-Path $scriptDir "start-terminals.ps1"
Copy-Item (Join-Path $PSScriptRoot "2-start-terminals.ps1") $startScript -Force

$user = "$env:USERDOMAIN\$env:USERNAME"
$action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$startScript`" -Root `"$Root`""

# At sign-in, after 30 seconds so Windows can finish starting the network
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
$trigger.Delay = "PT30S"
if ($WatchdogMinutes -gt 0) {
    if ($WatchdogMinutes -lt 2) { throw "Use -WatchdogMinutes 2 or more." }
    $repeat = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes $WatchdogMinutes)
    $trigger.Repetition = $repeat.Repetition
}

# Interactive: the terminals open in your own desktop session, where you can see them over Remote Desktop
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -MultipleInstances IgnoreNew `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null

"Task '$TaskName' created for $user."
if ($WatchdogMinutes -gt 0) { "Terminals start at sign-in, and any closed terminal is restarted within $WatchdogMinutes minutes." }
else { "Terminals start at sign-in." }
"To stop one terminal from being restarted, put an empty file named DISABLED in its folder."
"Test now:  Start-ScheduledTask -TaskName '$TaskName'"
