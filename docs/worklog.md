# Work Log

## 2026-10-18
- Created GitHub repository and project folder structure.
- Installed VirtualBox and created the Mgmt-Net host-only network (10.10.20.1/24, DHCP off). Verified with ipconfig (Ethernet 5).
- Saved the IP plan in docs/network-plan.md.

## 2026-11-02
- Created Python venv, installed sigma-cli 3.1.0, pandas, jupyter, elasticsearch.
- Installed sigma elasticsearch plugin; `ecs_windows` pipeline present.
- Decided to stay on sigma-cli 3.1.0 for consistency (4.0.0 exists).
- Repo is inside OneDrive; watching for sync issues with .venv.
- Next: download ISOs, build SIEM01.