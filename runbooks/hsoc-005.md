# HSOC-005 LSASS Memory Access

## Detection and Analysis

### Alert summary
Designed to fire when a process opens a handle to `lsass.exe` with memory-read access, the core technique behind credential dumping tools (Mimikatz and similar). In this lab, every attempt to exercise this rule — via Atomic Red Team and by hand — was silently blocked by Windows Defender before it produced any telemetry for the rule to act on, confirmed with `Get-MpThreatDetection`.

### ATT&CK mapping
Credential Access, T1003.001 (OS Credential Dumping: LSASS Memory).

### What to check first
1. Which process requested the handle, and with what access rights?
2. Was Defender's real-time protection active at the time (if this fires in an environment where Defender is disabled or excluded, that changes the picture entirely)?
3. Check `Get-MpThreatDetection` / Defender's own detection history for a block logged at the same time.

### Pivot queries
- All Sysmon Event ID 10 (ProcessAccess) events targeting `lsass.exe` in the surrounding 10 minutes.
- Defender's operational log (`Microsoft-Windows-Windows Defender/Operational`) for a block or quarantine action at the same timestamp.
- The requesting process's own creation event and parent chain.

### Indicators of a true positive
- A process other than a known system/security tool requests `PROCESS_VM_READ`/full access to `lsass.exe`.
- No corresponding Defender block logged, meaning the access actually succeeded.
- The requesting process is unsigned or recently dropped to disk.

### Indicators of a false positive
- Defender's own protection processes, EDR agents, or other legitimate security tooling legitimately reading LSASS for monitoring.

## Containment, Eradication and Recovery

### Containment and eradication
- If an access attempt actually succeeds (Defender did not block it), isolate the host immediately and treat all credentials on that host as compromised — rotate them.
- If it was blocked by Defender, no containment action is needed beyond confirming the block was effective; record it as a successful control, not an incident.

## Post-Incident

### Escalation criteria
- Any successful (unblocked) LSASS memory read from a non-system process.
- Any attempt occurring on a host where Defender is disabled, excluded, or outdated.

### What to record
- Time, host, requesting process, access rights requested, whether Defender blocked it, and (as in this lab's case) a note that the rule's actual detection capability remains unverified because every test was intercepted upstream by Defender — a known, documented limitation rather than a false negative.
