# SENSOR01 build notes

**Date built:** 2026-11-26 (Zeek running and shipping logs 2026-11-27)
**Time spent:** 8 hours
**Snapshots taken:** sensor-clean (taken after Zeek, the agent and time sync worked)

## 1. Purpose
SENSOR01 is the network sensor. It listens on the Corp-LAN switch network without an IP address and runs Zeek, which turns the traffic it sees into logs (connections, DNS, notices, SMB). The Elastic Agent on SENSOR01 sends those logs to SIEM01. These logs are the data for the network rules (HSOC-006 SMB and HSOC-007 network scan).

## 2. VM settings
| Setting | Value |
| --- | --- |
| OS / version | Ubuntu Server 24.04.5 LTS, kernel 6.8.0-151-generic |
| Hostname / admin user | `sensor01` / `socadmin` |
| RAM / CPUs / Disk | 2048 MB / 2 / 25 GB |
| Adapter 1 | Internal network `corplan`, **Promiscuous Mode: Allow All**, no IP. This is the listening adapter (`enp0s3`) |
| Adapter 2 | Host-only (Mgmt-Net), 10.10.20.41 (`enp0s8`). Cable Connected must stay on |
| Adapter 3 | NAT, temporary for installs (`enp0s9`). Cable Connected is off when not needed |
| Software | Zeek 9.0.1 in `/opt/zeek`, Elastic Agent 9.5.6, chrony 4.5 |

## 3. Network
| Interface | Network | IP |
| --- | --- | --- |
| `enp0s3` | corplan (listening only) | none |
| `enp0s8` | Mgmt-Net | 10.10.20.41/24 |
| `enp0s9` | NAT | DHCP, temporary |

SSH from the host: `ssh socadmin@10.10.20.41`.

## 4. Commands run
```
# netplan (/etc/netplan/50-cloud-init.yaml)
#   enp0s3: dhcp4 false, dhcp6 false, optional true   (listening, no IP)
#   enp0s8: addresses [10.10.20.41/24]
#   enp0s9: dhcp4 true, optional true                 (temporary NAT)
sudo netplan apply
ip -br a

# Zeek 9.0.1 installed (Postfix prompt: Local only, mail name sensor01)
echo 'export PATH=/opt/zeek/bin:$PATH' >> ~/.bashrc
zeek --version

# 8.3 Zeek configuration
sudo sed -i 's/^interface=.*/interface=enp0s3/' /opt/zeek/etc/node.cfg
echo -e '10.10.10.0/24\tCorp-LAN' | sudo tee -a /opt/zeek/etc/networks.cfg
echo 'redef ignore_checksums = T;' | sudo tee -a /opt/zeek/share/zeek/site/local.zeek
echo 'redef LogAscii::use_json = T;' | sudo tee -a /opt/zeek/share/zeek/site/local.zeek
sudo /opt/zeek/bin/zeekctl deploy
sudo /opt/zeek/bin/zeekctl status
(sudo crontab -l 2>/dev/null; echo '*/5 * * * * /opt/zeek/bin/zeekctl cron') | sudo crontab -

# Traffic test: on KALI01 (nmap -p 1-200 10.10.10.10), then on SENSOR01
sudo tail -n 5 /opt/zeek/logs/current/conn.log
sudo grep -c '10.10.10.50' /opt/zeek/logs/current/conn.log

# 8.4 Elastic Agent (Linux x86_64 build copied with scp from the host), network-sensor policy
tar xzf elastic-agent-9.5.6-linux-x86_64.tar.gz
cd elastic-agent-9.5.6-linux-x86_64
sudo ./elastic-agent install --url=https://10.10.20.10:8220 --enrollment-token=<token> --insecure

# 8.5 Time sync from DC01
sudo apt-get install -y chrony
sudo sed -i 's/^pool /#pool /' /etc/chrony/chrony.conf
printf 'server 10.10.20.11 iburst\nmaxdistance 16\n' | sudo tee -a /etc/chrony/chrony.conf
sudo systemctl restart chrony
sudo chronyc makestep
chronyc sources
```
The enrollment token comes from Fleet, Enrollment tokens (eye icon on the `network-sensor` row). It is a secret, so it is not recorded here.

