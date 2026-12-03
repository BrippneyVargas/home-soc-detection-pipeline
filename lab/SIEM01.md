# SIEM01 build notes

**Date built:** 2026-11-13
**Time spent:** 6 hours
**Snapshots taken:** siem01-clean (after Fleet Server was Healthy and the output address was fixed), siem01-final (2026-11-28, after Part 8), fleet-policies (taken after the three agent policies were created), logging-on (taken after all agents were verified)

## 1. Purpose
SIEM01 is the log server. Elasticsearch stores the logs, Kibana is the web page I search and build rules in, and Fleet Server hands out agent settings and receives data from the Elastic Agents on the other VMs. Since Part 7 it receives logs from DC01, WIN-CLI01, UBU-SRV01 and KALI01 (and from its own agent).

## 2. VM settings
| Setting | Value |
| --- | --- |
| OS / version | Ubuntu Server 24.04.5 LTS (noble) |
| Hostname / admin user | `siem01` / `socadmin` |
| RAM / CPUs / Disk | 7.8 GiB RAM and 4 GiB swap (from `free -h`). 4 CPUs, 40 GB disk (`nproc`, `df -h`) |
| Adapter 1 | Host-only (Mgmt-Net), IP 10.10.20.10 (host computer is 10.10.20.1) |
| Adapter 2 | NAT, temporary for installs and for downloading Fleet integrations. Cable Connected is off when not needed (switched off again on 2026-11-24, confirmed still off) |
| Software | Elasticsearch, Kibana, Fleet Server and Elastic Agent, all 9.5.6 |
| License | Basic (no trial started) |

## 3. Network
| Interface | Network | IP |
| --- | --- | --- |
| Mgmt adapter | Mgmt-Net | 10.10.20.10/24 |
| NAT adapter | NAT | DHCP, temporary |

Web page: `http://10.10.20.10:5601` from the host browser. Elasticsearch: `https://10.10.20.10:9200`. Fleet Server: `https://10.10.20.10:8220`. SSH from the host: `ssh socadmin@10.10.20.10`.

## 4. Commands run
```
# 3.5 Elasticsearch: reset the elastic password (start Elasticsearch first)
sudo systemctl start elasticsearch
sudo /usr/share/elasticsearch/bin/elasticsearch-reset-password -u elastic

# 3.6 Kibana
sudo apt-get install -y kibana
sudo /usr/share/elasticsearch/bin/elasticsearch-create-enrollment-token -s kibana
sudo /usr/share/kibana/bin/kibana-setup --enrollment-token <token>
sudo /usr/share/kibana/bin/kibana-encryption-keys generate
# the three key lines were appended to /etc/kibana/kibana.yml
# in /etc/kibana/kibana.yml: server.host: "10.10.20.10"  (one line only, no duplicates)
sudo systemctl enable --now kibana

# 3.7 Fleet Server (Quick start, name siem01, URL https://10.10.20.10:8220)
# install commands copied from Kibana, Linux x86_64 build (the arm64 build fails with "not found")

# Certificate fingerprint for the output setting
sudo openssl x509 -fingerprint -sha256 -noout -in /etc/elasticsearch/certs/http_ca.crt | cut -d= -f2 | tr -d ':'

# The default Fleet output was locked ("managed outside of Fleet"), so the address was
# changed in kibana.yml instead of the Fleet page: elasticsearch.hosts and the
# xpack.fleet.outputs host were both set to https://10.10.20.10:9200, then:
sudo systemctl restart kibana

# Starting the stack after the VM was off (Kibana takes 3 to 5 minutes to answer)
sudo systemctl start elasticsearch
sleep 30
sudo systemctl start kibana
sudo ss -tlnp | grep -E '5601|9200'
free -h
```

### 7.5 Agent policies (made in Kibana: Fleet, Agent policies, Create agent policy)
| Policy | Integrations | Used by |
| --- | --- | --- |
| `windows-endpoints` | System (`system-2`), Windows v3.13.1 (`windows-1`) with Sysmon Operational and PowerShell Operational on | DC01, WIN-CLI01 |
| `linux-endpoints` | System (`system-3`), Auditd Manager v1.21.1 (`auditd_manager-1`) | UBU-SRV01, KALI01 |
| `network-sensor` | System | SENSOR01 (Zeek is added in Part 8) |

Audit rules in the Auditd Manager integration:
```
-a always,exit -F arch=b64 -S execve -k exec
-a always,exit -F arch=b32 -S execve -k exec
-w /etc/passwd -p wa -k identity
-w /etc/shadow -p wa -k identity
```
The Windows and Auditd Manager integrations had to be installed from the Integrations page first, which needs internet, so SIEM01's NAT cable was connected for that step and switched off afterwards.

