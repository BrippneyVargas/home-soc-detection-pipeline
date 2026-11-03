# Network Layout

| VM | Corp-LAN IP (10.10.10.0/24) | Mgmt-Net IP (10.10.20.0/24) | RAM | CPUs | Disk |
| --- | --- | --- | --- | --- | --- |
| DC01 | 10.10.10.10 | 10.10.20.11 | 4 GB | 2 | 50 GB |
| WIN-CLI01 | 10.10.10.20 | 10.10.20.21 | 4 GB | 2 | 60 GB |
| UBU-SRV01 | 10.10.10.30 | 10.10.20.31 | 2 GB | 1 | 30 GB |
| SENSOR01 | none (it only listens) | 10.10.20.41 | 2 GB | 1 | 30 GB |
| KALI01 | 10.10.10.50 | 10.10.20.51 | 4 GB | 2 | 40 GB |
| SIEM01 | not connected | 10.10.20.10 | 8 GB | 4 | 60 GB |

Host: 10.10.20.1 on Mgmt-Net (host-only, DHCP off).
Corp-LAN is a VirtualBox Internal Network named `corplan` (same name on every VM).
Third adapter is NAT, used only during install windows, then switched off.
Safety rule: never use a Bridged Adapter.