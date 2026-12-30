# Week 4 Study Guide — Nmap Scanning & Scan Reporting (full answers)

## 1. What this lab is

Nmap discovers hosts, ports, services, versions and operating-system hints.
This lab runs five targets on an isolated Docker network `172.21.0.0/24`, then
asks you to save scan output and turn it into a one-page engagement scan
report (the close-out deliverable).

**Launch:** `./start.sh` (choose 4), `LAB_WEEK=4 ./start.sh`, or
`make run-week4`; enter `week4-attacker` with `docker exec -it week4-attacker bash`
(or `connect`). Only one lab runs at a time.

### Target map
| Hostname | IP | Expected service | Host port |
|---|---|---|---|
| attacker | `172.21.0.5` | Kali (you) | — |
| web | `172.21.0.10` | Apache httpd (`WebServer` page) | `localhost:14080` |
| ssh-target | `172.21.0.11` | OpenSSH (guest:guest123) | `localhost:14022` |
| mysql-target | `172.21.0.12` | MySQL 8 (`scandb`) | `localhost:13306` |
| redis-target | `172.21.0.13` | Redis 7 | `localhost:16379` |
| silent-host | `172.21.0.14` | none (answers ICMP only) | — |

## 2. Host discovery

```bash
nmap -sn 172.21.0.0/24
```
**Answers:** the five targets `.10`–`.14`, plus the Docker gateway `.1` and
your own attacker container `.5`, respond. `silent-host` `.14` is **Up** even
though it has no open ports: host discovery uses ARP/ICMP/TCP probes, not a
port scan. A port-only scan would show nothing useful for `.14` — but the host
exists and belongs in the report's asset inventory and scope.

**Why it matters for an engagement report:** you must account for live hosts
even when no service is found (asset inventory/attack surface); an "empty" host
could still be an internal appliance, a future target, or an indicator you
missed a service.

## 3. Port scan types

```bash
nmap -sS 172.21.0.10-14     # SYN / half-open scan (needs raw sockets/root or caps)
nmap -sT 172.21.0.10-14     # TCP connect() scan (works as normal user)
```
**Open ports found:**
| Host | Open port(s) | Service |
|---|---|---|
| web `.10` | 80/tcp | http |
| ssh-target `.11` | 22/tcp | ssh |
| mysql-target `.12` | 3306/tcp | mysql |
| redis-target `.13` | 6379/tcp | redis |
| silent-host `.14` | none | — |

