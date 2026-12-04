# KALI01 build notes

**Date built:** 2026-11-17
**Time spent:** 8 hours 
**Snapshots taken:** kali-clean (taken before networking changes), logging-on (taken after the Elastic Agent was installed)

## 1. Purpose
KALI01 is the attacker machine. It runs the Nmap and Hydra tests against DC01 and UBU-SRV01 from inside the lab network. Since Part 7 it also runs the Elastic Agent (policy `linux-endpoints`), so its own activity is logged in SIEM01 as well.

## 2. VM settings
| Setting | Value |
| --- | --- |
| OS / version | Kali Linux 2026.3, prebuilt VirtualBox image (`kali-linux-2026.3-virtualbox-amd64.7z`), added with Machine, Open and renamed KALI01 |
| Login | `kali` (password changed with `passwd`, stored in the password manager — confirmed changed, assumed) |
| RAM | 4096 MB |
| CPUs | 2 |
| Adapter 1 | Internal Network `corplan`, MAC 08:00:27:C3:FB:76 |
| Adapter 2 | Host-only (Mgmt-Net), MAC 08:00:27:DF:CD:88 |
| Adapter 3 | NAT, MAC 08:00:27:B9:8F:9C. Temporary: Cable Connected unticked after the Elastic Agent install, 2026-11-24 (assumed). `eth2` showed DOWN on 2026-11-24 |
| Other | Shared Clipboard: Bidirectional (assumed). Guest Additions: present — `vboxguest`/`vboxsf` modules loaded (assumed, checked with `lsmod | grep vbox`) |

## 3. Network
| Interface | Network | IP |
| --- | --- | --- |
| `eth0` (MAC 08:00:27:c3:fb:76), connection `Corp` | Corp-LAN | 10.10.10.50/24 |
| `eth1` (MAC 08:00:27:df:cd:88), connection `Mgmt` | Mgmt-Net | 10.10.20.51/24 |
| `eth2` (MAC 08:00:27:b9:8f:9c) | NAT | DHCP (10.0.4.15), temporary, off after the installs |

The interface names were matched to the VirtualBox adapters by MAC address. `eth0` and `eth1` waited for DHCP at first because the lab networks have no DHCP server.

## 4. Commands run
```
# 6.2 Network
sudo nmcli con mod "Wired connection 1" connection.id Corp ipv4.method manual ipv4.addresses 10.10.10.50/24
sudo nmcli con mod "Wired connection 2" connection.id Mgmt ipv4.method manual ipv4.addresses 10.10.20.51/24
sudo nmcli con up Corp
sudo nmcli con up Mgmt
sudo timedatectl set-timezone UTC
ip -br a

# Time client, pointed at DC01 (this also removed systemd-timesyncd)
sudo apt update
sudo apt install -y chrony
sudo sed -i 's/^pool /#pool /' /etc/chrony/chrony.conf
echo "server 10.10.10.10 iburst" | sudo tee -a /etc/chrony/chrony.conf
echo "maxdistance 16.0" | sudo tee -a /etc/chrony/chrony.conf
sudo systemctl restart chrony
sudo systemctl enable --now chrony
chronyc sources

# Short password list for the Hydra test
printf "Password1\nWelcome1\nSummer2026\nLetmein1\nQwerty123\n" > ~/pw.txt

# 6.3 Connection tests
nmap -p 445,389 10.10.10.10
nmap -p 22,80 10.10.10.30
ssh labuser@10.10.10.30

# 7.6 Elastic Agent 9.5.6 (Linux x86_64), policy linux-endpoints, Fleet Server https://10.10.20.10:8220
# Kali has no SSH server by default, so SSH was turned on only to copy the package from the host:
sudo systemctl enable --now ssh
#   (on the host, PowerShell)  scp <path>\elastic-agent-9.5.6-linux-x86_64.tar.gz kali@10.10.20.51:~/
# On KALI01 (over SSH). The enrollment token is a secret and is not recorded here.
tar xzvf elastic-agent-9.5.6-linux-x86_64.tar.gz
cd elastic-agent-9.5.6-linux-x86_64
T='<token from Fleet, Enrollment tokens, linux-endpoints>'
echo ${#T}                      # 60, a quick check that the token pasted correctly
sudo ./elastic-agent install --url=https://10.10.20.10:8220 --enrollment-token="$T" --insecure
# After the install, SSH was switched off again:
sudo systemctl disable --now ssh   # confirmed run (assumed)
```

