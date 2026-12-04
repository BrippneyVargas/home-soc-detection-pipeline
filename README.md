# Home SOC Detection Pipeline

*Building, tuning, and evaluating rule-based threat detection in a self-built lab environment.*

Hi! This is my Home Lab project. I built a mini security operations center (SOC) inside an isolated virtual company network: six VMs simulating a small organization, a full Elastic SIEM collecting logs from every machine, seven custom detection rules mapped to MITRE ATT&CK, and a measurement pipeline that tests each rule against both real attack simulations and a day of scripted normal ("benign") activity, so I can report an actual false-positive rate instead of just "it worked once."

---

## Lab architecture

```mermaid
graph LR
    subgraph CorpLAN["Corp-LAN  10.10.10.0/24 — simulated company network"]
        DC01["DC01<br/>Active Directory + DNS<br/>10.10.10.10"]
        WINCLI["WIN-CLI01<br/>Windows 11 client<br/>10.10.10.20"]
        UBUSRV["UBU-SRV01<br/>Linux server (SSH, web)<br/>10.10.10.30"]
        KALI["KALI01<br/>Attacker (nmap, Hydra,<br/>Atomic Red Team)<br/>10.10.10.50"]
        SENSOR["SENSOR01<br/>Zeek network sensor<br/>(promiscuous, no IP)"]
    end

    subgraph MgmtNet["Mgmt-Net  10.10.20.0/24 — log shipping only"]
        SIEM["SIEM01<br/>Elasticsearch + Kibana<br/>+ Fleet Server<br/>10.10.20.10"]
    end

    SENSOR -. "taps traffic" .-> CorpLAN
    DC01 -- "Elastic Agent<br/>(Sysmon, Security logs)" --> SIEM
    WINCLI -- "Elastic Agent<br/>(Sysmon, PowerShell)" --> SIEM
    UBUSRV -- "Elastic Agent<br/>(auditd)" --> SIEM
    KALI -- "Elastic Agent<br/>(auditd)" --> SIEM
    SENSOR -- "Elastic Agent<br/>(Zeek conn/dns/smb logs)" --> SIEM

    KALI -. "attacks (T1110, T1059, T1053,<br/>T1547, T1003, T1021, T1046)" .-> DC01
    KALI -. attacks .-> WINCLI
    KALI -. attacks .-> UBUSRV
```

Everything attack-and-defend related happens on Corp-LAN; logs leave each host over the separate Mgmt-Net so log shipping never depends on (or interferes with) the network being attacked. SENSOR01 has no IP on Corp-LAN at all — it only listens.

---

## What does this project do? (In 3 bullets)

* **Simulates a small company network:** six virtual machines on an isolated lab — a Windows domain controller (Active Directory), a Windows 11 client, a Linux server, a Kali Linux attacker, a network sensor (Zeek), and the SIEM itself.
* **Detects known attacks with rules:** Windows, Linux, and network logs all flow into one SIEM. I wrote **7 detection rules in Sigma**, each mapped to a MITRE ATT&CK technique, and validated each one by safely simulating the real attack with Atomic Red Team.
* **Avoids false alarms:** rules are tested against a baseline of scripted normal activity, then tuned. I measure each rule's detection rate and false positives before and after tuning.

---

## The 7 Detections

| Rule | Technique | Tactic | Status | FP/day before -> after |
|---|---|---|---|---|
| HSOC-001 | T1110 Brute Force | Credential Access | ✅ Fired on test | 0 -> 0 |
| HSOC-002 | T1059.001 PowerShell (encoded command) | Execution | ✅ Fired on test, tuned | 398 -> 0 |
| HSOC-003 | T1053.005 Scheduled Task | Persistence | ✅ Fired on test | 0 -> 0 |
| HSOC-004 | T1547.001 Registry Run Keys | Persistence | ✅ Fired on test | 0 -> 0 |
| HSOC-005 | T1003.001 LSASS Memory | Credential Access | ⚠️ Deployed, blocked by Defender (negative result, documented) | N/A |
| HSOC-006 | T1021.002 Remote Services: SMB/Admin Shares | Lateral Movement | ✅ Fired on test, tuned | 176 -> 0 |
| HSOC-007 | T1046 Network Service Discovery | Discovery | ✅ Fired on test | 0 -> 0 |

FP/day figures are extrapolated from a 2h23m baseline window on 2026-12-03 and verified after tuning by spot-check, not a full days-4-5 held-out re-run — see `docs/tuning-log.md` and the Limitations section of the final report.

---

## Tools I Used (My Tech Stack)

* **SIEM / Data Hub:** Elastic Stack (Elasticsearch, Kibana, Fleet Server, Elastic Agent)
* **Log Collection:** Sysmon (sysmon-modular config), Windows Event Logs and PowerShell logging via Group Policy, Linux auditd (through the Elastic Auditd Manager integration), Zeek (network logs)
* **Rule-Based Detection:** Sigma rules, converted to Elastic queries with pySigma
* **Attack Testing:** Atomic Red Team and Kali Linux (nmap, Hydra)
* **Lab Infrastructure:** VirtualBox, Active Directory, Git and GitHub (with GitHub Actions to validate rules on every push)
* **Frameworks:** MITRE ATT&CK, NIST SP 800-61, NIST SP 800-53 (AU, SI-4, IR)
* **Stretch goals (AI):** LLM-assisted alert triage (Anthropic API) and an anomaly detector (Python, scikit-learn Isolation Forest), compared against the tuned rules

---

## How I Work

