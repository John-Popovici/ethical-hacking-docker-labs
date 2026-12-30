# Week 6: Password Security — Cracking & Defense Lab

## What this lab is
A self-paced password-security lab. You hash passwords to see why hashes are
one-way, crack weak hashes offline with **John the Ripper** using wordlists,
run an online SSH brute force with **Hydra** against the isolated
`ssh-target`, and finish with password-strength rules and ethics.

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)
- **Network:** `labnet` Docker bridge (no external network is contacted).

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 6
LAB_WEEK=6 ./start.sh      # direct (06 accepted)
make run-week6             # headless start
```
Only one lab runs at a time.

## Containers & access

| Container | Service name | Role | Access |
|---|---|---|---|
| `week6-attacker` | `attacker` | Kali workspace (John, Hydra, Python) | `connect` in launcher or `docker exec -it week6-attacker bash` |
| `week6-ssh-target` | `ssh-target` | SSH brute-force target | internal port 22 (`ssh-target`) |
| `week6-web-target` | `web-target` | Static practice login form | http://localhost:8080 |

Attacker mounts: `./wordlists` → `/wordlists`, `./hashes` → `/hashes`,
`./scripts` → `/scripts`. The optional `./setup-script.sh` regenerates the
same files offline; the committed files are already ready.

## Quick verification
```bash
docker exec -it week6-attacker bash
ls /hashes /wordlists /scripts
python3 /scripts/hash-identifier.py 5f4dcc3b5aa765d61d8327deb882cf99
```
Automated run + answers:
```bash
./scripts/solve-labs 6
```

## Cleanup
```bash
docker compose down -v     # from labs/week6
# or: ./scripts/lab down 6
```

**Ethics:** Educational use only, inside this isolated Docker network. Testing
passwords on any system you do not own requires written authorization.
