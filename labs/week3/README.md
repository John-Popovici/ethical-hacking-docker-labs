# Week 3: Scope and Proposal Development — Traffic Analysis

## What this lab is
Static and live traffic analysis with browser **Wireshark** on an isolated
network (`172.30.0.0/24`), using the captured traffic files in `data/caps/`
to identify assets, protocols, anomalies, and write a scoped proposal.
You learn to read captures (FTP/HTTP/DNS/cleartext credentials) and capture
live traffic from the target container.

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 3, type connect for attacker or open for browser
LAB_WEEK=3 ./start.sh      # direct
make run-week3             # headless start
```
Only one lab runs at a time.

## Access points

| Service | Container | Address | Access |
|---|---|---|---|
| Browser Wireshark | `week3-wireshark` | `172.30.0.2:3000` | http://localhost:3000 — login `analyst` / `labpass` (override `LAB_GUI_USER` / `LAB_GUI_PASSWORD` in `.env`) |
| Sample target | `week3-target` | `172.30.0.3` | netshoot toolbox; internal |
| Attacker shell | `week3-attacker` | `172.30.0.4` | `connect` in launcher or `docker exec -it week3-attacker bash`; captures mounted at `/caps` (also available inside Wireshark at `/caps`) |

### Capture files in `/caps` (shared `../../data/caps`)
- `ex2.cap`, `ex3.cap`, `ex4.cap` — FTP/login exercises (NetXRay/XCP captures)
- `ex5.dmp`, `ex6.dmp` — larger mixed HTTP/DNS/SMB/etc. packet captures

Open them in Wireshark via **File → Open → `/caps/...`**, or analyze from the
attacker with `tshark`/`capinfos`:
```bash
tshark -r /caps/ex2.cap | head
capinfos /caps/ex5.dmp
```

## Quick verification
```bash
docker exec -it week3-attacker bash
ls -l /caps
tshark --version | head -1
```
Automated run + answers:
```bash
./scripts/solve-labs 3
```

## Cleanup
```bash
docker compose down -v     # from labs/week3
# or: ./scripts/lab down 3
```

**Ethics:** Analysis only on the isolated lab captures/network. Document scope
assumptions; no unauthorized scanning or attacks.
