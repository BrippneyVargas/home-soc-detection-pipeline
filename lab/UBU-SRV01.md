# UBU-SRV01 build notes

**Date built:** 2026-11-17
**Time spent:** 3 hours
**Snapshots taken:** ubu-clean (taken after the 6.3 connection tests), logging-on (taken after the Elastic Agent was verified)

## 1. Purpose
UBU-SRV01 is the Linux server (SSH and a web page) that gets attacked. It has a deliberately weak practice login (`labuser`) for the Hydra password-guessing test. Since Part 7 it also runs the Elastic Agent (policy `linux-endpoints`), so its auth log, syslog and auditd events go to SIEM01.

## 2. VM settings
| Setting | Value |
| --- | --- |
| OS / version | Ubuntu Server 24.04.5 LTS (kernel 6.8.0-149-generic) |
| Hostname / admin user | `ubu-srv01` / `socadmin` |
| RAM | 2048 MB |
| CPUs | 1 |
| Disk | 30 GB, dynamically allocated. One ext4 partition for `/` on the whole disk, no LVM, no disk encryption |
| Adapter 1 | Internal Network `corplan`, MAC 08:00:27:4F:6F:3F |
| Adapter 2 | Host-only (Mgmt-Net), MAC 08:00:27:08:DE:CF |
| Adapter 3 | NAT, MAC 08:00:27:73:F4:BC. Temporary: Cable Connected unticked after the updates |
| Other | Unattended install off. OpenSSH server installed. Ubuntu Pro skipped. No featured snaps. Mirror `http://us.archive.ubuntu.com/ubuntu/` |
| Temporary NAT port forward | TCP, host port 2222 to guest port 22, so SSH works from the host before the Host-only address was set. Deleted after the NAT adapter was switched off |

## 3. Network
| Interface | Network | IP |
| --- | --- | --- |
| `enp0s3` (MAC 08:00:27:4f:6f:3f) | Corp-LAN | 10.10.10.30/24 |
| `enp0s8` (MAC 08:00:27:08:de:cf) | Mgmt-Net | 10.10.20.31/24 |
| `enp0s9` (MAC 08:00:27:73:f4:bc) | NAT | DHCP (10.0.4.15), temporary, off after install |

The lab networks have no DHCP server, so `enp0s3` and `enp0s8` are set by hand. The interface names were matched to the VirtualBox adapters by MAC address.

## 4. Commands run
```
# 6.1 Network (/etc/netplan/50-cloud-init.yaml)
network:
  version: 2
  ethernets:
    enp0s3:
      addresses: [10.10.10.30/24]
    enp0s8:
      addresses: [10.10.20.31/24]
    enp0s9:
      dhcp4: true
      optional: true

sudo chmod 600 /etc/netplan/50-cloud-init.yaml
sudo netplan apply
sleep 5
ip -br a

# Update, UTC time, web server and time client
sudo apt update && sudo apt -y upgrade
sudo timedatectl set-timezone UTC
sudo apt install -y apache2 chrony

# Point the clock at DC01
sudo sed -i 's/^pool /#pool /' /etc/chrony/chrony.conf
echo "server 10.10.10.10 iburst" | sudo tee -a /etc/chrony/chrony.conf
echo "maxdistance 16.0" | sudo tee -a /etc/chrony/chrony.conf
sudo systemctl restart chrony
sudo chronyc makestep
chronyc sources

# Practice login for the Hydra test (the weak password is not recorded in these notes)
sudo adduser labuser

# 7.4 Linux auditing: auditd is NOT installed here. The audit rules live in the Elastic "Auditd Manager"
# integration in Fleet (policy linux-endpoints), so they do not conflict with the package.

# 7.6 Elastic Agent 9.5.6 (Linux x86_64), policy linux-endpoints, Fleet Server https://10.10.20.10:8220
# The package was copied from the host with scp (the VM has no internet after the NAT adapter was switched off):
#   (on the host, PowerShell)  scp <path>\elastic-agent-9.5.6-linux-x86_64.tar.gz socadmin@10.10.20.31:~/
# On UBU-SRV01 over SSH. The enrollment token is a secret and is not recorded here.
tar xzvf elastic-agent-9.5.6-linux-x86_64.tar.gz
cd elastic-agent-9.5.6-linux-x86_64
T='<token from Fleet, Enrollment tokens, linux-endpoints>'
echo ${#T}                      # 60, a quick check that the token pasted correctly
sudo ./elastic-agent install --url=https://10.10.20.10:8220 --enrollment-token="$T" --insecure

# 7.7 Test events for the auditd check
ls
sudo whoami
```

