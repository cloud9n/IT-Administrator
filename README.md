# IT-Administrator — Windows System Auditing Scripts

## About the Project

This repository contains a suite of Windows batch scripts in [`system_auditing_scripts/`](./system_auditing_scripts) built for IT administrators to assess the health, performance, and security posture of a Windows machine directly from the command line. Each script targets a focused administrative task—such as mapping listening ports to their owning processes, inspecting browser extensions, auditing local administrators, or extracting failed sign-in events from the Security log. The flagship script, **SysAdmin Dashboard** (`system_admin_dashboard.bat`), brings several of these utilities together into a unified, menu-driven console capable of exporting reports in plain text, CSV, and HTML formats.

All scripts rely solely on native Windows tools (`ipconfig`, `netstat`, `tasklist`, `sc`, `wevtutil`, `systeminfo`, `net`, `netsh`, and PowerShell), so no third-party software or installation is required.

The core auditing scripts were tested on a live machine (**Windows 11 Pro, Build 26300, HP EliteBook 840 G8**) on **1 December 2026**. Detailed test findings and bugs encountered are documented in the [Implementation & Testing Steps](#implementation--testing-steps) section, and supporting screenshots are stored in the [screenshots](./screenshots) folder.

### Script Overview

| Script | Purpose | Requires Administrator? |
| :--- | :--- | :---: |
| `active_port_and_process_auditor.bat` | Enumerates every listening TCP port alongside its PID and owning executable | No |
| `admin_menu.bat` | Compact menu to flush the DNS cache, view established connections, and clear user temporary files | No |
| `alternate_data_streams_malware_hunter.bat` | Scans NTFS directories (`dir /r`) for hidden Alternate Data Streams (`:$DATA`) used to conceal payloads | No |
| `browser_wallet_wallet_intector_auditor.bat` | Lists installed Chrome extension IDs so they can be verified against the Chrome Web Store for malicious Web3 wallet drainers | No |
| `brute-force_detector_script.bat` | Retrieves the last 10 failed sign-in attempts (Event ID `4625`) from the Security event log | Yes |
| `health_monitor_script.bat` | Logs disk space, DHCP/DNS service status, and the 5 most recent System event errors to a dated `.log` file | No |
| `local_privilege_and_admin_group_watchdog.bat` | Audits members of the local `Administrators` group to detect unauthorized privilege escalation | No |
| `roque_wifi_blocker.bat` | Whitelists a single trusted Wi-Fi SSID and blocks all other surrounding networks using `netsh wlan` filters | Yes |
| `system_audit.bat` | Runs a full performance audit (system info, processes, disk, memory, CPU, uptime, threshold warnings) and exports TXT and CSV reports to `C:\ITAutomation\Reports` | No |
| `system_admin_dashboard.bat` | Menu-driven dashboard combining performance audits, network discovery, critical service checks, HTML reporting, remote port/spec/restart tools, and an operations log | Yes (for some options) |

> **Note:** `sys_info.bat` (system and network summary) was also included in the original test run below, though it is not currently stored in `system_auditing_scripts/`.

---

## Objectives

- **Rapid diagnostics:** Gather core system and network details quickly without opening multiple GUI utilities.
- **Health monitoring & record-keeping:** Track disk space, memory, CPU load, uptime, and critical services while saving structured logs and reports.
- **Early security detection:** Surface warning signs such as unfamiliar listening processes, suspicious browser extensions (e.g., crypto-wallet drainers), hidden NTFS Alternate Data Streams, unauthorized local admins, and repeated failed logons that may indicate brute-force or password-spraying activity.
- **Batch automation practice:** Apply key Windows batch scripting patterns—variables, `for /f` loops, `goto` menus, output redirection (`>` / `>>`), and invoking PowerShell from `.bat` files.
- **Unified workflow:** Consolidate standalone checks into a single dashboard suitable for daily administrative use.
- **Real-world validation:** Execute every script on a real system and document what works, what fails, and why.

---

## Implementation & Testing Steps

### 1. Download and Unblock the Scripts

Testing was performed in an **Administrator PowerShell** window so all scripts—including those requiring elevated privileges—could be run from the same session.

1. On the repository page, select **Code > Download ZIP**.
2. Open **PowerShell as Administrator** and run:

```powershell
cd $env:USERPROFILE\Downloads
Expand-Archive .\IT-Administrator-main.zip -DestinationPath . -Force
cd .\IT-Administrator-main\system_auditing_scripts
Get-ChildItem *.bat | Unblock-File
dir
```

`Unblock-File` clears the Mark-of-the-Web flag so Windows does not block scripts downloaded from the internet, and `dir` confirms all `.bat` files are present.

> **Tip:** In PowerShell, prefix batch files with `.\` (e.g., `.\system_audit.bat`). In Command Prompt, you can run them by filename alone.

---

### 2. Run and Test Each Script

| # | Command | Observed Result on Test Machine | Status | Screenshot |
| :-: | :--- | :--- | :--- | :-: |
| 1 | `.\sys_info.bat` *(initial test)* | Reported `CLIENT04`, user `HP`, `AMD64`, and four adapters (WiFi `10.20.69.154` / gateway `10.20.68.1`, VirtualBox `192.168.56.1`, Hyper-V CyberLab `10.10.10.1`, Hyper-V Default Switch `172.26.112.1`). The second "Current User" line printed blank. | Works (1 bug) | 01 |
| 2 | `.\active_port_and_process_auditor.bat` | Listed all listening TCP ports and owning executables—e.g., `135` `svchost.exe`, `445` `System` (SMB), `623`/`16992` `LMS.exe` (Intel AMT), `2179` `vmms.exe` (Hyper-V), `127.0.2.2:53` `warp-svc.exe` (Cloudflare WARP DNS). Completed in ~30 seconds. | Works | 02, 03 |
| 3 | `.\health_monitor_script.bat` | Failed with `'Log' is not recognized`, `'DNS)...' is not recognized`, and repeated `The system cannot find the path specified` errors. No log file was written and execution halted at the service check. | Broken on test PC | 04, 05 |
| 4 | `.\browser_wallet_wallet_intector_auditor.bat` | Printed `ECHO is off.` and detected zero extensions. A manual check found 11 Chrome profiles containing 40 extension folders, none of which were in `Default` (the only profile checked by the script). | Runs, misses all extensions | 06, 07 |
| 5 | `.\admin_menu.bat` | Option 1 returned `Successfully flushed the DNS Resolver Cache.` Option 2 displayed active connections (mostly Chrome on ports `443`/`5228` and Cloudflare WARP on `853`). Entering a command containing quotes crashed the menu with `eq was unexpected at this time.` | Works (input bug) | 08–11 |
| 6 | `.\system_audit.bat` | Completed all 8 steps and generated `Client04_Performance_20261201_170257.txt` and a matching `.csv` in `C:\ITAutomation\Reports`. Disk `C:` showed `41.52%` free, CPU load `9%`, thresholds OK. However, RAM displayed as `Total RAM GB: 16112.43` on a 16 GB machine. | Works (wrong units) | 12, 13 |
| 7 | `.\brute-force_detector_script.bat` | After 3 deliberate failed `runas /user:%COMPUTERNAME%\testuser cmd` attempts, surfaced all three Event `4625` records with `Account Name: testuser` and `Source Network Address: ::1`, though output included extra unrelated lines and omitted timestamps. | Works (noisy output) | 14–16 |
| 8 | `.\system_admin_dashboard.bat` | See the detailed option breakdown below. | Partially works | 17–24 |

#### SysAdmin Dashboard (`system_admin_dashboard.bat`) Option Results

| Option | Observed Behavior | Status |
| :--- | :--- | :--- |
| **1 — Performance audit** | Report saved successfully, but `'Uptime' is not recognized` and `'CPU...' is not recognized` appeared in the console. | Works (`&` bug) |
| **2 — Network scan** | Listed ~40 devices from the ARP cache on the training network along with broadcast/multicast entries. Misidentified "Admin IP" as `192.168.56.1` (VirtualBox adapter rather than WiFi), omitted hostnames, and did not log the action to the operations log. | Partially works *(screenshot withheld to protect other users' MAC addresses)* |
| **3 — Services and errors** | Showed DHCP, DNS, Event Log, Server, and Workstation as `Running`; WinRM and Windows Update as `Stopped`; listed 5 recent System errors. Not recorded in the operations log. | Works (`&` bug) |
| **4 — HTML report** | Opened in the browser but rendered raw CSS and literal `^` characters instead of a styled layout. Underlying metrics (OS, CPU, disk, log) were accurate. | Broken layout |
| **5 → 1 — Port check (`127.0.0.1`)** | Returned `Port 445 : True` and `False` for ports `22`, `80`, `443`, `3389`, and `5985`, matching `active_port_and_process_auditor.bat`. | Works |
| **5 → 2 — Remote specs (`127.0.0.1`)** | Returned a red WinRM connection error (`Connecting to remote server 127.0.0.1 failed ... WinRM`), which is expected because WinRM is stopped. | Works as designed (requires WinRM) |
| **5 → 3 — Remote restart** | Intentionally not tested due to a confirmation logic bug (see [Known Issues and How to Fix Them](#known-issues-and-how-to-fix-them)). | Not tested |
| **6 — Operations log** | Recorded dashboard launch, performance audit, HTML report, port scan, and remote specs, but missed the network scan and services check. | Works (incomplete) |

---

### 3. Safely Testing the Brute-Force / Failed Logon Detector

To generate failed logon events without targeting any external account or host, run:

```powershell
runas /user:$env:COMPUTERNAME\testuser cmd
```

Enter an incorrect password three times (Windows responds with `1326: The user name or password is incorrect.`). Running `.\brute-force_detector_script.bat` afterward will display all three Event `4625` entries.

---

### 4. Investigating a Suspicious Connection

When `admin_menu.bat` (Option 2) lists an active connection, the rightmost column is its **PID**. To identify the owning process:

```powershell
tasklist /fi "PID eq 15276"
```

On the test machine, this resolved to `chrome.exe`.

---

### 5. Scheduling Automated Execution (Optional)

1. Open **Task Scheduler** and choose **Create Basic Task**.
2. Name the task, select **Daily**, and set a schedule time.
3. Choose **Start a program**, browse to the `.bat` file, and set **Start in** to the script's directory.
4. Finish the wizard, then right-click the task and click **Run** to verify it works.

`system_audit.bat` is the best candidate for scheduled runs because it executed reliably and uses locale-independent report filenames.

---

## Recommendations

### Operational Best Practices

- **Quick triage:** Use `sys_info.bat` and `active_port_and_process_auditor.bat` as a fast first-pass check when troubleshooting or investigating a potentially compromised host. Always verify unfamiliar listening services—testing on this laptop surfaced Intel AMT (`LMS.exe` on ports `623` and `16992`) listening on all interfaces, which should be disabled if unused.
- **Routine health checks:** Schedule `system_audit.bat` for recurring baselines; it was the most dependable script tested and handles regional date formats cleanly.
- **Authentication monitoring:** Run `brute-force_detector_script.bat` regularly on servers and shared workstations. Repeated failures against one account suggest a **brute-force** attempt, while scattered failures across many accounts from one source indicate **password spraying**.
- **Do not rely on `browser_wallet_wallet_intector_auditor.bat` as-is:** Because it reported `0` extensions when `40` were installed across non-default profiles, relying on it unmodified can create a false sense of security.
- **Stay authorized:** Only execute these scripts on systems you own or have explicit permission to administer. All remote dashboard features were tested exclusively against loopback (`127.0.0.1`).
- **Protect generated reports:** Restrict `C:\ITAutomation` to administrators and avoid uploading raw reports publicly. Full audit reports include sensitive details such as Windows Product IDs, running processes, and internal IP addresses.

---

### Known Issues and How to Fix Them

1. **Unescaped `&` characters break commands (`health_monitor_script.bat`, `system_admin_dashboard.bat`):**
   In batch files, `&` chains a new command, so `echo Checking DHCP & DNS` prints half the message and tries to execute `DNS` as a command. In the dashboard, this occurs in five places—including two operations-log writes, which is why the network scan and services check are never logged.
   - **Fix:** Escape ampersands as `^&` or replace them with the word `and`.

2. **Locale-dependent `%DATE%` filenames (`health_monitor_script.bat`):**
   On non-US locales (e.g., `01/12/2026`), `%DATE:~4,2%` evaluates to `2/`, producing `ServerHealth_2026-2/-02.log`, which Windows interprets as a missing directory path and fails to create.
   - **Fix:** Generate dates with `powershell -NoProfile -Command "Get-Date -Format yyyyMMdd"`, matching `system_audit.bat`.

3. **Unsafe remote restart confirmation (`system_admin_dashboard.bat`):**
   `set /p CONFIRM` and `if /i "%CONFIRM%"=="Y"` sit inside the same parenthesized block, causing `%CONFIRM%` to expand before user input is read and reusing any stale value. Because this triggers a forced remote reboot, it should not be used until patched.
   - **Fix:** Enable `setlocal EnableDelayedExpansion` and reference `!CONFIRM!`.

4. **Malformed HTML report output (`system_admin_dashboard.bat`, Option 4):**
   Escaped `^<` and `^>` characters appear inside double quotes, where `cmd.exe` preserves the `^` literally. The resulting file contains `^<html^>`, causing browsers to display raw markup and CSS.
   - **Fix:** Write plain `<` and `>` inside quoted strings, or ship dedicated `.ps1` helper scripts instead of generating them via `echo`.

5. **Menu crashes on special characters (`admin_menu.bat`, `system_admin_dashboard.bat`):**
   Supplying input containing quotes breaks `if "%choice%"=="1"`—an example of unsanitized user input in the same risk class as command injection.
   - **Fix:** Validate input before evaluation (for example, allow only a single numeric digit).

6. **Incomplete browser and profile coverage (`browser_wallet_wallet_intector_auditor.bat`):**
   Only `Chrome\User Data\Default\Extensions` is inspected, and a bare `echo` prints `ECHO is off.`
   - **Fix:** Iterate through all `Profile *` directories, add Microsoft Edge (`%LOCALAPPDATA%\Microsoft\Edge\User Data`), and replace bare `echo` with `echo.`.

7. **Incorrect RAM unit calculation (`system_audit.bat`, Section 4):**
   Windows reports memory in kilobytes; dividing once by `1024` yields megabytes, yet the label reads GB (`Total RAM GB: 16112.43`). Percentage usage remains accurate.
   - **Fix:** Divide by `1MB` (`1024 × 1024`).

8. **Noisy failed logon output without timestamps (`brute-force_detector_script.bat`):**
   `findstr /i "Account Name: Source Network Address: TimeCreated"` treats spaces as OR delimiters (matching any single word), and `wevtutil` text output uses `Date:` rather than `TimeCreated`.
   - **Fix:** Use literal phrase matching: `findstr /i /c:"Account Name:" /c:"Source Network Address:" /c:"Date:"`.

9. **Inaccurate network discovery (`system_admin_dashboard.bat`, Option 2):**
   Selects the first non-loopback interface (VirtualBox on this machine) and dumps the local ARP cache, showing only recently contacted hosts plus broadcast/multicast entries and no hostnames.
   - **Fix:** Select the adapter with a default gateway, filter out `224.*`, `239.*`, and `.255` addresses, and resolve names with `Resolve-DnsName`.

10. **Smaller issues:**
    - `sys_info.bat` mislabels the time zone row as `"Current User"` and references a nonexistent `%Time_Zone%` variable (replace with `tzutil /g`).
    - `tasklist` truncates long process names (e.g., `AppleMobileDeviceService.`).
    - `active_port_and_process_auditor.bat` audits TCP ports only.
    - `admin_menu.bat` does not remove subdirectories inside `%TEMP%`.
    - `health_monitor_script.bat` relies on `wmic`, which is deprecated in Windows 11.
