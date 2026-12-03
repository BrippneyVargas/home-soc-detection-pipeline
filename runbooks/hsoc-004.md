# HSOC-004 Registry Run Key Modification

## Detection and Analysis

### Alert summary
Fires when a value is written to a Run/RunOnce registry key, a common technique for making a program start automatically at logon — used both by legitimate installers and by malware establishing persistence.

### ATT&CK mapping
Persistence, T1547.001 (Registry Run Keys / Startup Folder).

### What to check first
1. Which Run key (`HKLM...\CurrentVersion\Run` vs `HKCU...\CurrentVersion\Run`) and what value was written?
2. What binary/path does the value point to, and is that path expected (`C:\Program Files\...`) or unusual (`%TEMP%`, `%APPDATA%`, a user profile folder)?
3. Which process wrote the value, and which account was it running as?
4. Was this during a known software-install window, or unprompted?

### Pivot queries
- All registry-modification events touching `...\CurrentVersion\Run*` on this host in the last 24 hours, to see the full set of values currently present.
- The writing process's full process-creation chain (parent, grandparent) in the surrounding few minutes.
- The same registry value name or target binary path, searched across other hosts.

### Indicators of a true positive
- Target path is in a world-writable or temporary location, or is an unsigned/unknown binary.
- The writing process itself looks suspicious (e.g. spawned from a PowerShell encoded command — cross-reference HSOC-002).
- The value was added with no corresponding, expected installer running at the time.

### Indicators of a false positive
- Value points into `C:\Program Files\...` and was written during a known installer run (the baseline deliberately installs and removes small programs such as 7-Zip or Notepad++ to exercise this rule).
- Original rule version had a field bug — it queried a non-existent `Details` field instead of `registry.data.strings`, so it never matched anything at all; this was fixed early and is unrelated to the tuning done 2026-12-03.

## Containment, Eradication and Recovery

### Containment and eradication
- Remove the malicious registry value, isolate the host, and check for the dropped binary it points to.
- Check scheduled tasks (HSOC-003) and services (HSOC-006) for other persistence set up in the same window.
- Consider an exclusion for installers writing under `C:\Program Files\` if this becomes a recurring, confirmed-benign source of noise (see the Sigma exclusion pattern in the project's tuning guide), but re-test attack detection after adding it — excluding a trusted path can also give an attacker a place to hide.

## Post-Incident

### Escalation criteria
- Target binary path is outside `Program Files`/`Windows` and is not digitally signed.
- The same Run-key value appears on multiple hosts in a short window (spreading persistence).

### What to record
- Time, host, user, registry key/value, target path, writing process, verdict and who made the call.
