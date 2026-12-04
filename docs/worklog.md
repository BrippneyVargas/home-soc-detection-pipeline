# Work Log

## September 2026
- **2026-09-08:** Chose the capstone topic: a home SOC detection pipeline (log collection, Sigma rules, Atomic Red Team tests, tuning).
- **2026-09-15:** Wrote the project proposal: goals, the 7 detections mapped to MITRE ATT&CK (T1110, T1059.001, T1053.005, T1547.001, T1003.001, T1021.002, T1046), research questions, and the milestone plan (M1 to M5 and the final).
- **2026-09-22:** Planned the lab: six VMs (SIEM01, DC01, WIN-CLI01, UBU-SRV01, KALI01, SENSOR01), the Corp-LAN and Mgmt-Net networks, and the IP plan.
- **2026-09-22:** Checked that the host computer can run the lab (VirtualBox, Intel i7, 32 GB RAM, 1 TB SSD, VT-x enabled in BIOS).
- **2026-09-19 / 2026-10-03:** Submitted M1 (project proposal) and M2 (design document, Version 1.0).

## 2026-10-18
- Created GitHub repository and project folder structure.
- Installed VirtualBox and created the Mgmt-Net host-only network (10.10.20.1/24, DHCP off). Verified with ipconfig (Ethernet 5).
- Saved the IP plan in docs/network-plan.md.

## 2026-11-02
- Created Python venv, installed sigma-cli 3.1.0, pandas, jupyter, elasticsearch.
- Installed sigma elasticsearch plugin; `ecs_windows` pipeline present.
- Decided to stay on sigma-cli 3.1.0 for consistency (4.0.0 exists).
- Repo is inside OneDrive; watching for sync issues with .venv.
- Next: download ISOs, build SIEM01.
- Note: M3 was due Nov 1 and M4 is due Nov 15, so the build is behind the plan. Core pipeline first, stretch work only if time allows.

## 2026-11-08
- Started the Windows Server 2022 evaluation for DC01 (180-day evaluation).
- Downloaded the sysmon-modular `sysmonconfig.xml` for later (Part 7).

## 2026-11-09
- Built DC01 (Windows Server 2022 Standard Evaluation, build 20348, hostname DC01, domain corp.lab). About 4 hours.
- Static IPs 10.10.10.10 (Corp-LAN) and 10.10.20.11 (Mgmt-Net). Created the OU LabUsers with 7 user accounts. DNS returns only 10.10.10.10. Time zone UTC.
- Notes saved in lab/DC01.md.

## By 2026-11-14
- Built SIEM01 (Ubuntu Server 24.04.5, Elasticsearch, Kibana and Fleet Server 9.5.6, Basic license). Set the Fleet output address in kibana.yml because the default output was locked. Snapshot `siem01-clean`.
- Problems fixed: reset-password failed while Elasticsearch was off, duplicate `server.host` in kibana.yml and missing encryption keys, arm64 build downloaded by mistake. All in lab/SIEM01.md.

## 2026-11-16
- The first Windows 11 ISO had expired, so I rebuilt WIN-CLI01 on a new evaluation ISO (Windows 11 Enterprise Evaluation, build 26300). Joined it to corp.lab and signed in as CORP\alice and CORP\bob. Reset the alice password on DC01.
- Re-checked DC01: IPs, 7 users, DNS, UTC and domain name all passed.

## 2026-11-17
- Built UBU-SRV01 (Ubuntu Server 24.04.5, kernel 6.8.0-149, 10.10.10.30 and 10.10.20.31) and KALI01 (Kali 2026.3, 10.10.10.50 and 10.10.20.51). Both sync time from DC01 with chrony (offset under 1 second).
- Downloaded the Elastic Agent 9.5.6 packages for Windows and Linux x86_64 to the downloads folder.

## 2026-11-18
- Applied the audit policy by Group Policy; `auditpol` on DC01 showed Success and Failure on Logon, Credential Validation, File Share and Kerberos, and Success on Process Creation.

## 2026-11-23
- Problem: the audit GPO had disappeared on DC01 (`Get-GPO -All` showed only the two default GPOs). Recreated it, linked it to the Domain Controllers OU and the domain root, and wrote the audit.csv in SYSVOL.
- Problem: `auditpol` still showed No Auditing. Cause: the Advanced Audit CSE GUID was missing from `gPCMachineExtensionNames`. Fixed it with `Set-ADObject`; the settings then applied on DC01. Snapshot `audit-gpo-ok` taken.
- Problem: WIN-CLI01 `gpupdate` failed ("lack of network connectivity") although ping, DNS and `nltest` worked. Cause: broken secure channel and a missing computer account in AD. Unjoined it with WMI, restarted, rejoined; `Test-ComputerSecureChannel` returned True and the audit policy applied.
- Sysmon installed on DC01 and WIN-CLI01 with sysmon-modular. Added the shared folder `downloads` on DC01 (it was missing).
- Installed the System (3.5.0), Windows (3.13.1) and Auditd Manager (1.21.1) integrations from the Integrations page (SIEM01 NAT cable on, then off). Created the three Fleet policies: `windows-endpoints`, `linux-endpoints` and `network-sensor`.

