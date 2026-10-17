# Home SOC Detection Pipeline

*Building, tuning, and evaluating rule-based and AI-assisted threat detection.*

Hi! This is my Home Lab project. I'm building a mini security operations center (SOC) inside an isolated virtual company network. It collects logs from every machine, simulates real attack techniques, and uses **detection rules** to alert me when suspicious activity happens. Then I measure how good each rule is and tune it to cut false alarms.

*Capstone project: CS 4200, Fall 2026. Status: in progress (build phase starts Oct 19).*

---

## What does this project do? (In 3 bullets)
* **Simulates a small company network:** Six virtual machines on an isolated lab: a Windows domain controller (Active Directory), a Windows 11 client, a Linux server, a Kali Linux attacker, a network sensor (Zeek), and the SIEM.
* **Detects known attacks with rules:** Windows, Linux, and network logs flow into one SIEM. I wrote **7 detection rules in Sigma**, each mapped to a MITRE ATT&CK technique and validated by safely simulating the real attack with Atomic Red Team.
* **Avoids false alarms:** Rules are tested against a 5-day baseline of scripted normal activity, then tuned. I measure each rule's detection rate and false positives per day before and after tuning, and I check the tuning on held-out days to make sure it generalizes.

---

## The 7 Detections

| Rule | Technique | Tactic |
|---|---|---|
| HSOC-001 | T1110 Brute Force | Credential Access |
| HSOC-002 | T1059.001 PowerShell | Execution |
| HSOC-003 | T1053.005 Scheduled Task | Persistence |
| HSOC-004 | T1547.001 Registry Run Keys | Persistence |
| HSOC-005 | T1003.001 LSASS Memory | Credential Access |
| HSOC-006 | T1021.002 Remote Services: SMB/Admin Shares | Lateral Movement |
| HSOC-007 | T1046 Network Service Discovery | Discovery |

---

## Tools I Used (My Tech Stack)
* **SIEM / Data Hub:** Elastic Stack (Elasticsearch, Kibana, Fleet Server, Elastic Agent)
* **Log Collection:** Sysmon (sysmon-modular config), Windows Event Logs and PowerShell logging via Group Policy, Linux auditd, Zeek (network logs)
* **Rule-Based Detection:** Sigma rules, converted to Elastic queries with pySigma
* **Attack Testing:** Atomic Red Team and Kali Linux (nmap, Hydra)
* **Lab Infrastructure:** VirtualBox, Active Directory, Git and GitHub (with GitHub Actions to validate rules on every push)
* **Frameworks:** MITRE ATT&CK, NIST SP 800-61, NIST SP 800-53 (AU, SI-4, IR)
* **Stretch goals (AI):** LLM-assisted alert triage (Anthropic API) and an anomaly detector (Python, scikit-learn Isolation Forest), compared against the tuned rules

---

## How I Work
* **Detection-as-code:** every rule is a version-controlled file with a test, a plan, and a triage runbook.
* **Measure, tune, re-measure:** one change at a time, with a logged reason.
* **Negative results count:** if a technique can't be detected reliably with rules, I document why.
* **Isolation first:** all attacks run only inside a lab I own and control.

---

## Research Questions
* How much can iterative tuning reduce false positives per rule without lowering its detection rate?
* Which ATT&CK techniques are easiest and hardest to detect reliably with rules, and why?
* *(Stretch)* How accurately can an LLM classify alerts as true or false positives?
* *(Stretch)* How does an anomaly detector compare with tuned rules?

---

## Results and Takeaways *(update after Milestone 5)*
* **Detections:** [X of 7] rules validated with Atomic Red Team. Overall detection rate: [add %].
* **Alert tuning:** [Add before/after detection rate and false positives per day, per rule.]
* **What didn't work:** [Add techniques that were hard to detect and why.]
* **Stretch (AI):** [Add LLM triage accuracy and anomaly detector comparison, only if completed.]
* **Skills gained:** Security agent configuration, log analysis, detection engineering, alert tuning, and building a SIEM pipeline from scratch.

---

## 🚀 How to explore the project
* `/docs`: Architecture, detection plans, tuning log, NIST mapping, work log, and version notes
* `/lab`: Lab configs (VM build notes, Sysmon config, GPO and audit settings, auditd rules)
* `/rules/sigma`: My detection rules in Sigma format
* `/rules/elastic`: The same rules converted to Elastic queries
* `/tests/atomic`: Attack test wrappers with ground-truth logging
* `/tests/baseline`: Scripts that generate normal activity
* `/analysis`: Metrics notebooks and scripts
* `/runbooks`: Analyst triage runbook for each rule
* `/dashboards`: Exported Kibana dashboard and ATT&CK Navigator layer
* `/stretch`: AI experiments (LLM triage, anomaly detection), if reached
* You can see screenshots of my dashboards or a demo video here: `[Add a link to an image or short video of your screen if you have one]`

## Credits
Sysmon config from [sysmon-modular](https://github.com/olafhartong/sysmon-modular) by Olaf Hartong. Attack simulations from [Atomic Red Team](https://github.com/redcanaryco/atomic-red-team) by Red Canary. Detection format by [Sigma](https://github.com/SigmaHQ/sigma); any adapted community rule is credited in its file and covered by the Detection Rule License.