### 7.6 Agents
Agents are installed with `elastic-agent install --url=https://10.10.20.10:8220 --enrollment-token=<token> --insecure`. The token comes from Fleet, Enrollment tokens (eye icon on the policy's row) and is a secret, so it is not recorded here. Agent package 9.5.6 for Windows and Linux x86_64 was copied from the host (shared folder or `scp`).

### Part 9: detection rule HSOC-002 (made in Kibana: Security, Rules, Detection rules (SIEM), Create new rule, Custom query)
| Setting | Value |
| --- | --- |
| Name | HSOC-002 Suspicious PowerShell Encoded Command |
| Index patterns | `logs-windows.sysmon_operational-*`, `logs-windows.powershell_operational-*`, `logs-system.security-*` |
| Query language | Lucene |
| Query | converted from `rules/sigma/hsoc-002-powershell-encoded.yml` with `sigma convert -t lucene -p ecs_windows` (saved in `rules/elastic/hsoc-002.txt`) |
| Severity / tags | Medium, `HSOC-002` and `T1059.001` |
| MITRE | Execution, T1059, T1059.001 |
| Schedule | every 1 minute, additional look-back **5 minutes** (first version had 1 minute and missed events) |

Manual test (on WIN-CLI01 as `.\localadmin`): `powershell -EncodedCommand dwBoAG8AYQBtAGkA`. Result: 2 alerts per run (the Sysmon event 1 and the Security 4688 event).

Time on SIEM01: chrony is stopped and the clock is set by hand when it drifts: `sudo systemctl stop chrony`, then `sudo date -u -s "YYYY-MM-DD HH:MM:SS"` with the UTC time from the host (`(Get-Date).ToUniversalTime()`).

### 7.7 Searches used in Discover (data view `logs-*`, time range last 15 minutes)
```
host.name : *                                            (top values of host.name)
data_stream.dataset : "windows.sysmon_operational" and host.name : "win-cli01"
data_stream.dataset : "windows.sysmon_operational" and process.name : *otepad*
data_stream.dataset : "windows.powershell_operational"
event.code : "4624" and host.name : "win-cli01"
event.code : "4625"
data_stream.dataset : "auditd_manager.auditd" and host.name : "ubu-srv01"
```
No passwords or tokens are recorded here. The elastic password and `kibana.yml` stay out of the repo.

## 5. Checks
| Check | Where | Result |
| --- | --- | --- |
| Elasticsearch answers | `curl` to port 9200 and `ss` on SIEM01 | Pass: version 9.5.6, port 9200 listening |
| Kibana opens | `http://10.10.20.10:5601` from the host | Pass |
| License | Stack Management, License Management | Pass: Basic |
| Fleet Server | Fleet, Agents | Pass: `siem01` Healthy |
| Output address | Fleet, Settings, Outputs | Pass: `https://10.10.20.10:9200` |
| Fleet Server host | Fleet, Settings | Pass: `https://10.10.20.10:8220` |
| Snapshot | VirtualBox | Pass: siem01-clean |
| Agent policies | Fleet, Agent policies | Pass (2026-11-23/24): windows-endpoints 2 integrations, linux-endpoints 2, network-sensor 1 (System) |
| All agents Healthy | Fleet, Agents | Pass: 4 agents Healthy on 2026-11-24 (siem01, DC01, WIN-CLI01, ubu-srv01), then kali enrolled — all 5 show Healthy |
| Hosts report (M3 acceptance check) | Discover, top values of `host.name` over the last hour | Pass: kali 48.5%, dc01 17.3%, win-cli01 17.2%, siem01 10.3%, ubu-srv01 6.7% (2026-11-24). Screenshot saved for the report |
| Sysmon | `windows.sysmon_operational` for win-cli01 | Pass: 842 documents in 15 minutes |
| PowerShell logging | `windows.powershell_operational` after `Get-Date` | Pass: 8 documents |
| Failed logons | `event.code : "4625"` | Pass: 3 events from wrong-password attempts |
| Successful logons | `event.code : "4624"` on win-cli01 | Pass: 18 events |
| Linux auditing | `auditd_manager.auditd` for ubu-srv01 after `ls` and `sudo whoami` | Pass: 130 documents |
| Zeek logs | `zeek.connection` without errors | Pass: 401 documents from sensor01 (2026-11-27) |
| Time sync | `chronyc sources` | Pass after Part 8 (`^*` on 10.10.20.11). Later the clock drifted (see Problems) |
| HSOC-002 fires | rule Alerts tab after the encoded-command test | Pass on 2026-11-29: 4 alerts from two test runs (19:30 and 19:32 local time) |

## 6. Problems and fixes
| Problem | Cause | Fix |
| --- | --- | --- |
| `reset-password` said "Failed to determine health of cluster" (exit code 69) | Elasticsearch was not running | Start Elasticsearch first, then reset |
| Kibana Fleet error "Agent binary source needs encrypted saved object api key" and a YAML "duplicate key" error | `server.host` appeared twice in `kibana.yml`, and the encryption keys were missing | Removed the duplicate, generated new keys, appended them, restarted Kibana |
| Fleet Server install failed with "not found" on the binary | Downloaded the arm64 build | Used the Linux x86_64 build |
| Default Fleet output could not be edited | It was managed outside Fleet | Set the output host in `kibana.yml` and restarted Kibana |
| No connection to SIEM01 after the netplan change | Adapter cable was disconnected, then a timing delay | Checked the adapter was Host-only with cable connected, re-ran `netplan apply` and `ip -br a` |
| Browser: "This site can't be reached... took too long to respond" for `10.10.20.10:5601` | SIEM01 was not running | Started SIEM01 in VirtualBox |
| Browser: "refused to connect" right after the VM started | Elasticsearch and Kibana were still starting (the console showed the services restarting after an apt auto-upgrade) | Waited 3 to 5 minutes, then reloaded. Checked `systemctl status` and `ss -tlnp` if it persisted |
| Add integration panel: "Windows doesn't match any options" | The Windows integration was not installed in Kibana, and installing it downloads the package, which needs internet | Connected SIEM01's NAT cable, installed Windows and Auditd Manager from Management, Integrations, then switched the NAT cable off again |
| Fleet "Add agent" panel showed commands that download the agent from the internet | The panel assumes internet access, which the lab VMs do not have | Used the agent packages already on the host and took the enrollment token from Fleet, Enrollment tokens |
| `ssh: connect to host ... port 22: Connection timed out` | The target VM was off | Started the VM in VirtualBox and tried again |
| `socadmin@10.10.20.10 : The term ... is not recognized` in PowerShell | The word `ssh` was left out of the command | Typed `ssh socadmin@10.10.20.10` |
| Discover: "No results" for `process.name : "notepad.exe"` | The Sysmon process name is `Notepad.exe` (capital N) and KQL matches the exact case | Searched with `process.name : *otepad*` |
| Discover: yellow banner "Problem with 1 cluster", Inspector said "Request timed out before completion" (15 of 15 shards successful) | SIEM01 was slow while the host computer was busy running several VMs | Used a short time range, pressed Refresh, and shut down Kali to free memory. The data was fine |
| HSOC-002 did not fire on the first test | Events reached Elasticsearch about 2.5 minutes after their `@timestamp`, longer than the rule's 2-minute search window (1 minute interval plus 1 minute look-back) | Raised the additional look-back to 5 minutes. Use 5 minutes on all rules |
| HSOC-002 still did not fire the next day | SIEM01's clock was about 13 minutes behind real time (`date -u` against the host). The rule uses SIEM01's time as "now", so new events looked like they were from the future. VM clocks lag when the host is overloaded. chrony could not fix it because DC01 reports a large time error (`^~`, about 6 minutes off) | Stopped chrony and set the clock by hand from the host UTC time. The rule showed one "Rule failure: 3 minutes were not queried" message from the time jump and then ran normally |
| Rule page: "Notifications snoozing" and Gaps listed as "Rule did not run" | I clicked the bell icon by accident (it only mutes notifications), and the lab was off for hours | Ignored. Gaps from lab downtime are normal and are not filled |
| Discover: filter did not apply, thousands of documents | The search box was scrolled out of view, so I was reading old results | Opened Discover with the query in the link, then checked the count |
| WIN-CLI01 was missing from the `host.name` top values in the first check | Nothing from it landed in the 15-minute window | Set the time range to the last hour: all five hosts listed |

## 7. Notes for the report
- Agents enroll with `--insecure` (the Fleet Server certificate is self-signed). Accepted in the isolated lab and stated as a limitation.
- The Elastic stack is on the Basic license on purpose. A trial that expires could break features during the project.
- Kali produces about half of the events because Auditd Manager logs every program run and Kali is busy. If it gets in the way, Kali can be moved to a policy with only System. This is a tuning topic for Part 11.
- SIEM01 needs several minutes to answer after it starts, so start it first and the other VMs after it. With five VMs running at once the host computer slows down, so shut down the VMs that are not needed for the current step.
- Windows and Auditd Manager integrations are installed once from the internet (NAT cable on), and after that the agents work without internet.
- VM clocks drift when the host is busy. Check `date -u` on SIEM01 against the host before every test session, because detection rules use the SIEM01 clock.
- Fleet policy YAMLs are exported into `lab/fleet/` with any `api_key` or token lines removed before committing.