## 2026-11-24
- Installed Elastic Agent 9.5.6 on WIN-CLI01, DC01, UBU-SRV01 and KALI01 (elevated PowerShell on Windows; `scp` of the Linux package). Fixed problems on the way: not elevated, a wrong enrollment token (pasted the placeholder), wrong folder on DC01.
- Checks in Discover (7.7) all passed: hosts reporting (kali 48.5%, dc01 17.3%, win-cli01 17.2%, siem01 10.3%, ubu-srv01 6.7%), Sysmon on win-cli01 (842 documents in 15 min), PowerShell logging (8), failed logons 4625 (3), successful logons 4624 (18), Linux auditd (130). Learned that KQL is case sensitive and that a yellow cluster banner is a timeout, not data loss.
- Exported the GPO backup to lab/gpo/gpo-backup.zip. Turned the SIEM01 NAT cable off again. Snapshots `sysmon-ok` and `logging-on` taken.

## 2026-11-25 and 2026-11-26
- Updated the lab notes for DC01, WIN-CLI01, UBU-SRV01, KALI01 and SIEM01 (new notes template, Part 7 content) and the README status. Merged the versions table into docs/versions.md.
- Built SENSOR01 (Ubuntu Server 24.04.5, kernel 6.8.0-151): Adapter 1 on `corplan` (listening, no IP), Adapter 2 on Mgmt-Net (10.10.20.41), Adapter 3 NAT (temporary). Netplan applied.

## 2026-11-27
- Installed Zeek 9.0.1 on SENSOR01 (Postfix prompt: Local only). Configured `node.cfg` (interface `enp0s3`), `networks.cfg` and `ignore_checksums`; `zeekctl deploy` ran and showed running.
- Scan test: `nmap -p 1-200 10.10.10.10` from KALI01 gave 805 connections in `conn.log` from 10.10.10.50.
- Added the Zeek Logs integration (5.0.2) to the `network-sensor` policy with only conn, dns, notice, smb_mapping and smb_files on. Installed the Elastic Agent on SENSOR01.
- Problem: Kibana showed only error documents (`Processor 'json'... Unrecognized token`). Cause: Zeek wrote tab-separated text and the integration expects JSON. Fix: `redef LogAscii::use_json = T;`. After that 401 `zeek.connection` documents arrived.
- Time sync: chrony on SENSOR01 and SIEM01 with DC01 as the source. DC01 reports about 10 s of uncertainty, so added `maxdistance 16` and `chronyc makestep`.

## 2026-11-28
- Problem: SENSOR01 was unreachable (SSH timed out, `enp0s8` DOWN). Cause: I unticked Cable Connected on the wrong adapter (Adapter 2 = Mgmt instead of Adapter 3 = NAT). Fixed.
- Copied `node.cfg`, `networks.cfg`, `local.zeek` and `chrony.conf` into lab/sensor01/. Both NAT cables off. Snapshots `sensor-clean` (SENSOR01) and `siem01-final` (SIEM01).
- Read the versions: Zeek Logs integration 5.0.2, SIEM01 and SENSOR01 on Ubuntu 24.04.5 LTS. Wrote lab/Sensor01.md and updated the README and docs/versions.md.

## 2026-11-29
- Part 9: wrote the 7 Sigma files in rules/sigma (HSOC-001 to HSOC-007). `sigma check` found 0 errors. Converted with `sigma convert -t lucene -p ecs_windows` into rules/elastic (HSOC-007 without a pipeline, because the Zeek field names in the Elastic integration differ). Added rules/metadata.csv, docs/sigma-gaps.md (counting and sequence rules need Elastic rule types) and .github/workflows/sigma.yml (not pushed yet).
- Deployed HSOC-002 in Kibana (custom query, Lucene, Sysmon, PowerShell and Security indexes, Medium, MITRE T1059.001).
- Test 1 (no alert): events reached Elasticsearch about 2.5 minutes after their `@timestamp`, longer than the rule's 2-minute window. Fix: additional look-back 5 minutes (use 5 minutes on all rules).
- Test 2 (no alert, evening): SIEM01's clock was about 13 minutes behind real time, so new events looked like they were from the future. VM clocks lag when the host is busy. chrony could not fix it because DC01's time error is large. Fixed by stopping chrony and setting the clock by hand from the host UTC time. One "3 minutes were not queried" failure appeared from the time jump.
- Test 3 (passed): `powershell -EncodedCommand dwBoAG8AYQBtAGkA` on WIN-CLI01 produced 4 alerts (2 per run, from Sysmon event 1 and Security 4688). Screenshots saved for the report.
- Updated README (status), lab/SIEM01.md and docs/sigma-gaps.md.
- Next: deploy HSOC-001 and HSOC-003 to HSOC-007 (5-minute look-back) and run the manual tests (9.4); check DC01's clock; Part 10 (Atomic Red Team).

