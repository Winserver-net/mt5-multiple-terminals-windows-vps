# Run Multiple MT5 Terminals on One Windows VPS (PowerShell)

PowerShell scripts to **run several MetaTrader 5 terminals on one Windows VPS**: one terminal per account or broker, each in its own folder in portable mode, all started automatically after sign-in, restarted if one closes, checked for memory use and backed up.

Full step-by-step guide: **[How to Run Multiple MT5 Terminals on One Windows VPS]( https://www.winserver.net/blog/URL スラッグmultiple-mt5-terminals-windows-vps)**

## Why separate terminals?

An MT5 terminal is logged in to **one trading account at a time**, and two copies can't run from the same folder. To trade several accounts at once (live and demo, two brokers, a prop firm challenge), each account needs its own MT5 installation folder. These scripts set that up and keep it running.

## What's in this repository

| Script | What it does | Changes your server? |
|---|---|---|
| `scripts/1-add-terminal.ps1` | Copies your MT5 installation to `C:\MT5\<Name>` and adds a desktop shortcut that starts it in portable mode | Yes |
| `scripts/2-start-terminals.ps1` | Starts every terminal in `C:\MT5` that isn't already running, one at a time | Starts MT5 |
| `scripts/3-autostart-at-logon.ps1` | Starts all terminals when you sign in, and restarts any that close (watchdog, every 5 minutes) | Yes |
| `scripts/4-check-terminals.ps1` | Shows each terminal's status, portable mode, memory and CPU, and the VPS's free memory | No |
| `scripts/5-backup-terminals.ps1` | Zips the MQL5 folder (EAs, indicators, .set files) and profiles of every terminal | Backup only |

## Requirements

- Windows Server 2019 or later, or Windows 10/11
- MT5 installed once from your broker's official site
- Memory: depends on charts and EAs. Use `4-check-terminals.ps1` to see real usage. As a rough guide, 2 GB for 1 to 2 terminals, 4 GB for 3 to 5, more for many terminals or heavy indicators

## Quick start

Download the ZIP (**Code → Download ZIP**), extract it on the VPS, and open **PowerShell** in the `scripts` folder:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

# 1. One terminal per account
.\1-add-terminal.ps1 -Name BrokerA-Live
.\1-add-terminal.ps1 -Name BrokerA-Demo
```

For each new desktop shortcut (**MT5 - BrokerA-Live**, ...):
1. Open it and log in to that account (**File → Login to Trade Account**), ticking **Save password**
2. Check **File → Open Data Folder** opens `C:\MT5\<Name>`. That confirms portable mode
3. Copy your EAs into that folder's `MQL5\Experts`, attach them, turn on **Algo Trading**
4. **File → Exit** once, so the charts and EAs are saved

```powershell
# 2. Start them all
.\2-start-terminals.ps1

# 3. Start automatically at sign-in, and restart any that close
.\3-autostart-at-logon.ps1

# 4. Check memory and status
.\4-check-terminals.ps1

# 5. Back up EAs and settings
.\5-backup-terminals.ps1
```

If you have several MT5 installations (different brokers), add `-Source`:

```powershell
.\1-add-terminal.ps1 -Name BrokerB-Live -Source "C:\Program Files\BrokerB MetaTrader 5"
```

You can also install each terminal with the broker's installer: click **Settings** in the installer and choose a folder such as `C:\MT5\BrokerB-Live`. The start, check and backup scripts work the same way.

## After a VPS restart

MT5 is a desktop program and needs a signed-in Windows session. `3-autostart-at-logon.ps1` starts the terminals **when you sign in**. For them to start after a restart without anyone connecting, Windows must sign in automatically, for example with Microsoft's [Sysinternals Autologon](https://learn.microsoft.com/sysinternals/downloads/autologon), which stores the password encrypted.

When you leave Remote Desktop, **close the window (disconnect)**. Don't **sign out**, because signing out closes every terminal.

## Turning one terminal off

The watchdog restarts any terminal that isn't running. To stop one on purpose, create an empty file named `DISABLED` in its folder (e.g. `C:\MT5\BrokerA-Demo\DISABLED`), then close it. Delete the file to bring it back.

## Troubleshooting

| Problem | Fix |
|---|---|
| "Running scripts is disabled on this system" | Run `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force` in the same window |
| Data Folder opens `AppData\Roaming\MetaQuotes\...` | The terminal wasn't started with `/portable`. Use the desktop shortcut or `2-start-terminals.ps1` |
| A terminal asks for the password after restart | Log in again and tick **Save password** |
| EAs aren't trading after a restart | Check the **Algo Trading** button is green and the chart shows the EA's icon. Then **File → Exit** once to save |
| Terminals don't start after a VPS restart | Windows isn't signing in automatically. Set up automatic sign-in (see above) |
| Memory above 85% | Close unused charts, lower **Tools → Options → Charts → Max bars in chart**, or use more memory |

## Safety tips

- Don't log the **same account** into two terminals running the same EA: it will open duplicate trades
- Install MT5 only from your broker's official site, and only use EAs from sources you trust
- Lock down Remote Desktop (strong password, allow only your IP if you can)

## License

[MIT](LICENSE). Provided as-is, without warranty. Test on a demo account first.

---

Maintained by [Winserver](https://www.winserver.net/), Windows VPS hosting in Osaka, Japan. More scripts: [github.com/Winserver-net](https://github.com/Winserver-net)

MetaTrader is a registered trademark of MetaQuotes Ltd. This project is not affiliated with MetaQuotes.