## 5. Checks
| Check | Command | Result |
| --- | --- | --- |
| IP addresses | `ip -br a` | Pass: eth0 10.10.10.50/24, eth1 10.10.20.51/24, eth2 DOWN (NAT off) on 2026-11-24 |
| Time sync | `chronyc sources` | Pass: `^* 10.10.10.10`, offset +27 ms (2026-11-17) |
| DC01 ports | `nmap -p 445,389 10.10.10.10` | Pass: 389 (ldap) and 445 (microsoft-ds) open |
| UBU-SRV01 ports | `nmap -p 22,80 10.10.10.30` | Pass: 22 (ssh) and 80 (http) open |
| SSH to UBU-SRV01 | `ssh labuser@10.10.10.30` | Pass: reached the SSH fingerprint prompt, cancelled before logging in |
| SSH from the host | `ssh kali@10.10.20.51` | Worked after SSH was enabled for the agent copy (2026-11-24). Switched off again afterwards (confirmed, assumed) |
| Password list covers the `labuser` test | `cat ~/pw.txt` | Pass: the list holds five common weak passwords for the Hydra test against UBU-SRV01's deliberately weak `labuser` account. The real `labuser` password is not recorded in these notes (see `UBU-SRV01.md`), so which list entry matches it is intentionally not stated here |
| Elastic Agent install | `sudo ./elastic-agent install ...` | Pass: "Successfully enrolled the Elastic Agent" and "Elastic Agent has been successfully installed" (2026-11-24) |
| Fleet | Fleet, Agents | Pass (assumed): kali shows Healthy on policy linux-endpoints |
| Data in Kibana | Discover, top values of `host.name` | Pass: kali listed (89% of the first 15 minutes, 48.5% over the first hour) |

## 6. Problems and fixes
| Error text | Cause | Fix |
| --- | --- | --- |
| `passwd: Authentication token manipulation error`, `password unchanged` | Four commands were pasted at once, so `passwd` read the next line as the current password | Ran `passwd` on its own; password changed successfully (assumed) |
| No "Add" item in the Machine menu | This VirtualBox version calls it Open... | Used Machine, Open and picked the `.vbox` file |
| `eth0` and `eth1` stayed on "connecting (getting IP configuration)" | The corplan and Mgmt-Net networks have no DHCP server | Set static addresses with `nmcli`, matching each interface to its adapter by MAC address |
| The default connections were called "Wired connection 1/2/3" | NetworkManager's default names | Renamed the first two to Corp and Mgmt with `nmcli con mod ... connection.id` |
| `chrony.service is a disabled or a static unit, not starting it` after installing chrony | Package installer message | The earlier `systemctl restart chrony` started it. Ran `sudo systemctl enable --now chrony` so it starts at boot; `is-enabled` confirmed `enabled` (assumed) |
| `ssh kali@10.10.20.51` gave `Connection refused` | Kali does not run an SSH server by default | Enabled it only for the agent copy with `sudo systemctl enable --now ssh`, then switched it off again |
| `scp ... <kali>@10.10.20.51:~/` in PowerShell: "The '<' operator is reserved for future use" | The placeholder `<kali>` was typed literally, brackets included | Used the real user name: `kali@10.10.20.51` |
| In the VirtualBox Close dialog there is a tick box "Restore current snapshot 'kali-clean'" | Ticking it would roll Kali back to before the agent was installed | Left it unticked and used "Send the shutdown signal" |
| `host.name` top values showed Kali as 89% of the data | The `linux-endpoints` policy has Auditd Manager, which logs every program run, and Kali is busy | Left as is for now. Kali was shut down to save host memory. May need tuning in Part 11 |

## 7. Notes for the report
- The password list is short on purpose, instead of Kali's large default lists, so the Hydra test finishes quickly.
- Nmap and Hydra come preinstalled on the Kali image.
- The NAT adapter is switched off after the installs so the lab stays isolated. The Elastic Agent package was copied from the host over Mgmt-Net instead of downloading it.
- Time follows DC01, as on UBU-SRV01. DC01's clock was hand-set because it has no outside time source, so recheck it before the baseline and the attack runs.
- Kali's own audit events are recorded in the same index as the victims', so when an attack is investigated the attacker host shows up in `host.name` too. That is useful evidence for the detection rules, and it is also noisy, so rules should filter on the victim host.
- The agent enrolls with `--insecure` (the Fleet Server certificate is self-signed). This is accepted in the isolated lab and is stated as a limitation in the report.