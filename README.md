# Home SOC & AI Detection Pipeline

Hi! This is my Home Lab project. I designed and built a security monitoring system (SOC) for my home network that combines **traditional detection rules** with **Artificial Intelligence** to identify viruses, hacks, and suspicious activity.

---

##  What does this project do? (In 3 bullets)
* **Watches my network:** Collects real-time data from my Wi-Fi, computers, and smart devices.
* **Detects threats in two ways:** Uses a fixed rulebook for known attacks and a local AI to spot weird behavior (anomalies).
* **Avoids false alarms:** It's tuned to know my normal traffic (like updates or Netflix) and only alerts me when there's real danger.

---

## Tools I Used (My Tech Stack)
* **SIEM / Data Hub:** Wazuh / Elastic Stack (pick whichever you use)
* **Rule-Based Detection:** Sigma rules and Suricata
* **Artificial Intelligence:** Python (Scikit-Learn) / Local models via Ollama
* **Attack Testing:** Atomic Red Team (to safely simulate real hacks)

---

## Results and Takeaways (update it)
* **80% Less Alert Fatigue:** I cut false alarms by 80% after the tuning phase.
* **Smart Detection:** The AI caught a simulated network scan that the static rules hadn't covered.
* **Skills gained:** Security agent configuration, log analysis, detection engineering, and hands-on application of AI in cybersecurity.

---

## 🚀 How to explore the project
* `/configs`: Where I keep my custom detection rules.
* `/scripts`: The Python code that processes the data with AI.
* You can watch a demo video or see screenshots of my dashboards here: `[Add a link to an image or short video of your screen if you have one]`
