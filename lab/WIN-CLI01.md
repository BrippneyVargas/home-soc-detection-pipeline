# WIN-CLI01 build notes

**Date built:** 2026-11-16 (rebuilt on a new ISO after the first one expired)
**Time spent:** 10 hours
**Snapshots taken:** cli01-domain-joined (taken after the successful domain join), sysmon-ok (after Sysmon was installed), logging-on (taken after the Elastic Agent was verified)
**Evaluation start date (Windows only):** 2026-11-16 (new ISO). Ends 2027-02-14 (90 days from build; confirmed by `slmgr /xpr` showing "license valid for 89 days" on 2026-11-17, consistent with the 90-day window)

## 1. Purpose
WIN-CLI01 is the employee workstation, joined to `corp.lab`. Most of the attacks run here, so it produces most of the logs. Since Part 7 it also has Sysmon and the Elastic Agent (policy `windows-endpoints`), so its Security, PowerShell and Sysmon logs go to SIEM01.

## 2. VM settings
| Setting | Value |
| --- | --- |
| OS / version | Windows 11 Enterprise Evaluation, build 26300 |
| ISO | `26300.9457.260913-1737.26h2_ge_release_svc_refresh_CLIENTENTERPRISEEVAL_OEMRET_x64FRE_en-us.iso` |
| RAM | 4096 MB |
| CPUs | 2 |
| Disk | 60 GB, dynamically allocated |
| Motherboard | EFI on, Secure Boot on, TPM v2.0 |
| Adapter 1 | Internal Network `corplan`, MAC 08:00:27:FF:79:7B |
| Adapter 2 | Host-only (Mgmt-Net), MAC 08:00:27:EF:12:A4 |
| Adapter 3 | NAT, MAC 08:00:27:FD:8C:97, Cable Connected unticked |
| Shared folder | `downloads` (read-only, auto-mount, machine-permanent) pointing to the downloads folder on the host. Used in Part 7 for Sysmon and the agent. Removed at the end of 7.8 |
| Other | Unattended install off. Video memory 128 MB. Shared Clipboard: Bidirectional. Guest Additions installed |

## 3. Network
| Interface | Network | IP |
| --- | --- | --- |
| Corp (MAC 08-00-27-FF-79-7B) | Corp-LAN | 10.10.10.20/24, DNS 10.10.10.10 |
| Mgmt (MAC 08-00-27-EF-12-A4) | Mgmt-Net | 10.10.20.21/24 |
| NAT (MAC 08-00-27-FD-8C-97) | NAT | Disconnected (no lab address) |

The adapter names Windows gave (Ethernet, Ethernet 2, Ethernet 3) changed between checks, so the adapters were renamed by MAC address to `Corp`, `Mgmt` and `NAT`. The MACs belong to this rebuilt VM and differ from the first WIN-CLI01.

The clock runs on UTC (same as DC01 and SIEM01), so the taskbar shows a time 7 hours ahead of Denver. Kibana also shows UTC-based times, so they line up.

