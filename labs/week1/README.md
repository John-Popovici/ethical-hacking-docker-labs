# Week 1: Setup & Security Toolkit

## What this lab is
A working "network security toolkit" workstation: a browser-accessible
**Wireshark** desktop behind **HAProxy**, plus a real **Kali attacker shell**
with the command-line tools used all semester. You verify the environment,
learn the network layout, and make your first capture.

- **Study guide (full answers):** [LAB-GUIDE.md](LAB-GUIDE.md) — read it for
  what each service does, exact answers, and exam review.
- **Network:** `custom_network` `192.168.1.0/24` (isolated Docker bridge).

## Easy launch
From the repo root:

```bash
./start.sh                 # choose week 1
# or, without the menu:
LAB_WEEK=1 ./start.sh      # or: make run-week1
```

Only one lab runs at a time; the launcher stops any other week first.

The base image is pulled automatically. To build it locally instead (offline or
customised tools): `make build-base`.

## Services & access

| Service | Container | Address | Access |
|---|---|---|---|
| HAProxy (published entry point) | `week1-proxy` | `192.168.1.2:14500` | host `https://localhost:14500` |
| Wireshark (Xpra web desktop) | `week1-wireshark` | `192.168.1.3:14500` | via HAProxy only |
| Attacker workstation (Kali) | `week1-attacker` | `192.168.1.4` | `connect` in launcher, or `docker exec -it week1-attacker bash` |

Open **https://localhost:14500** in your browser (wait ~10 seconds after
launch for Xpra to finish starting). Accept the self-signed certificate warning
and enter the Xpra password **`wireshark`** (override with
`LAB_WIRESHARK_PASSWORD` in a `.env` file). Captures placed in `./data` are
mounted at `/home/wireshark` inside Wireshark.

## Quick verification
```bash
# from the host:
curl -k -I https://localhost:14500/ || true   # HAProxy/TLS endpoint answers

# inside the attacker:
docker exec -it week1-attacker bash
nmap --version | head -1
hydra -h 2>&1 | head -1
python3 --version
```

Automated checks and answer extraction:

```bash
./scripts/solve-labs 1
```

## Cleanup
```bash
./scripts/lab down 1     # or: make stop-all
```

**Ethics:** isolated lab only. Only scan/capture systems you own or have
written authorization to test.