### Fleet: policy `network-sensor`
| Integration | Version | Settings |
| --- | --- | --- |
| System (`system-4`) | 3.5.0 | defaults |
| Zeek Logs (`zeek-1`) | 5.0.2 | Base path `/opt/zeek/logs/current`. Only conn, dns, notice, smb_mapping and smb_files are on |

Search used in Discover: `data_stream.dataset : "zeek.connection" and not error.message : *`

Config copies are saved in `lab/sensor01/`: `node.cfg`, `networks.cfg`, `local.zeek`, `chrony.conf`.

## 5. Checks
| Check | Where | Result |
| --- | --- | --- |
| Zeek version | `zeek --version` on SENSOR01 | Pass: 9.0.1 |
| Zeek running | `zeekctl status` | Pass: running |
| Zeek sees Corp-LAN traffic | `conn.log` after `nmap -p 1-200 10.10.10.10` from KALI01 | Pass: 805 lines with 10.10.10.50 |
| Logs are JSON | `tail` of `conn.log` | Pass: lines start with `{"ts":` |
| Agent enrolled | Fleet, Agents | Pass: sensor01 enrolled, status Healthy |
| Logs in Kibana | Discover, `zeek.connection` without errors | Pass: 401 documents from the second scan (2026-11-27 23:50) |
| Time sync | `chronyc sources` | Pass: `^*` on 10.10.20.11 on SENSOR01 and SIEM01 (when DC01 is off it shows `^?`, which is expected) |
| NAT cable off | VirtualBox, Adapter 3 | Pass: Cable Connected unticked |
| Snapshot | VirtualBox | Pass: sensor-clean taken |

## 6. Problems and fixes
| Problem | Cause | Fix |
| --- | --- | --- |
| I could not copy and paste into the SENSOR01 console | The VirtualBox console does not take pasted text | Worked over SSH from the host instead |
| Postfix prompt during the Zeek install | Zeek recommends a mail package | Chose "Local only", mail name `sensor01` |
| I ran `do-release-upgrade` by mistake | Followed a login banner hint | Nothing changed (harmless) |
| `tail: cannot open conn.log: Permission denied` | Zeek runs as root and the logs are root-only | Used `sudo tail` |
| Kibana showed only error documents: `Processor 'json' ... Unrecognized token` | Zeek wrote tab-separated text and the Elastic Zeek integration expects JSON | Added `redef LogAscii::use_json = T;` to `local.zeek` and ran `zeekctl deploy`. New logs are JSON. The first scan's events were lost (only errors) |
| In the Zeek integration one switch was labelled "Zeek conn.log" but its filename was `ntp.log` | Label error in the integration page | Turned it off, and kept the real `conn.log` on |
| SSH to 10.10.20.41 timed out, `enp0s8` was DOWN | I had unticked the cable on the wrong adapter (Adapter 2, the Mgmt adapter, instead of Adapter 3, the NAT) | Ticked Cable Connected on Adapter 2 and unticked it on Adapter 3 |
| I ran the Zeek commands on KALI01 | Wrong terminal | `exit`, then ran them on SENSOR01 (prompt must say `socadmin@sensor01`) |
| chrony showed `^?` and "Not synchronised" | DC01 reports a large time uncertainty (about 10 s) and chrony rejects sources above 3 s | Added `maxdistance 16` and ran `sudo chronyc makestep`. SENSOR01's clock was about 78 s off before the fix |
| `apt-get install chrony` on SIEM01: "Temporary failure resolving" | SIEM01's NAT cable was off | Connected the NAT cable, installed, switched it off again |

## 7. Notes for the report
- SENSOR01's listening adapter has no IP address, so the sensor cannot be reached or attacked from Corp-LAN. It only observes.
- The listening adapter needs Promiscuous Mode **Allow All**, or Zeek sees only its own traffic.
- Zeek must write JSON for the Elastic integration. With the default text format every document fails in the ingest pipeline.
- Only five Zeek log types are collected (conn, dns, notice, smb_mapping, smb_files) to keep data small and match the network rules.
- Time sync matters for the detection timelines. The lab time source is DC01 (a VM), so the clock error stays large (`maxdistance 16`). This is a limitation.
- SIEM01 had about 0.8 to 1.3 GiB of memory available with everything running. Run only the VMs the current step needs.
- Do not commit the agent enrollment token. The config copies in `lab/sensor01/` contain no secrets.