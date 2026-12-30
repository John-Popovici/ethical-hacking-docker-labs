# Week 4: Scanning Targets & Engagement Close-out — Nmap Lab

## What this lab is
An isolated `172.21.0.0/24` network with five purpose-built targets (web,
SSH, MySQL, Redis, and a silent host with no open ports). You practice host
discovery, TCP scan types, service/version detection, OS fingerprinting, NSE
scripts, timing/stealth options, saving scan output, and writing the one-page
scan report that closes out an engagement.

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 4
LAB_WEEK=4 ./start.sh      # direct
make run-week4             # headless start
```
Only one lab runs at a time. The SSH target image builds automatically on first
start. Enter the attacker with `connect` or:
```bash
docker exec -it week4-attacker bash
```

## Target map (`scan_net`, `172.21.0.0/24`)

| Host | Service | IP | Host port |
|---|---|---|---|
| attacker | Kali workstation | `172.21.0.5` | — |
| web | Apache httpd | `172.21.0.10` | `localhost:14080` |
| ssh-target | OpenSSH (`guest:guest123`) | `172.21.0.11` | `localhost:14022` |
| mysql-target | MySQL 8 | `172.21.0.12` | `localhost:13306` |
| redis-target | Redis 7 | `172.21.0.13` | `localhost:16379` |
| silent-host | no open services (ICMP up only) | `172.21.0.14` | — |

## Quick verification
```bash
docker exec -it week4-attacker bash
nmap -sn 172.21.0.0/24
curl -s http://web
```
Automated run + answers:
```bash
./scripts/solve-labs 4
```

## Cleanup
```bash
docker compose down -v     # from labs/week4
# or: ./scripts/lab down 4
```

**Ethics:** Scan only the isolated lab network. Scanning real systems without
written authorization is illegal.
