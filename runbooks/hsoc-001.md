# HSOC-001 Brute Force Failed Logons

## Detection and Analysis

### Alert summary
Fires when one account on one host accumulates multiple failed logon attempts (Windows Event ID 4625) inside a short window, suggesting a password-guessing attempt rather than an ordinary mistyped password.

### ATT&CK mapping
Credential Access, T1110 (Brute Force).

### What to check first
1. Which account and which source host/IP generated the failures?
2. How many failures, over what span of time, and at what rate (bursts of guesses look different from a single mistyped password)?
3. Did a successful logon (4624) follow the failures, for this account, from the same or a different source?
4. Is this a known lab account (alice, bob, dave, erin, frank, adm.carol, svc.backup) or an unexpected one?

### Pivot queries
- All `event.code: 4625 or event.code: 4624` for this `user.name` across every host, +/- 10 minutes around the alert, sorted by time.
- All failed-logon alerts in the same hour grouped by `source.ip` or `winlog.event_data.IpAddress`, to see if one source is spraying several accounts.
- `kibana.alert.rule.name: "HSOC-001*"` over the last 24 hours, grouped by `user.name`, to see if this is a one-off or a repeating pattern for the same account.

### Indicators of a true positive
- Many failed attempts (more than 2-3) against the same account in under a minute.
- The same source host/IP failing against several different accounts in sequence (spraying).
- Failures from a source host that has no business touching DC01 (not WIN-CLI01).

### Indicators of a false positive
- A single failed attempt immediately followed by a successful logon from the same source — consistent with a mistyped password (this baseline deliberately injects an occasional typo for alice/bob; see `tests/baseline/baseline.ps1`).
- The account and source both match the known baseline pattern and schedule (every ~30 minutes from WIN-CLI01).

## Containment, Eradication and Recovery

### Containment and eradication
- If the pattern looks like a real guessing attempt: disable the targeted account (or force a password reset) and isolate the source host from Corp-LAN.
- Check whether the domain's lockout policy needs tightening (the lab intentionally runs with no lockout policy so baseline typos don't lock accounts — a real deployment would re-enable lockout).
- Review DC01 for any other credential-access indicators (HSOC-005) from the same window, in case the brute force is a precursor to further activity.

## Post-Incident

### Escalation criteria
- Any successful logon following a burst of failures.
- A spray pattern touching more than one account from the same source.
- Any failure against `adm.carol` (Domain Admin) or `svc.backup` (service account), regardless of count.

### What to record
- Time, host, source IP, target account(s), number of failures, whether a success followed, decision made and who made it.
