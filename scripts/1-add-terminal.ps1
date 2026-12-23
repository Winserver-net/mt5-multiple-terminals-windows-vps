# Creates another MT5 terminal by copying an existing MT5 installation into its own
# folder under C:\MT5, and adds a desktop shortcut that starts it in portable mode
# (all its data stays in that one folder).
# Run in Windows PowerShell (Administrator not required unless the source is protected).
#
#   .\1-add-terminal.ps1 -Name BrokerA-Live
#   .\1-add-terminal.ps1 -Name BrokerA-Demo -Source "C:\Program Files\BrokerA MetaTrader 5"
#
# Tip: install MT5 once from your broker's official site, then run this once per account.

param(
    [Parameter(Mandatory = $true)][ValidatePattern('^[A-Za-z0-9_-]{1,40}$')][string]$Name,
    [string]$Source = "",
    [string]$Root = "C:\MT5"
)

$ErrorActionPreference = "Stop"

# --- Find the installation to copy -------------------------------------------
if (-not $Source) {
    $found = foreach ($base in $env:ProgramFiles, ${env:ProgramFiles(x86)}) {
        if ($base -and (Test-Path $base)) {
            Get-ChildItem $base -Directory -ErrorAction SilentlyContinue | Where-Object {
                Test-Path (Join-Path $_.FullName "terminal64.exe")
            }
        }
    }
    if (-not $found) { throw "No MT5 installation found in Program Files. Install MT5 from your broker first, or use -Source." }
    if (@($found).Count -gt 1) {
        "Several MT5 installations found. Run again with -Source and one of these:"
        $found | ForEach-Object { "  -Source `"$($_.FullName)`"" }
        return
    }
    $Source = @($found)[0].FullName
}
if (-not (Test-Path (Join-Path $Source "terminal64.exe"))) { throw "terminal64.exe not found in $Source" }

$target = Join-Path $Root $Name
if (Test-Path $target) { throw "$target already exists. Choose another name." }

# Copying from a running terminal can copy half-written files
$sourceExe = Join-Path $Source "terminal64.exe"
$running = Get-CimInstance Win32_Process -Filter "Name='terminal64.exe'" | Where-Object { $_.ExecutablePath -eq $sourceExe }
if ($running) { throw "MT5 in $Source is running. Close it (File > Exit) and run this again." }

# --- Copy --------------------------------------------------------------------
New-Item -ItemType Directory -Path $Root -Force | Out-Null
"Copying $Source"
"     to $target ..."
# Program files only: leave out logs and downloaded price history, which the new terminal builds itself
& robocopy $Source $target /E /XD "logs" "bases" "Tester" /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Copy failed (robocopy exit code $LASTEXITCODE)." }

# --- Desktop shortcut (portable mode) ----------------------------------------
$exe = Join-Path $target "terminal64.exe"
$shell = New-Object -ComObject WScript.Shell
$lnk = $shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath("Desktop")) "MT5 - $Name.lnk"))
$lnk.TargetPath = $exe
$lnk.Arguments = "/portable"
$lnk.WorkingDirectory = $target
$lnk.IconLocation = "$exe,0"
$lnk.Save()

""
"Done: $target"
"1. Double-click 'MT5 - $Name' on the desktop."
"2. File > Login to Trade Account: log in to the account for this terminal and tick 'Save password'."
"3. Check File > Open Data Folder opens $target (that confirms portable mode)."
"4. Copy your EAs/indicators into $target\MQL5\Experts (or \Indicators). The new terminal starts empty."
"5. Attach your EAs, turn on Algo Trading, then File > Exit once so the settings are saved."
