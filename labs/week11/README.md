# Week 11: Bypassing Physical Access — Access-Control Simulation

## What this lab is
Real RFID/NFC cloning needs physical radio hardware (Proxmark3, Flipper Zero,
real 125 kHz/MIFARE cards) which cannot run in Docker. This lab faithfully
simulates the **access-control backend**: a Python HTTP "badge reader" service
that exposes the same logic a door controller uses. You fingerprint the reader,
enumerate badge UIDs, replay/clone a discovered UID, find a vendor-default
maintenance master UID, and dump the reader's access log for hidden credentials.

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 11
LAB_WEEK=11 ./start.sh     # direct
make run-week11            # headless start
```
Only one lab runs at a time.

## Containers & access

| Service | Container | IP | Access |
|---|---|---|---|
| Access-control reader | `week11-access` | `172.26.0.10:80` | http://localhost:11180 (`/status`, `/present`, `/diag`) |
| Attacker workstation | `week11-attacker` | `172.26.0.2` | `connect` or `docker exec -it week11-attacker bash` |

From the attacker, use `http://172.26.0.10`; from the host, `http://localhost:11180`.
All commands use curl/Python already in the base image (`access-control/app.py`
is Python stdlib only).

## Quick verification
```bash
docker exec -it week11-attacker bash
curl http://172.26.0.10/status
```
Automated run + answers:
```bash
./scripts/solve-labs 11
```

## Cleanup
```bash
docker compose down -v     # from labs/week11
# or: ./scripts/lab down 11
```

**Ethics:** Physical/RFID attacks on real buildings, badges, or readers require
explicit written authorization and often an on-site escort. This lab is a
fictional isolated simulation.
