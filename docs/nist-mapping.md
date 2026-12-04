# NIST SP 800-53 / SP 800-61 Mapping

This table connects each relevant NIST SP 800-53 control family to concrete evidence in this repository, and to the SP 800-61 incident-handling phases that the runbooks in `runbooks/` are organized around.

| Control | What it requires, in plain words | Evidence in this repo |
| --- | --- | --- |
| AU-2, AU-12 (Audit Events, Audit Generation) | Decide what to log, and actually generate the logs | `lab/network.md`, GPO audit-policy backup, `sysmonconfig.xml` (Sysmon configuration), auditd rules for the Linux hosts — all under `lab/`; Zeek sensor configuration for network telemetry |
| AU-6 (Audit Review, Analysis, and Reporting) | Review the logs and act on findings | `docs/worklog.md` (daily review notes), `docs/tuning-log.md` (the exact before/after query, reason, and motivating alerts for the HSOC-002/HSOC-006 tuning on 2026-12-03), `runbooks/hsoc-*.md` "What to check first" / "Pivot queries" sections |
| SI-4 (System Monitoring) | Monitor the system for attacks | The seven HSOC detection rules (`rules/sigma/`, `rules/elastic/`), the Zeek network sensor on SENSOR01, the Kibana dashboard (4 panels: alerts by rule, alerts over time, top hosts, total alert count) |
| IR-4 (Incident Handling) | Have a documented process for handling incidents | `runbooks/hsoc-001.md` through `hsoc-007.md`, each structured under the SP 800-61 phases below |
| IR-5 (Incident Monitoring) | Track incidents over time | `docs/worklog.md`, `docs/tuning-log.md`, the Kibana Alerts view (grouped by rule/host/user), the before/after tuning results in `analysis/results_before.csv` and `analysis/results_after.csv` |
| IR-6 (Incident Reporting) | Report incidents up the chain | The "Escalation criteria" and "What to record" sections in every runbook |
| IR-8 (Incident Response Plan) | Have a plan covering preparation through lessons learned | This document plus the runbooks together; the final report's "Lessons learned" section |

## SP 800-61 incident-handling phases, as used in the runbooks

Each runbook in `runbooks/` is grouped under these three phases (the project's design document left the choice between Revision 2 and Revision 3 phase names to be confirmed with the course adviser; this mapping uses the three-phase grouping below, which is compatible with either revision's naming):

1. **Detection and Analysis** — the alert summary, ATT&CK mapping, what to check first, pivot queries, and the indicators that separate a true positive from a false positive. This is where the analyst decides whether something real is happening.
2. **Containment, Eradication and Recovery** — the concrete actions to take once a true positive is confirmed: isolating hosts, killing processes, removing persistence, rotating credentials, restoring normal service.
3. **Post-Incident (Reporting and Lessons Learned)** — escalation criteria (when to involve someone else) and what to record for the incident log, feeding back into future tuning and the work log.

## Notes and limitations

- HSOC-005 (LSASS memory access) has never been exercised past Windows Defender, which blocked every attempt (Atomic Red Team and manual) before it reached the rule. Its IR-4/IR-5 evidence is therefore a documented negative result, not a confirmed detection.
- The tuning changes made to HSOC-002 and HSOC-006 on 2026-12-03 were deployed directly in Kibana rather than through the project's standard Sigma-file-plus-git-branch workflow; this is called out in the final report as a process deviation, and is relevant to AU-6/IR-5 traceability. The full change history — exact before/after query text, the reason, the motivating alerts, and the measured detection-rate/FP-per-day trade-off for each change — is recorded in `docs/tuning-log.md`, with the day-to-day narrative in `docs/worklog.md`.
- HSOC-006 currently has no source-host allowlist, so AU-2/SI-4 coverage for lateral movement is broader than precise — any host reaching DC01's admin share can complete the sequence.