* **Detection-as-code:** every rule is a version-controlled file with a test, a plan, and a triage runbook.
* **Measure, tune, re-measure:** one change at a time, with a logged reason.
* **Negative results count:** if a technique can't be detected reliably — or can't even be *tested* reliably, as happened with HSOC-005 — I document why instead of hiding it.
* **Isolation first:** all attacks run only inside a lab I own and control.

---

## Research Questions

* **How much can iterative tuning reduce false positives per rule without lowering its detection rate?**
  For the two rules that were noisy in the baseline, one tuning pass each eliminated all observed false positives — HSOC-002 went from 34 alerts (~398/day extrapolated) to 0, and HSOC-006 from 15 alerts (~176/day extrapolated) to 0 — while both held 100% detection on their tested attack variant (spot-check, not a full days-4-5 held-out re-run; see `docs/tuning-log.md`). The fix wasn't free: HSOC-002 now requires a concealment flag alongside `-EncodedCommand`, so it would miss an attacker using an encoded command with no such flag, and HSOC-006 still has no source-host allowlist. Both trade-offs are logged in `docs/tuning-log.md`.
* **Which ATT&CK techniques are easiest and hardest to detect reliably with rules, and why?**
  Easiest: HSOC-001, HSOC-003, HSOC-004 and HSOC-007 — each fired cleanly with zero false positives before any tuning was needed, because each has a narrow, fairly unambiguous signature (a spray of failed logons, a specific scheduled-task/registry-run-key write, a scan). Hardest: HSOC-002 and HSOC-006 — both needed a second pass because their raw signal (any encoded PowerShell command; any admin-share access) overlaps heavily with routine IT admin activity, and separating true from false positives took a flag combination (HSOC-002) or an event-correlation sequence (HSOC-006) that a single Sigma rule alone couldn't express (`docs/sigma-gaps.md`). HSOC-005 (LSASS memory access) is a separate case: the rule itself isn't hard to write, but it was never live-validated, because Windows Defender blocked every attack attempt before the rule had a chance to see it.
* *(Stretch)* How accurately can an LLM classify alerts as true or false positives? — not attempted; the core pipeline, baseline and tuning took priority given the Dec 4 deadline.
* *(Stretch)* How does an anomaly detector compare with tuned rules? — not attempted, for the same reason.

---

## Results and Takeaways

* **Detections:** 6 of 7 rules validated live with Atomic Red Team or manual technique simulation. The 7th (HSOC-005, LSASS memory access) is deployed and built from the same Sigma logic as the others, but every Atomic Red Team test variant was silently blocked by Windows Defender's built-in behavior monitoring (confirmed via `Get-MpThreatDetection`), even with folder exclusions in place and even when attempting the technique by hand. This is treated as a genuine finding rather than a gap: it demonstrates that endpoint protection and detection engineering work as layered, complementary controls — Defender caught what the SIEM rule was never given the chance to see live.
* **Baseline:** a 2h23m scripted-benign-activity run on 2026-12-03 produced 49 total alerts. Only two of the seven rules were noisy: HSOC-002 (34 alerts, ~398/day extrapolated) and HSOC-006 (15 alerts, ~176/day extrapolated). The other five produced zero false positives.
* **Alert tuning:** both noisy rules were retuned one change at a time and verified by spot-check to 0 false positives/day while keeping 100% detection on their tested attack variant — see `docs/tuning-log.md` for the exact before/after change, reasoning, and accepted trade-offs. This was not validated against a full days-4-5 held-out re-run (the planned 5-day baseline did not complete in time for the Dec 4 deadline); that remains future work.
* **What didn't work:** Windows Defender's Tamper Protection prevented disabling real-time protection even as Administrator, which is the expected behavior of that control and is documented as risk R1 in the design document.
* **Process deviation:** the HSOC-002 and HSOC-006 tuning changes were made directly in Kibana rather than through the Sigma-file-plus-git-branch workflow the course guide describes, because neither rule's logic (a flag combination, an event sequence) can be expressed in a single Sigma detection alone. The change history lives in `docs/tuning-log.md` and `docs/worklog.md`.
* **Stretch (AI):** not attempted — the core pipeline, baseline, and tuning results took priority given the schedule, per the project proposal's own guidance to never trade stretch work for the core results.
* **Skills gained:** Security agent configuration, log analysis, detection engineering, alert tuning, Sigma-to-SIEM rule conversion, and building a SIEM pipeline from scratch.

---

## 🚀 How to explore the project

* `/docs`: Network/IP plan, NIST mapping, tuning log, version notes, work log, and Sigma-to-Elastic conversion gaps
* `/lab`: Lab configs and per-VM build notes (GPO export in `/lab/gpo`, Fleet agent policies in `/lab/fleet`, Zeek and time-sync configs in `/lab/sensor01`)
* `/rules/sigma`: My detection rules in Sigma format
* `/rules/elastic`: The same rules converted to Elastic queries
* `/tests/atomic`: Attack test wrappers with ground-truth logging
* `/tests/baseline`: Scripts that generate normal activity
* `/analysis`: Metrics notebooks and scripts
* `/runbooks`: Analyst triage runbook for each rule
* `/dashboards`: Exported Kibana dashboard and ATT&CK Navigator layer
* `/stretch`: AI experiments (LLM triage, anomaly detection), if reached
* Screenshots of the Kibana dashboard, tuning validation, and alert evidence are in `docs/evidence/`.

## Credits

Sysmon config from [sysmon-modular](https://github.com/olafhartong/sysmon-modular) by Olaf Hartong. Attack simulations from [Atomic Red Team](https://github.com/redcanaryco/atomic-red-team) by Red Canary. Detection format by [Sigma](https://github.com/SigmaHQ/sigma); any adapted community rule is credited in its file and covered by the Detection Rule License.
