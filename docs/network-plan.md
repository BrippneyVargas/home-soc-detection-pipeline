# Network Plan

| Host | Corp-LAN (10.10.10.0/24) | Mgmt-Net (10.10.20.0/24) |
|---|---|---|
| DC01 | 10.10.10.10 | 10.10.20.11 |
| WIN-CLI01 | 10.10.10.20 | 10.10.20.21 |
| UBU-SRV01 | 10.10.10.30 | 10.10.20.31 |
| KALI01 | 10.10.10.50 | 10.10.20.51 |
| SENSOR01 | none (listens only, promiscuous mode) | 10.10.20.41 |
| SIEM01 | not connected | 10.10.20.10 |

Host adapter on Mgmt-Net: 10.10.20.1 (host-only, DHCP off).
Corp-LAN: VirtualBox Internal Network named `corplan` (same name on every VM), no DHCP, static IPs.
Mgmt-Net: VirtualBox host-only network, DHCP off.
Third adapter (NAT): used only during install windows, then switched off.
Safety rule: never use a Bridged Adapter.
