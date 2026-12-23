# Starts every MT5 terminal under C:\MT5 that isn't already running, in portable mode,
# one at a time with a short pause so they don't all load at once.
# Safe to run as often as you like: running terminals are left alone. That's why the
# scheduled task in 3-autostart-at-logon.ps1 can also use it as a watchdog.
#
#   .\2-start-terminals.ps1
#   .\2-start-terminals.ps1 -Only BrokerA-Live
#
# To keep a terminal from being started, put an empty file named DISABLED in its folder.

param(
    [string]$Root = "C:\MT5",
    [string]$Only = "",
    [int]$DelaySeconds = 20
)

$logDir = Join-Path $Root "_logs"
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$log = Join-Path $logDir ("start-{0}.log" -f (Get-Date -Format "yyyyMM"))
function Write-Log($text) {
    $line = "{0}  {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $text
    Add-Content $log $line
    $line
}

$terminals = Get-ChildItem $Root -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notlike "_*" -and (Test-Path (Join-Path $_.FullName "terminal64.exe")) }
if ($Only) { $terminals = $terminals | Where-Object Name -eq $Only }
if (-not $terminals) { Write-Log "No terminals found in $Root. Create one with 1-add-terminal.ps1."; return }

$runningPaths = @(Get-CimInstance Win32_Process -Filter "Name='terminal64.exe'" |
    ForEach-Object { $_.ExecutablePath } | Where-Object { $_ })

$started = 0
foreach ($t in $terminals) {
    $exe = Join-Path $t.FullName "terminal64.exe"
    if (Test-Path (Join-Path $t.FullName "DISABLED")) { continue }
    if ($runningPaths -contains $exe) { continue }

    if ($started -gt 0) { Start-Sleep -Seconds $DelaySeconds }
    Start-Process -FilePath $exe -ArgumentList "/portable" -WorkingDirectory $t.FullName
    Write-Log "Started $($t.Name)"
    $started++
}
if ($started -eq 0) { "All terminals are already running." }
