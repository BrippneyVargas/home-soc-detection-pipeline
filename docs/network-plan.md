# Network Plan

| Host | Corp-LAN (10.10.10.0/24) | Mgmt-Net (10.10.20.0/24) |
|---|---|---|
| DC01 | 10.10.10.10 | 10.10.20.10 |
| WIN-CLI01 | 10.10.10.20 | 10.10.20.20 |
| UBU-SRV01 | 10.10.10.30 | 10.10.20.30 |
| KALI01 | 10.10.10.50 | 10.10.20.50 |
| SENSOR01 | 10.10.10.60 | 10.10.20.60 |
| SIEM01 | none | 10.10.20.5 |

Windows host adapter on Mgmt-Net: 10.10.20.1 (shown as Ethernet 5 in ipconfig)
Corp-LAN: VirtualBox Internal Network named `corp-lan`, no DHCP, static IPs.
Mgmt-Net: VirtualBox host-only network, DHCP off.
Install-NAT: temporary adapter, removed after setup.