## 5. Checks
| Check | Command | Result |
| --- | --- | --- |
| Hostname | `hostname` | Pass: ubu-srv01 |
| IP addresses | `ip -br a` | Pass: enp0s3 10.10.10.30/24, enp0s8 10.10.20.31/24, enp0s9 10.0.4.15/24 |
| SSH | `systemctl status ssh.socket` | Pass: active (listening) on port 22 |
| Time sync | `chronyc sources` | Pass: `^* 10.10.10.10`, offset under 1 second (2026-11-17) |
| Web server | `systemctl status apache2` | Pass: active (running), log showed "Started The Apache HTTP Server" |
| Practice login | `sudo adduser labuser` | Pass: created |
| SSH from the host | `ssh socadmin@10.10.20.31` | Pass: `scp` from the host's PowerShell to 10.10.20.31 worked on 2026-11-24 |
| Connection tests | Section 6.3 of the guide | Pass: ports 22 (ssh) and 80 (http) open from KALI01's nmap scan |
| Elastic Agent | Fleet, Agents | Pass: ubu-srv01 Healthy, policy linux-endpoints, version 9.5.6 (2026-11-24) |
| Auditd events in Kibana | Discover, `data_stream.dataset : "auditd_manager.auditd" and host.name : "ubu-srv01"` after `ls` and `sudo whoami` | Pass: 130 documents in 15 minutes |
| All hosts report | Discover, top values of `host.name` over the last hour | Pass: kali, dc01, win-cli01, siem01 and ubu-srv01 all listed (M3 acceptance check) |

## 6. Problems and fixes
| Error text | Cause | Fix |
| --- | --- | --- |
| Installer network screen: `enp0s3` and `enp0s8` "disabled, autoconfig failed" | The corplan and Mgmt-Net networks have no DHCP server | Expected. Set the static addresses in netplan after the install |
| Copy and paste did not work in the VM console | The text console has no clipboard | Added a NAT port forward (host 2222 to guest 22) and connected with `ssh -p 2222 socadmin@127.0.0.1` from PowerShell |
| `ssh -p 2222 socadmin@127.0.0.1` gave `Connection refused` | The command was run inside the VM, where 127.0.0.1 is the VM itself | Ran it from PowerShell on the host instead |
| `ssh.service` showed `inactive (dead)` | Ubuntu 24.04 starts SSH through `ssh.socket` on the first connection | Checked `systemctl status ssh.socket`: active (listening), no change needed |
| `[FAILED] Failed unmounting cdrom.mount - /cdrom` at the end of the install | The ISO was still attached | Harmless, pressed Enter |
| After `netplan apply`, `ip a` showed no 10.10.x.x addresses | The output was read before the interfaces finished coming up (the file itself was correct) | Ran `sudo netplan apply`, waited 5 seconds and checked with `ip -br a`: all three addresses present |
| `chronyc sources` showed `^?` with `+/- 10.1s` | Windows reports a 10-second error margin, above chrony's default `maxdistance` of 3 seconds, so chrony ignored DC01 | Added `maxdistance 16.0` to `/etc/chrony/chrony.conf` and restarted chrony: `^*` |
| `chronyc` offset of about -380 s against DC01 | DC01's clock was about 6 minutes ahead (its time source is a free-running system clock) | Restarting VBoxService did not help. Set DC01's time by hand with `Set-Date`, using `date -u` on UBU-SRV01 as the reference |
| `Get-Date : Missing an argument for parameter 'UFormat'` | `date -u` was typed in DC01's PowerShell, which is a Linux command | Ran `date -u` on UBU-SRV01 instead |
| Fleet "Add agent" panel showed Windows commands that download the agent from the internet | The Add agent page assumes internet access, which the lab VMs do not have | Used the agent package already downloaded to the host, copied with `scp`, and took the enrollment token from Fleet, Enrollment tokens |
| `ssh socadmin@10.10.20.31` from the host: `Connection timed out` | Nothing answered at 10.10.20.31. Most likely the VM was shut down while freeing memory (not confirmed) | Checked that UBU-SRV01 was running in VirtualBox and used its console window for the test commands |
| Discover showed a yellow "Problem with 1 cluster" banner, Inspector said "Request timed out before completion" (15 of 15 shards successful) | SIEM01 was slow while the host was busy | Used a short time range and pressed Refresh. The data was fine |

## 7. Notes for the report
- `labuser` has a deliberately weak password that is in the Hydra test list. This is acceptable only because the VM is isolated.
- All lab machines use UTC and follow DC01's clock. DC01 has no outside time source and only follows the VirtualBox host, which corrects it only when the drift is large, so DC01 can drift. Check its clock before the baseline and the attack runs.
- Chrony needed `maxdistance 16.0` because the Windows time service reports a large root dispersion.
- Disk encryption was left off to avoid a passphrase at every boot in the lab.
- Linux auditing uses the Elastic Auditd Manager integration, not the `auditd` package, because the two compete for the same kernel feature. The rules log every program run (`execve`, key `exec`) and any change to `/etc/passwd` and `/etc/shadow` (key `identity`).
- The agent enrolls with `--insecure` (the Fleet Server certificate is self-signed). This is accepted in the isolated lab and is stated as a limitation in the report.
- The `linux-endpoints` policy is shared with KALI01, so Kali's audit events are noisy (about half of all events in the first hour). This may need tuning in Part 11.