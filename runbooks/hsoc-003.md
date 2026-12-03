# HSOC-003 Suspicious Scheduled Task Creation

## Detection and Analysis

### Alert summary
Fires when a scheduled task is created (`schtasks /create`, or the equivalent Security/Sysmon event), a technique attackers use to establish persistence or to run a payload with elevated privileges at a predictable time.

### ATT&CK mapping
Persistence / Privilege Escalation, T1053.005 (Scheduled Task).

### What to check first
1. Task name, the command/binary it runs, and the account that created it.
2. Trigger type: one-time, repeating, or at logon/startup?
3. Was the task deleted again shortly after (consistent with a one-off benign script), or does it persist?
4. Which host created it — WIN-CLI01 (expected from the lab's own tooling) or somewhere unexpected?

### Pivot queries
- `event.code: 4698 or event.code: 4699` (task created/deleted) for this host in the last hour, to see the create/delete pair together.
- All scheduled-task events in the last 24 hours grouped by task name, to spot the baseline's own recurring `BaselineRunner`/`BaselineUpdater` tasks versus a one-off.
- The task's target command line, searched across all hosts, to check whether the same binary/script was staged elsewhere.

### Indicators of a true positive
- Task runs an unsigned binary, a script from a world-writable path, or a command that downloads something.
- Task is configured to run at startup/logon with no corresponding delete.
- Task name mimics a legitimate Windows task but points at an unusual path.

### Indicators of a false positive
- `BaselineUpdater` created and deleted within seconds by the benign baseline script (`tests/baseline/baseline.ps1`), or the one-off `BaselineRunner` scheduling task itself (expected once, at the exact time the baseline schedule was created — noted in the work log, not re-investigated).
- Task runs a known, previously-seen admin command (e.g. the installer cleanup steps) and is deleted immediately after.

## Containment, Eradication and Recovery

### Containment and eradication
- Delete the task if malicious, and isolate the host.
- Check Run keys (HSOC-004) and services (HSOC-006) for other persistence mechanisms installed around the same time — scheduled-task creation is rarely the only foothold.
- Capture the task's full XML definition (`schtasks /query /tn <name> /xml`) before deleting, for evidence.

## Post-Incident

### Escalation criteria
- Any task set to run as SYSTEM or with highest privileges, created by a non-admin account.
- A task whose command line matches a known living-off-the-land technique (encoded PowerShell, `rundll32`, `regsvr32`, `mshta`).

### What to record
- Time, host, user, task name, command, trigger type, whether it persisted or was deleted, verdict and who made the call.