## 4. Commands run
```
# 5.2 Network (adapters matched by MAC address)
$corp = (Get-NetAdapter | Where-Object MacAddress -eq "08-00-27-FF-79-7B").Name
Rename-NetAdapter -Name $corp -NewName "Corp"
$mgmt = (Get-NetAdapter | Where-Object MacAddress -eq "08-00-27-EF-12-A4").Name
Rename-NetAdapter -Name $mgmt -NewName "Mgmt"
$nat = (Get-NetAdapter | Where-Object MacAddress -eq "08-00-27-FD-8C-97").Name
Rename-NetAdapter -Name $nat -NewName "NAT"
New-NetIPAddress -InterfaceAlias "Corp" -IPAddress 10.10.10.20 -PrefixLength 24
Set-DnsClientServerAddress -InterfaceAlias "Corp" -ServerAddresses 10.10.10.10
New-NetIPAddress -InterfaceAlias "Mgmt" -IPAddress 10.10.20.21 -PrefixLength 24
Set-DnsClient -InterfaceAlias "Mgmt" -RegisterThisConnectionsAddress $false
Set-DnsClient -InterfaceAlias "NAT" -RegisterThisConnectionsAddress $false
Set-TimeZone -Id "UTC"
Rename-Computer -NewName WIN-CLI01 -Restart

# 5.2 Test (DC01 running)
Test-NetConnection 10.10.10.10 -Port 445
Resolve-DnsName corp.lab

# 5.3 Join the domain
Add-Computer -DomainName corp.lab -Credential CORP\Administrator -Restart

# Fix on DC01 after the account was deleted by mistake: rejoin (same WMI unjoin + Add-Computer steps as the Problems table below)
Remove-Computer -UnjoinDomainCredential CORP\Administrator -WorkgroupName WORKGROUP -Force -Restart
Add-Computer -DomainName corp.lab -Credential CORP\Administrator -Restart

# On DC01: reset the lab user passwords (password entered at the prompt, stored in the password manager)
$pw = Read-Host -AsSecureString "New lab user password"
"alice","bob","dave","erin","frank","adm.carol","svc.backup" | ForEach-Object { Set-ADAccountPassword -Identity $_ -Reset -NewPassword $pw }

# 7.2 Apply the audit GPO (SOC-Audit-and-Logging) and check it
gpupdate /force
auditpol /get /subcategory:"Logon","Process Creation","Credential Validation","File Share"
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit" /v ProcessCreationIncludeCmdLine_Enabled
reg query "HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging" /v EnableScriptBlockLogging
reg query "HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging" /v EnableModuleLogging

# gpupdate failed with "lack of network connectivity to a domain controller": the secure channel was broken
Test-ComputerSecureChannel -Verbose                     # False
Test-ComputerSecureChannel -Repair -Credential CORP\Administrator   # failed: cannot find the computer account
# Remove-Computer with no credentials gave "Access is denied", so the domain membership was removed locally instead:
$cs = Get-WmiObject Win32_ComputerSystem
$cs.UnjoinDomainOrWorkgroup($null, $null, 0)            # ReturnValue 0
Restart-Computer
Add-Computer -DomainName corp.lab -Credential CORP\Administrator -Restart
Test-ComputerSecureChannel                              # True

# 7.3 Sysmon (files from the VirtualBox shared folder)
New-Item -ItemType Directory C:\Tools\Sysmon -Force | Out-Null
Copy-Item "\\VBOXSVR\downloads\Sysmon.zip" C:\Tools\
Expand-Archive C:\Tools\Sysmon.zip C:\Tools\Sysmon -Force
Copy-Item "\\VBOXSVR\downloads\sysmonconfig.xml" C:\Tools\Sysmon\
C:\Tools\Sysmon\Sysmon64.exe -accepteula -i C:\Tools\Sysmon\sysmonconfig.xml
Get-Service Sysmon64

# 7.6 Elastic Agent 9.5.6 (Windows x86_64), policy windows-endpoints, Fleet Server https://10.10.20.10:8220
# Run in an elevated PowerShell. The enrollment token is a secret and is not recorded here.
Copy-Item \\VBOXSVR\downloads\elastic-agent-*-windows-x86_64.zip C:\Tools\
Expand-Archive C:\Tools\elastic-agent-*-windows-x86_64.zip C:\Tools\agent -Force
cd C:\Tools\agent\elastic-agent-9.5.6-windows-x86_64
$t = "<token from Fleet, Enrollment tokens, windows-endpoints>"
.\elastic-agent.exe install --url=https://10.10.20.10:8220 --enrollment-token=$t --insecure
Get-Service "Elastic Agent", Sysmon64
```

