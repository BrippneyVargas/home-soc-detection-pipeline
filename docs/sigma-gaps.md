# Sigma gaps

Places where a Sigma file alone cannot express the detection, and what was done instead. These count as findings (risk R4 in the design document).

| Rule | What Sigma cannot do | What I did instead |
| --- | --- | --- |
| HSOC-001 | Count events over time (10 or more failed logons from one source.ip in 5 minutes) | The Sigma file selects the failed logon (event 4625). A Kibana **Threshold** rule groups by `source.ip` and counts. A second Threshold rule counting distinct `user.name` to catch password spraying was planned but not built; the spraying and failure-then-success clauses are left out, as noted in the final report's Limitations section |
| HSOC-006 | Describe a sequence (network logon, then a service install within 60 seconds) | The Sigma file selects admin share access (event 5140). A Kibana **EQL sequence** rule covers the sequence |
| HSOC-007 | Count distinct values over time (25 or more different destination ports from one source in 60 seconds) | The Sigma file selects refused or unanswered connections. A Kibana **Threshold** rule groups by `source.ip` and counts distinct `destination.port` |
| HSOC-007 | Field names differ between Zeek log formats | The rule uses the Elastic integration's own field `zeek.connection.state` directly, and is converted without a pipeline. The Kibana rule uses the index pattern `logs-zeek.connection-*` |
| All rules | The time between an event and its alert (ingest delay of about 2.5 minutes in my lab) | Not a Sigma gap, but it decides the rule schedule. Kibana rules use a 1-minute interval with a **5-minute look-back** |

Notes
- Sigma files are the source of truth for the matching logic. The converted queries in `rules/elastic/` are never edited by hand.
- Add a row here whenever a rule needs something Sigma cannot do, with the reason.