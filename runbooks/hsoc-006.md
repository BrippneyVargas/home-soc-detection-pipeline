# HSOC-006 Admin Share Access (Sequence)

## Detection and Analysis

### Alert summary
An EQL sequence rule: fires when the same host/user shows admin-share access (Event ID 5140, Security channel) followed by a remote service being created (Event ID 7045, System channel) within the correlation window — the pattern behind tools like PsExec being used to move laterally and execute code on another host. Originally failed to fire at all because the rule was drafted against the wrong log channel for 7045 (Security instead of System); corrected 2026-12-03 and validated end-to-end (silent on benign share access alone, fires exactly once on the simulated share-access + remote-service-creation attack).

### ATT&CK mapping
Lateral Movement, T1021.002 (SMB/Windows Admin Shares).

### What to check first
1. Which host was accessed, by which account, and which share (`C$`, `ADMIN$`, etc.)?
2. What service was created afterward, what binary does it point to, and did it start and then get deleted (classic PsExec pattern)?
3. Is the account a known admin (`adm.carol`) performing routine work, or an unexpected one?
4. How close together were the two events — the sequence rule's correlation window is the signal; a share access with no following service creation is just ordinary admin browsing.

### Pivot queries
- `event.code: 5140` and `event.code: 7045` for this host pair in the 10 minutes around the alert, to see the full sequence (share access, service create, service start, service delete is the classic PsExec lifecycle).
- The created service's binary path and name, searched across other hosts for reuse.
- All admin-share access from this account in the last 24 hours, to see if this is routine (e.g. the baseline's own `adm.carol` share-browsing on DC01) or a one-off.

### Indicators of a true positive
- Service binary path is unusual (`\Windows\Temp\`, a UNC path, a randomly-named executable), or the service is created and removed within seconds of running (self-cleaning).
- The account accessing the share is not `adm.carol`, or is accessing a host it does not normally touch.
- The sequence happens rapidly (share access immediately followed by service creation) rather than being separated by routine admin work.

### Indicators of a false positive
- `adm.carol` opening `C$` on DC01 and listing files with no following remote-service creation — this is the baseline's own simulated "admin opens the share" activity and should not, by itself, complete the sequence.
- A known legitimate remote-management tool (not PsExec-style) creating a service as part of routine patch/software deployment, on a known schedule.

## Containment, Eradication and Recovery

### Containment and eradication
- Isolate both the source and target host.
- Stop and delete the suspicious service; collect its binary for analysis before removal.
- Check for credential reuse — if the account used is a Domain Admin (`adm.carol`), treat its credentials as compromised and rotate them.
- Note the rule's current limitation: it has no source-host allowlist, so any host reaching DC01's admin share can trigger the sequence; tightening that is listed as future tuning work.

## Post-Incident

### Escalation criteria
- Any service creation following admin-share access from an account other than `adm.carol`.
- A service binary in a non-standard path, or one that is deleted immediately after running.
- The same pattern repeating across multiple target hosts in a short window (lateral spread).

### What to record
- Time, source host/account, target host, share accessed, service name and binary path, verdict, and who made the call.