## 5. Checks
| Check | Command | Result |
| --- | --- | --- |
| IP addresses | `Get-NetIPAddress -AddressFamily IPv4` | Pass: Corp 10.10.10.20, Mgmt 10.10.20.21 |
| Build | `systeminfo` | Pass: Windows 11 Enterprise Evaluation, 10.0.26300, fresh install on 2026-11-16 |
| Licence | `slmgr /xpr` | Pass: Windows is in Evaluation mode, license valid for 89 days (checked 2026-11-17), consistent with the 90-day window from the 2026-11-16 build date. On 2026-11-23 the desktop watermark briefly read "Windows License is expired" with the old build text (26100) even though `Get-ComputerInfo` reported build 26300. The watermark was gone later the same day |
| DNS | `Resolve-DnsName corp.lab` | Pass: returns 10.10.10.10 |
| DC01 port 445 | `Test-NetConnection 10.10.10.10 -Port 445` | Pass: `TcpTestSucceeded : True` |
| Domain membership | `(Get-CimInstance Win32_ComputerSystem) \| Select Name, Domain, PartOfDomain` | Pass: WIN-CLI01, corp.lab, True (re-checked after the second rejoin on 2026-11-23) |
| Domain controller | `nltest /dsgetdc:corp.lab` | Pass: \\DC01.corp.lab (10.10.10.10 earlier, 10.10.20.11 on 2026-11-23, either works) |
| Secure channel | `Test-ComputerSecureChannel` | Pass: True after the rejoin on 2026-11-23 |
| Domain sign-in | Sign in at the login screen | Pass: CORP\alice and CORP\bob (earlier). alice was signed in again on 2026-11-24 for the 4624 test, confirmed |
| Audit policy | `auditpol /get /subcategory:"Logon","Process Creation","Credential Validation","File Share"` | Pass: Success and Failure on Logon, Credential Validation and File Share, Success on Process Creation (2026-11-23) |
| Command line, script block and module logging | the three `reg query` lines above | Pass: all `0x1` |
| Sysmon running | `Get-Service Sysmon64` | Pass: Running (Automatic). Events were arriving in Kibana, which confirms it |
| Elastic Agent | Fleet, Agents | Pass: WIN-CLI01 Healthy, policy windows-endpoints, version 9.5.6 |
| Sysmon events in Kibana | Discover, `data_stream.dataset : "windows.sysmon_operational" and host.name : "win-cli01"` | Pass: 842 documents in 15 minutes |
| Sysmon sees Notepad | `process.name : *otepad*` | Pass: 2 events (event code 7, image loaded). The process name has a capital N, so `notepad.exe` finds nothing |
| PowerShell logging | `data_stream.dataset : "windows.powershell_operational"` after running `Get-Date` | Pass: 8 documents |
| Failed logons | `event.code : "4625"` | Pass: 3 events from the wrong-password attempts |
| Successful logons | `event.code : "4624" and host.name : "win-cli01"` | Pass: 18 events |

