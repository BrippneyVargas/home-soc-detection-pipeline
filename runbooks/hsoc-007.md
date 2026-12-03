# HSOC-007 Port Scan

## Detection and Analysis

### Alert summary
Fires when a single source touches an unusually large number of ports/hosts on Corp-LAN in a short window, via Zeek network-traffic logs — the signature of active reconnaissance (nmap or similar).

### ATT&CK mapping
Discovery, T1046 (Network Service Discovery).

### What to check first
1. Source IP/host, number of distinct ports and/or destination hosts touched, and the time span.
2. Is the source a known, authorized monitoring box (UBU-SRV01's own cron-scheduled nmap checks) or an unexpected host (e.g. KALI01, or a compromised Corp-LAN machine)?
3. Were any of the scanned ports' services actually reached (a full TCP handshake) versus simply probed and reset?

### Pivot queries
- Zeek `conn.log` / the alert's underlying Zeek events for this source IP in the surrounding 15 minutes, to see the full list of ports and destinations touched.
- All HSOC-007 alerts in the last 24 hours grouped by `source.ip`, to separate the known recurring authorized-monitoring pattern (every 5 minutes, a few ports; every 6 hours, a 1-100 port sweep) from a one-off.
- Any follow-on activity from the same source immediately after the scan (a new connection to a previously-closed port, a login attempt — cross-reference HSOC-001).

### Indicators of a true positive
- Source is not UBU-SRV01's monitoring cron job, and is scanning a wide port range or many hosts.
- The scan is followed by a connection attempt to a port that was found open (reconnaissance followed by exploitation).
- Source host has no legitimate monitoring role on Corp-LAN.

### Indicators of a false positive
- Source is UBU-SRV01 and the pattern matches its own scheduled "authorized monitoring" cron jobs (`*/5 * * * * nmap -p 22,80,445 10.10.10.10` and the every-6-hour `-p 1-100` sweep) — this is deliberately-injected baseline noise the rule is expected to tolerate or that needs an explicit allowlist for this source.

## Containment, Eradication and Recovery

### Containment and eradication
- If the source is unauthorized, isolate it from Corp-LAN immediately — a scan is reconnaissance, and containing it early can prevent the exploitation step that follows.
- Review what services were found open (any that shouldn't be exposed should be closed or firewalled).

## Post-Incident

### Escalation criteria
- Any scan source other than UBU-SRV01's known monitoring IP.
- A scan immediately followed by a successful connection to a sensitive port (e.g. SMB, RDP, the domain controller).

### What to record
- Time, source IP/host, ports/hosts touched, whether it matched the known monitoring pattern, any follow-on connection, verdict and who made the call.