**Are results the same as `-sS`?** **Yes**, same open ports/findings. `-sT`
usually takes slightly longer and is noisier because it completes the TCP
handshake and applications may log a normal connection; `-sS` sends SYN, waits
for SYN/ACK, then resets before completion (half-open), so it is stealthier and
faster but needs raw sockets / elevated capabilities. Our attacker container
has `NET_ADMIN` (and the Kali `nmap` binary's capabilities) so both work.

**Why does `-sS` need privilege?** **B — it crafts raw SYN packets, which need
root/raw sockets** (not because it logs in, is illegal, or uses more bandwidth).

## 4. Service and version detection

```bash
nmap -sV 172.21.0.10-14
curl -s http://web
```
**Answers (the exact patch versions depend on the pinned images; the products
and reported versions look like):**

| Host | Port | Service | Product | Version |
|---|---|---|---|---|
| web | 80 | http | Apache httpd | 2.4.71 `(Unix)` |
| ssh-target | 22 | ssh | OpenSSH | 8.9p1 `Ubuntu 3ubuntu0.18` |
| mysql-target | 3306 | mysql | MySQL | 8.0.43 |
| redis-target | 6379 | redis | Redis key-value store | 7.4.12 |

**Web banner `<h1>`:** read `labs/week4/web-content/index.html` — it displays
**`WebServer`** (inside `<h1><span class="tag">WebServer</span></h1>`), an
Apache httpd banner page. Yes, `-sV` also surfaces HTTP server/product info
(`Apache httpd 2.4.71 (Unix)`) from the banner; banners can be changed/hidden,
so version detection combines multiple probes.

## 5. OS detection

```bash
nmap -O 172.21.0.10-14
```
**Answers:** Nmap fingerprints the TCP/IP stack. Inside Docker, OS detection is
not very discriminating and may report generic Linux/Unix (or fail to guess
with high confidence) because all containers share the host kernel and many
network-stack traits. Treat OS guesses as hints with confidence percentages,
not facts:
- `web`, `ssh-target`, `mysql-target`, `redis-target`, `silent-host` are Linux
  containers (images `httpd:2.4`, `ubuntu:22.04`, `mysql:8.0.43`, `redis:7`,
  `alpine:3.22`).
- `nmap -O` needs raw socket privileges; if it fails, ensure the attacker has
  `NET_ADMIN`/raw capability or run a `-sT`/service scan without `-O`.
- `nmap -sS -sV -O 172.21.0.10-14` combining flags does **not** change the
  open-port/service findings (it adds OS guesses).

## 6. NSE scripts

```bash
nmap -sC 172.21.0.10-14
nmap --script mysql-empty-password 172.21.0.12
nmap --script redis-info 172.21.0.13
nmap --script ssh-hostkey,ssh-auth-methods 172.21.0.11
```
**Full answers / expected output:**
- **`mysql-empty-password`:** no vulnerable/empty root password found here —
  the MySQL root password is set (`sc@nlab`), so the script does not report an
  empty password. (This is a negative result; report it as tested/not
  vulnerable.)
- **`redis-info`:** reports Redis `Version: 7.4.12`, OS Linux, architecture 64
  bits, `Role: master`, connected clients 1, bind addresses `*` (exposed), PID 1,
  and memory/CPU counters.
- **`ssh-auth-methods`:** OpenSSH server allows **`publickey`** and
  **`password`** authentication; `ssh-hostkey` reveals SSH host key
  fingerprints/types.
- **`-sC` default scripts** reveal things like HTTP title/headers, SSH host
  keys and `ssh2-enum-algos`, MySQL/Redis info where applicable; they add
  detail but do not change which ports are open.
- `vulners` / `smb-os-discovery` are canonical examples in the original
  exercise, but `vulners` needs internet access to look up CVEs; the offline
  scripts above are the graded activity.

## 7. Timing and stealth

```bash
time nmap -T0 -p 22,80,3306,6379 172.21.0.10
time nmap -T4 -p 22,80,3306,6379 172.21.0.10
nmap -f 172.21.0.10
```
**Comparison table (full answers):**

| Option | Speed | Stealth (low=quiet, high=loud) | Logged by target? | Best use |
|---|---|---|---|---|
| `-T0` Paranoid | very slow (one probe, long delays) | highest | unlikely | IDS evasion, very fragile networks (not practical for large scans) |
| `-T2` Polite | slow | high | less likely | low-bandwidth/production-sensitive hosts |
| `-T4` Aggressive | fast (default for pros on reliable LANs) | low | almost certainly | normal lab/client LAN scans |
| `-f` fragments | somewhat slower | moderate/higher | may evade naive signature IDS, still logged at higher layers | testing IDS/firewall fragmentation handling |

**Did `-f` change results vs plain scan?** **No** — fragmentation changes
packet sizing, not whether ports are open; it may bypass simple packet
signature filters but is not a magic stealth switch. Trade-off of `-f`:
**B — slower + quieter/evades naive IDS** (and can break on some hosts/firewalls).

## 8. Saving output and producing the report

```bash
# all three formats in one shot:
nmap -sS -sV -O -oA week4-scan 172.21.0.0/24
nmap -sV -oN week4-normal.txt 172.21.0.0/24
nmap -sV -oX week4-scan.xml   172.21.0.0/24
nmap -sV -oG week4-grep.txt   172.21.0.0/24
```
**Flag-to-format matching (answers):**
| Flag | Format |
|---|---|
| `-oN` | normal human-readable text |
| `-oX` | XML |
| `-oG` | grepable (one line per host) |
| `-oA` | all three at once (basename) |

### One-page scan report — model answers
```
====================  SCAN REPORT  ====================
Engagement:  Week 4 Nmap Scanning Lab
Scope:       172.21.0.0/24 (isolated Docker lab network)
Tools:       nmap (version from `nmap --version`)
--------------------------------------------------------
HOST FINDINGS
1) web (172.21.0.10)
   Open ports: 80/tcp
   Service/ver: Apache httpd 2.4.71 (Unix), banner WebServer
   OS guess: Linux container (low confidence / generic Unix)
   Risk note: Web server exposes HTTP; banner reveals Apache version.
2) ssh-target (172.21.0.11)
   Open ports: 22/tcp
   Service/ver: OpenSSH 8.9p1 Ubuntu 3ubuntu0.18
   OS guess: Linux/Ubuntu container (generic)
   Risk note: password authentication enabled; weak guest account exists
              (guest:guest123) — needs key-only auth/strong policy.
3) mysql-target (172.21.0.12)
   Open ports: 3306/tcp
   Service/ver: MySQL 8.0.43
   OS guess: Linux container
   Risk note: database port reachable from attacker; restrict network access,
              enforce strong credentials; mysql-empty-password was negative.
4) redis-target (172.21.0.13)
   Open ports: 6379/tcp
   Service/ver: Redis 7.4.12 (role master, bind *)
   OS guess: Linux container
   Risk note: unauthenticated Redis exposure would be critical; require auth,
              bind to trusted interfaces, disable dangerous commands.
5) silent-host (172.21.0.14)
   Status: Up but no open ports
   Implication: still a live asset to inventory/scope; port-only views miss it.
--------------------------------------------------------
SUMMARY
- Total hosts up: 5 lab targets (+ gateway .1 and attacker .5)
- Total open ports found: 4 (80, 22, 3306, 6379 across 4 hosts)
- Top risk: exposed Redis/MySQL or weak SSH guest account
- Recommended next step (authorized engagement only):
  validate service hardening, disable password auth on SSH, restrict database
  and Redis to trusted hosts, keep inventory of silent assets.
========================================================
```

## 9. Ethics — answers
| Scenario | OK? |
|---|---|
| Scanning `172.21.0.0/24` in this lab | **OK** (isolated own lab) |
| Running `nmap -sS` against your organization's website | **NOT OK** without written authorization |
| Scanning a server a client gave you written permission for | **OK** (within agreed scope/window) |
| Saving scan output to include in a paid pentest report | **OK** (engagement deliverable) |
| Scanning a random public IP "to see what's there" | **NOT OK** (unauthorized) |
| Using `-O` against a host you were only told to web-test | **NOT OK** (outside scope) |

**Scope creep scenario:** scope says `172.21.0.0/24` only; you notice router
`172.21.0.1`. **Answer: B — stop and request written authorization to add it
to scope.** Same subnet does not imply authorization; do not scan quietly or
decide based on findings.

## 10. Quick quiz — answers
1. **B** — `-sn` is ping sweep/host discovery, no port scan.
2. **B** — `-sS` crafts raw SYN packets needing raw sockets/privileges.
3. **B** — `-sV` identifies product/version behind a port.
4. **D** — `-oA` saves normal, XML, and grepable output together.
5. **True** — a host with no open ports can still be "Up" in host discovery.

## 11. Automated answer extraction
```bash
./scripts/solve-labs 4
```
The solver starts the targets, runs host discovery + a TCP/version scan + NSE
checks from `week4-attacker`, parses Nmap XML, fetches the web banner, and
writes `answers/week4.json` (hosts up, open ports, products/versions, NSE
outputs).