## 6. Problems and fixes
| Error text | Cause | Fix |
| --- | --- | --- |
| "Windows License is expired", `slmgr /xpr` showed "Windows is in Notification mode" (build 26100.ge_release.240331-1435) | The first ISO was an old evaluation build (March 2024) whose evaluation period had already ended | Downloaded a current Windows 11 Enterprise evaluation ISO (build 26300) from the Microsoft Evaluation Center and rebuilt the VM |
| Still saw build 26100 after rebuilding | The old install was still running | Confirmed the new install with `systeminfo` (OS Version 26300, Original Install Date 2026-11-16) |
| Black screen during Windows setup | Setup was restarting in the background | Waited, then it continued |
| "Select Folder" window at the network screen | The driver-install dialog opened by accident | Clicked Cancel, then "I don't have internet" and "Continue with limited setup" |
| Adapter names (Ethernet, Ethernet 2, Ethernet 3) changed between checks | Windows renumbered the adapters | Matched each adapter by MAC address and renamed them Corp, Mgmt and NAT |
| `New-NetIPAddress : Instance MSFT_NetIPAddress already exists` (error 87) | The address was already set | Verified with `Get-NetIPAddress`, no change needed |
| `Rename-Computer : ... the new name is the same as the current name` | The computer was already named WIN-CLI01 | None needed |
| `Add-Computer : Cannot add computer 'WIN-CLI01' to domain 'corp.lab' because it is already in that domain` | The first `Add-Computer` run had already joined it and restarted the VM | Verified with `Get-CimInstance Win32_ComputerSystem` (PartOfDomain True), no change needed |
| `nltest /sc_verify:corp.lab` gave `ERROR_ACCESS_DENIED` (Status = 5) | PowerShell was not run as Administrator | Reran in an elevated PowerShell: NERR_Success |
| Sign-in as CORP\alice would fail after `Remove-ADComputer -Identity WIN-CLI01` was run on DC01 | The command was run after the join, so it deleted the computer account of the working VM | Left the domain and joined again via the WMI unjoin steps in Section 4 |
| CORP\alice password rejected | The lab user password was not the one remembered | Reset it on DC01 with `Set-ADAccountPassword`, then alice and bob signed in. Reset again on 2026-11-24, confirmed working |
| `ForEach-Object` asked for `Process[0]` | The one-line command was cut off when typed | Pasted it again as a single line |
| `gpupdate /force`: "Computer policy could not be updated successfully... lack of network connectivity to a domain controller", while ping, DNS and `nltest /dsgetdc` all worked | The secure channel to the domain was broken (`Test-ComputerSecureChannel` returned False). The computer account WIN-CLI01 was no longer in AD on DC01 (`Get-ADComputer -Filter *` listed only DC01). The reason is not confirmed | `Test-ComputerSecureChannel -Repair` failed ("Cannot find the computer account"), so the machine was unjoined and joined again (next three rows) |
| `Remove-Computer -WorkgroupName WORKGROUP -Force -Restart`: "Failed to unjoin computer... Access is denied" | It was run with no domain credentials while the trust was broken. The same command with `-UnjoinDomainCredential` also did not complete | Local unjoin with WMI: `$cs.UnjoinDomainOrWorkgroup($null,$null,0)` returned ReturnValue 0, then restarted |
| After the WMI unjoin, `PartOfDomain` was still True until the restart | The unjoin only takes effect after a restart | Restarted, signed in as `.\localadmin`, then `Add-Computer -DomainName corp.lab -Credential CORP\Administrator -Restart`. `Test-ComputerSecureChannel` returned True and `gpupdate /force` worked |
| `Copy-Item "\\VBOXSVR\downloads\sysmonconfig.xml"`: "Cannot find path... because it does not exist" | The file on the host was named `sysmonconfig.xml.xml` (double extension). The share view also lagged after the file was renamed on the host | Renamed the file on the host so it is `sysmonconfig.xml`, then copied it. `Get-ChildItem \\VBOXSVR\downloads` shows the real names |
| `elastic-agent install`: "Error: fail to enroll: invalid enrollment token", and the agent was uninstalled again | The text after `--enrollment-token=` was an old command pasted from the clipboard, and on the next try the literal text `<TOKEN>` | Copied the real token from Kibana, Fleet, Enrollment tokens (eye icon, row windows-endpoints) into a variable (`$t`, length 60) and used `--enrollment-token=$t` |
| `elastic-agent install`: "unable to perform install command, not executed with Administrator permissions" | PowerShell was not run as Administrator | Opened PowerShell with Run as administrator |
| The VM froze while Kibana, DC01, UBU-SRV01 and Kali were also running | The host computer was short on memory and CPU | Machine, Reset in VirtualBox (snapshot restore left unticked so the agent stayed installed), shut down Kali, then checked `Get-Service "Elastic Agent", Sysmon64` and Fleet |
| Discover search `process.name : "notepad.exe"` returned nothing | The process name is `Notepad.exe` (capital N) and KQL matches the exact case | Searched with `process.name : *otepad*` |
| Yellow banner "Problem with 1 cluster" in Discover, Inspector said "Request timed out before completion" (15 of 15 shards successful) | SIEM01 was slow while the host was busy | Used a short time range and pressed Refresh. The data was fine |

## 7. Notes for the report
- Which account to use: `CORP\alice` and `CORP\bob` for normal user activity and the benign baseline, `localadmin` for installing tools and running Atomic Red Team tests on this PC, and `CORP\adm.carol` for admin-share and remote-execution tests against DC01 (HSOC-006).
- Windows Defender is left on for now and dealt with in Part 10.
- The Windows 11 evaluation lasts about 90 days from 2026-11-16, so it ends around 2027-02-14. An older evaluation ISO can already be expired when downloaded, so check the build and `slmgr /xpr` right after installing.
- The Windows 11 VM uses EFI, Secure Boot and TPM v2.0, which Windows 11 needs to install.
- The Elastic Agent enrolls with `--insecure` (the Fleet Server certificate is self-signed). This is accepted in the isolated lab and is stated as a limitation in the report.
- Detection rules: `process.name` matches are case-sensitive (`Notepad.exe`, not `notepad.exe`), so rules should match the case Sysmon records or use a wildcard.
- If WIN-CLI01 reports "lack of network connectivity to a domain controller" while ping and DNS work, check `Test-ComputerSecureChannel` and whether the computer account still exists in AD before changing anything else.