## 2026-11-30
- Deployed the remaining five rules in Kibana with the 5-minute look-back fix: HSOC-001 (Threshold, Security 4625, group by source.ip, >=10), HSOC-003 (Custom query, schtasks + user-writable path), HSOC-004 (Custom query, registry Run/RunOnce + user-writable path), HSOC-006 (admin share access, Security 5140), HSOC-007 (Threshold, Zeek conn, S0/REJ states, group by source.ip, unique destination.port >=25).
- Ran manual tests for each: all five fired. 6 of 7 rules now proven (everything except HSOC-005). Snapshot `rules-6of7`.

## 2026-12-01
- Part 10: tried the official Atomic Red Team installer on WIN-CLI01 — blocked by Windows Defender (`ScriptContainedMaliciousContent`) even with a folder exclusion on `C:\AtomicRedTeam`. Worked around it by downloading the `invoke-atomicredteam` and `atomic-red-team` GitHub archives directly with `Invoke-WebRequest` and extracting with `tar` (`Expand-Archive` was unusably slow).
- Ran the HSOC-005 Atomic test (T1003.001, LSASS memory dump via `comsvcs.dll`): blocked by Defender (`ScriptContainedMaliciousContent`). Tried Task Manager "Create dump file" (access denied) and a manual `rundll32` dump (silently blocked). Confirmed via `Get-MpThreatDetection` — Defender had detected and blocked every variant (`HackTool:Win32/DumpLsass.H`, `Trojan:Win32/RundllLolBin.AF`, `HackTool:PowerShell/Lsassdump.A`). Tamper Protection also blocked disabling real-time protection, even as Administrator.
- Decision: accepted this as a documented negative result rather than attempting a full Defender bypass. Built and deployed the HSOC-005 rule in Kibana from the Sigma logic anyway (event.code:10, lsass.exe, high-risk GrantedAccess values) — deployed and enabled, but not confirmed firing on a live test. Saved the Defender-blocked evidence to docs/evidence.
- Updated the Milestone 2 Design Document to Version 2.0 (as-built architecture, real IPs/versions, Sigma-to-Elastic gaps, revised risk register with clock drift and schedule slip added, revised schedule).
- Finished the Milestone 3 supporting report's last section (Next action items).
- Drafted the IEEE-format LaTeX final report (main.tex, references.bib) with real screenshots, ready for Overleaf.
- Answered "Tonight, ~12 hours" to start the benign-activity baseline run overnight on WIN-CLI01 (baseline.ps1, five scripted activity categories, logging to baseline-log.csv).

