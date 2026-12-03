# HSOC-002 Suspicious PowerShell Encoded Command

## Detection and Analysis

### Alert summary
Fires on `powershell.exe` invocations that use `-EncodedCommand` (or `-enc`) together with a hidden-window, no-profile, or execution-policy-bypass flag (`-w hidden`, `-nop`/`-noprofile`, `-ep bypass`/`-executionpolicy bypass`). The rule was retuned on 2026-12-03: the original version flagged any encoded-command use at all, which fired on the benign hourly admin script and produced 398 alerts/day. The tuned version requires the encoded-command flag combined with one of the concealment flags, which is the pattern malicious tooling (Empire, Cobalt Strike, PowerSploit) typically uses and benign automation typically does not.

### ATT&CK mapping
Execution, T1059.001 (PowerShell).

### What to check first
1. Which host and user ran the command?
2. What is the parent process (explorer.exe/a logon shell is different from Office, a script host, or a browser)?
3. Decode the command: base64-decode the `-EncodedCommand` value, then decode as UTF-16LE text. What does it actually do?
4. Which concealment flag(s) triggered the match — hidden window, no profile, execution-policy bypass?

### Pivot queries
- `process.command_line: *EncodedCommand*` across all hosts in the last hour, to see if the same encoded payload appears more than once (a fixed payload repeating on a schedule is more likely benign automation).
- All process-creation events from this host in the 5 minutes before and after the alert, to see what spawned PowerShell and what PowerShell spawned next.
- Same decoded command string across other hosts, to check for lateral spread of the same tooling.

### Indicators of a true positive
- Decoded command downloads or executes something from the network (`Net.WebClient`, `Invoke-WebRequest`, `IEX`, a URL).
- Parent process is Office, a browser, a script host (wscript/cscript), or an email client.
- The encoded payload differs from run to run, or is only seen once (not a repeating scheduled payload).

### Indicators of a false positive
- Decoded command is a fixed, simple administrative one-liner (the current baseline's encoded payload decodes to `Get-Process | Select -First 5`, apparently a typo for "Get-Process" in the admin's own script — benign and identical every time it was checked).
- Known admin account (`adm.carol`) running it on a predictable schedule from WIN-CLI01.
- Signed `powershell.exe`, no unusual parent process.

## Containment, Eradication and Recovery

### Containment and eradication
- Isolate the host from Corp-LAN.
- Kill the PowerShell process if still running; collect the PowerShell Script Block Logging output for the full, unencoded command.
- Check for persistence artifacts created by the decoded command (new scheduled tasks — see HSOC-003, new Run keys — see HSOC-004, new services — see HSOC-006).

## Post-Incident

### Escalation criteria
- Any network connection or file download inside the decoded command.
- Any credential-access or lateral-movement activity in the same session afterward.
- A hidden-window/bypass PowerShell invocation from an account that is not `adm.carol`.

### What to record
- Time, host, user, the full decoded command, which concealment flag(s) matched, the verdict, and who made the call.
