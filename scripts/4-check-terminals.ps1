# Shows each MT5 terminal: running or not, portable mode, memory and CPU use, and
# how much memory the VPS has left. Changes nothing.
#
#   .\4-check-terminals.ps1

param([string]$Root = "C:\MT5")

$procs = @(Get-CimInstance Win32_Process -Filter "Name='terminal64.exe'")
$perf = @{}
Get-Process terminal64 -ErrorAction SilentlyContinue | ForEach-Object { $perf[$_.Id] = $_ }

$terminals = Get-ChildItem $Root -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notlike "_*" -and (Test-Path (Join-Path $_.FullName "terminal64.exe")) }

"=== MT5 terminals in $Root ==="
$rows = foreach ($t in $terminals) {
    $exe = Join-Path $t.FullName "terminal64.exe"
    $p = $procs | Where-Object { $_.ExecutablePath -eq $exe } | Select-Object -First 1
    $gp = if ($p) { $perf[[int]$p.ProcessId] }
    [pscustomobject]@{
        Terminal   = $t.Name
        Status     = if ($p) { "Running" } elseif (Test-Path (Join-Path $t.FullName "DISABLED")) { "Disabled" } else { "NOT RUNNING" }
        Portable   = if ($p) { [bool]($p.CommandLine -match '/portable') } else { $null }
        "RAM (MB)" = if ($gp) { [math]::Round($gp.WorkingSet64 / 1MB) } else { $null }
        "CPU (s)"  = if ($gp) { [math]::Round($gp.TotalProcessorTime.TotalSeconds) } else { $null }
        Since      = if ($gp) { $gp.StartTime } else { $null }
    }
}
if ($rows) { $rows | Format-Table -AutoSize } else { "No terminals found. Create one with 1-add-terminal.ps1." }

# Terminals running from other folders (e.g. the original install in Program Files)
$others = $procs | Where-Object { $_.ExecutablePath -and -not $_.ExecutablePath.StartsWith($Root, [StringComparison]::OrdinalIgnoreCase) }
if ($others) {
    "=== Other MT5 terminals running (outside $Root) ==="
    $others | ForEach-Object { "  $($_.ExecutablePath)" }
    ""
}

"=== VPS memory ==="
$os = Get-CimInstance Win32_OperatingSystem
$totalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
$freeGB  = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
$usedPct = [math]::Round(100 - ($os.FreePhysicalMemory / $os.TotalVisibleMemorySize * 100))
$mt5MB = ($perf.Values | Measure-Object WorkingSet64 -Sum).Sum / 1MB
"Total: $totalGB GB   Free: $freeGB GB   Used: $usedPct %   All MT5 terminals: $([math]::Round($mt5MB)) MB"
if ($usedPct -ge 85) {
    "WARNING: memory is above 85%. Close unused charts, lower 'Max bars in chart', or use a VPS with more memory."
}
