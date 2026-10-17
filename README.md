# Home SOC Detection Pipeline

Hi! This is my Home Lab project. I designed and built a mini security operations center (SOC) inside a virtual company network. It collects logs from every machine, simulates real attacks, and uses **detection rules** to alert me when suspicious activity happens.

*Course project: CS 4200.*

---

## What does this project do? (In 3 bullets)
* **Simulates a small company network:** Six virtual machines on an isolated lab network, including a Windows domain controller (Active Directory), a Windows 11 client, a Linux server, a Kali Linux attacker, a network sensor, and the SIEM.
* **Detects known attacks with rules:** Collects logs from every machine and writes detection rules in Sigma. Then I safely simulate real attack techniques (mapped to MITRE ATT&CK) to confirm the alerts fire.
* **Avoids false alarms:** Rules are tuned against a baseline of normal activity, so they alert only on suspicious behavior.

---

## Tools I Used (My Tech Stack)
* **SIEM / Data Hub:** Elastic Stack (Elasticsearch, Kibana, Fleet Server)
* **Log Collection:** Elastic Agent, Sysmon, Windows audit policy and PowerShell logging, Linux auditd
* **Network Monitoring:** Zeek
* **Rule-Based Detection:** Sigma rules
* **Attack Testing:** Atomic Red Team and Kali Linux (nmap, hydra) to safely simulate real attacks
* **Lab Infrastructure:** VirtualBox, Active Directory, Git and GitHub
* **Planned, Artificial Intelligence:** Python (Scikit-Learn) / local models via Ollama

---

## Results and Takeaways (update after Milestone 4)
* **Detections:** [X] Sigma rules written and tested with Atomic Red Team.
* **Alert tuning:** [Add your false-alarm numbers here after the baseline and tuning phase.]
* **Skills gained:** Security agent configuration, log analysis, detection engineering, and building a SIEM pipeline from scratch.

---

## 🚀 How to explore the project
* `/docs`: Work log, network plan, and version notes
* `/lab`: Lab configs (Sysmon config, auditd rules)
* `/rules/sigma`: My detection rules in Sigma format
* `/rules/elastic`: The same rules converted to Elastic queries
* `/tests`: Atomic Red Team tests and normal-activity baseline
* `/analysis`, `/runbooks`, `/dashboards`, `/stretch`: Analysis, response runbooks, Kibana dashboards, and extra work (AI experiments would go here)
* You can see screenshots of my dashboards or a demo video here: `[Add a link to an image or short video of your screen if you have one]`

## Credits
Sysmon config from [sysmon-modular](https://github.com/olafhartong/sysmon-modular) by Olaf Hartong. Attack simulations from [Atomic Red Team](https://github.com/redcanaryco/atomic-red-team) by Red Canary.