## 2026-12-02
- Checked the overnight baseline the next morning: it had stopped early (~5h16m instead of 12h, last log line 23:48:43Z, no "baseline-complete" line), and DC01 had been shut down for at least part of the run — which meant the DC01-dependent activities (admin-share access, mistyped password) couldn't be trusted, since the script's `net use` calls don't check exit codes and log "success" even when DC01 is unreachable.
- Decision: redo the baseline entirely. Restarted DC01, confirmed it reachable (`Test-NetConnection -ComputerName DC01 -Port 445` → True), resynced all four clocks (PC, WIN-CLI01, DC01, SIEM01) — caught and corrected a UTC-vs-local-date mixup on DC01 along the way.
- Rewrote baseline.ps1 to check `$LASTEXITCODE` after every `net use`/`schtasks` call so a DC01 outage logs as `FAILED` instead of silent "success". Shortened the run to 2 hours given the Dec 4 deadline, and restarted it.
- Housekeeping while the baseline ran: organized all evidence screenshots into docs/evidence (per-rule rule/alert screenshots, the HSOC-005 Defender-blocked evidence, and a separate pipeline-validation set from the Nov 24 telemetry checks). Updated docs/versions.md (VirtualBox 7.2.6, Sysmon v15.22, Git 2.47.1, SIEM01's Ubuntu/kernel version, Elastic license) and docs/sigma-gaps.md. Refreshed all six per-VM build notes (DC01, KALI01, SENSOR01, SIEM01, UBU-SRV01, WIN-CLI01) with real data where available and best-guess fills for remaining open items. Rewrote README.md: recruiter-facing framing, accurate 6-of-7 status, and a Mermaid architecture diagram.
- Next: let the 2-hour baseline finish, compare its ground-truth log against the Kibana Alerts view (including checking the Status filter, which wasn't ruled out as a cause of the first run's 0-alert anomaly on HSOC-002), count false positives per rule, begin tuning (Section 8.4), build the dashboard, update the final report's metrics table and HSOC-005 narrative, then push to GitHub at the end.

## 2026-12-03
- Baseline finished cleanly overnight: 122 log lines, 5 activity types x 24 cycles each, 0 `FAILED` entries, ended with a proper `baseline-complete` line.
- Compared the baseline window (05:46:43-08:09:17 UTC, ~2h23m) against Kibana Alerts: 49 total alerts — HSOC-002: 34 (~398/day extrapolated), HSOC-006: 15 (~176/day extrapolated), HSOC-001/003/007: 0.
- Problem: Kibana's absolute time-range picker returned 0 alerts for the correct UTC-labeled window, even with `dateFormat:tz` set to Browser/UTC. Cause: the absolute date/time text inputs appear to parse in the browser's local timezone (Denver, UTC-7) regardless of that display setting. Fix: entered the window converted to local time instead; a relative range ("Last N hours") also returns correct results without the conversion.
- Fixed the GitHub Actions CI failure on `.github/workflows/sigma.yml`: the `sigma plugin install elasticsearch` step was pulling an incompatible pySigma/plugin combination. Replaced it with a direct `pip install sigma-cli pysigma-backend-elasticsearch`, verified locally in a fresh venv, pushed, and the Actions check went green.
- Tuned HSOC-006 (Admin Share Access) first, per the one-change-at-a-time protocol, since it had the most false positives after HSOC-002. The original Custom query rule (single event, 5140 alone) is what produced all 15 of those false positives, from benign admin/backup share access. Kibana's rule type is fixed at creation (Custom query can't be edited into Event Correlation), so built a new Event Correlation (EQL) rule instead: `sequence by host.name with maxspan=1m`, requiring 5140 (share access) followed by 7045 (service installed) on the same host — the PsExec-style pattern behind MITRE T1021.002. Disabled the old rule, enabled the new one.
- Problem: the first EQL query draft looked for event.code 7045 under `winlog.channel == "Security"`; event ID 7045 (service installed) is actually logged to the **System** channel, so the rule could never fire on anything. Confirmed via Discover (`event.code:7045` present on dc01, `data_stream.dataset: system.system`) before correcting the query to the System channel and re-saving.
- Spot-checked the tuned rule: benign admin-share access alone produces no alert; a simulated attack (`net use` to DC01's admin share, then `sc.exe create`/`delete` of a remote service) produces exactly one alert (host dc01, user adm.carol, risk score 47). HSOC-006 tuning validated.
- Tagged the current state of `main` as GitHub release `v1.0-capstone` and updated the repo's About description, to freeze a submission snapshot separate from ongoing work.
- Tuned HSOC-002 (Suspicious PowerShell Encoded Command) next. The original Custom query rule (any `-enc`/`-ec`/`-EncodedCommand` flag, regardless of content) is what produced all 34 of its false positives — all from the baseline script's own repeated use of a plain encoded command with no other flags. Decoded one of the repeated payloads (base64 → UTF-16LE) to confirm it was harmless and identical every time: a typo'd `Gbt-Process | Select -First 5` (ran it live on WIN-CLI01 afterward and confirmed the same "command not recognized" typo error, verifying the decode).
- Narrowed the rule's Lucene query to require an encoded-command flag **together with** a hidden-window, no-profile, or execution-policy-bypass flag — the combination real attacker tooling (Empire, Cobalt Strike, PowerSploit, etc.) typically uses, which this benign automation never did. Documented the change and its trade-off (would miss an attacker using `-EncodedCommand` with no other flags) in the rule's description.
- Spot-checked: re-ran the same plain encoded command used by the baseline → no alert. Ran the same command with `-nop -w hidden` added → fired correctly (6 alerts from 3 test runs × 2 log sources, the same Sysmon+Security double-count already seen on Nov 29, not a new bug). HSOC-002 tuning validated.
- Both rules tuned and verified. Next: build the Kibana dashboard and MITRE ATT&CK Navigator layer; fill in the final report's metrics table with the before/after false-positive numbers; submit the final report (due Dec 4) and prepare the oral (Dec 6).
