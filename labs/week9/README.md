# Week 9: Lateral Movement & Pivoting

## What this lab is
After a foothold, attackers **pivot** through a dual-homed host to reach
systems they cannot route to directly. This lab builds two isolated segments:
the attacker only reaches the bastion, and the bastion relays SSH tunnels into
the internal `172.24.0.0/24` corporate segment (web portal, MySQL flag, and a
netcat flag service). You use OpenSSH local/dynamic/reverse forwarding and
`proxychains`, then relate it to Metasploit `autoroute`/SOCKS.

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 9
LAB_WEEK=9 ./start.sh      # direct
make run-week9             # headless start
```
Only one lab runs at a time. Enter the attacker with `connect` or:
```bash
docker exec -it week9-attacker bash
```

## Topology

| Host | External IP (`172.23.0.0/24`) | Internal IP (`172.24.0.0/24`) | Notes |
|---|---|---|---|
| attacker | `172.23.0.2` | — | Kali; all tools preinstalled |
| pivot-host / bastion | `172.23.0.3` | `172.24.0.3` | Ubuntu OpenSSH; `jump` / `jump3r!`; host SSH port `localhost:23022` |
| internal-web | — | `172.24.0.4:80` | Apache "INTERNAL CORP PORTAL" |
| internal-db | — | `172.24.0.5:3306` | MySQL 8, root / `int3rnal`, `corpdb` |
| internal-flag | — | `172.24.0.6:8080` | flag service |

The attacker has **no interface/route** on `172.24.0.0/24` (proven in the
guide). `proxychains` is preconfigured to use SOCKS5 on `127.0.0.1:1080`.

## Quick verification
```bash
docker exec -it week9-attacker bash
curl --connect-timeout 3 http://172.24.0.4    # should time out / no route
sshpass -p 'jump3r!' ssh -o StrictHostKeyChecking=no jump@172.23.0.3 hostname
```
Automated run + answers (starts tunnels, extracts both flags):
```bash
./scripts/solve-labs 9
```

## Cleanup
```bash
docker compose down -v     # from labs/week9
# or: ./scripts/lab down 9
```

**Ethics:** Isolated lab only. Pivoting/tunnelling into systems without written
authorization is illegal.
