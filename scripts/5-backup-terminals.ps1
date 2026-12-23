# Backs up the important files of every MT5 terminal under C:\MT5 into one dated zip:
# your EAs, indicators, scripts and .set files (MQL5 folder) and chart profiles.
# Price history, logs and the terminal program itself are left out (they can be re-downloaded).
# Keeps the newest 10 backups.
#
#   .\5-backup-terminals.ps1
#   .\5-backup-terminals.ps1 -Destination D:\Backups\MT5
#
# -IncludeConfig also saves each terminal's settings folder. It contains saved
# account details, so keep that backup private.

param(
    [string]$Root = "C:\MT5",
    [string]$Destination = "C:\MT5\_backups",
    [int]$Keep = 10,
    [switch]$IncludeConfig
)

$ErrorActionPreference = "Stop"
$terminals = Get-ChildItem $Root -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notlike "_*" -and (Test-Path (Join-Path $_.FullName "terminal64.exe")) }
if (-not $terminals) { throw "No terminals found in $Root." }

$stamp = Get-Date -Format "yyyyMMdd-HHmm"
$staging = Join-Path $env:TEMP "mt5-backup-$stamp"
New-Item -ItemType Directory -Path $staging -Force | Out-Null

$folders = @("MQL5", "profiles")
if ($IncludeConfig) { $folders += "config" }

foreach ($t in $terminals) {
    foreach ($f in $folders) {
        $src = Join-Path $t.FullName $f
        if (Test-Path $src) {
            & robocopy $src (Join-Path $staging "$($t.Name)\$f") /E /XD "Logs" /NFL /NDL /NJH /NJS /NP | Out-Null
            if ($LASTEXITCODE -ge 8) { throw "Copy failed for $src (robocopy exit code $LASTEXITCODE)." }
        }
    }
    "Backed up $($t.Name)"
}

New-Item -ItemType Directory -Path $Destination -Force | Out-Null
$zip = Join-Path $Destination "mt5-backup-$stamp.zip"
Compress-Archive -Path (Join-Path $staging "*") -DestinationPath $zip -Force
Remove-Item $staging -Recurse -Force

Get-ChildItem $Destination -Filter "mt5-backup-*.zip" | Sort-Object Name -Descending |
    Select-Object -Skip $Keep | Remove-Item -Force

"Saved: $zip ($([math]::Round((Get-Item $zip).Length / 1MB, 1)) MB)"
"Copy it off the VPS now and then, e.g. to your own PC, so a backup survives if the VPS doesn't."
