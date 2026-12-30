# Week 7: Web Application Vulnerabilities — DVWA & OWASP Juice Shop

## What this lab is
A hands-on web-application security lab with two intentionally vulnerable
training apps — **DVWA** and **OWASP Juice Shop** — plus supporting network and
identity services for exploration. You practise finding/exploiting SQL
injection and cross-site scripting (XSS) and understand the fixes.

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)
- **Network:** `security_net` `172.20.0.0/24` (isolated Docker bridge)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 7
LAB_WEEK=7 ./start.sh      # direct
make run-week7             # headless start
```
Only one lab runs at a time. Enter the attacker with `connect` or:
```bash
docker exec -it week7-attacker bash
```

## Services & access

| Service | Container | URL / host port | Notes |
|---|---|---|---|
| Attacker / Kali | `week7-attacker` | `172.20.0.4` | `docker exec -it week7-attacker bash` |
| OWASP Juice Shop | `week7-juice-shop` | http://localhost:3012 (`http://juice-shop:3000` inside lab) | Node.js vulnerable shop; v20.1.1 |
| DVWA | `week7-dvwa` | http://localhost:8085 (`http://dvwa` inside lab) | login `admin` / `password`; first visit `/setup.php` → Create/Reset Database |
| DVWA database | `week7-dvwa-db` | internal | MariaDB for DVWA |
| Wireshark (browser desktop) | `week7-wireshark` | http://localhost:3000 | login `analyst` / `labpass` |
| Ubuntu desktop | `week7-ubuntu-desktop` | http://localhost:6080 | login `analyst` / `labpass` |
| OpenLDAP | `week7-ldap` | `ldap://localhost:10389` | admin password `admin`, domain `example.org` |
| MailHog | `week7-mailhog` | http://localhost:8025, SMTP 1025 | email testing |
| MySQL | `week7-mysql` | `mysql --skip-ssl -h 127.0.0.1 -P 13306 -u user -p` (password `userpassword`) | database `exampledb` |
| Telnet | `week7-telnet` | `telnet localhost 2323` | cleartext legacy protocol |
| Workstation / netshoot | `week7-workstation`, `week7-netshoot` | internal | auxiliary CLIs |

`LAB_GUI_USER` / `LAB_GUI_PASSWORD` override the Wireshark/desktop login (put
them in a git-ignored `.env` in this folder).

## First visit to DVWA
Open http://localhost:8085 → click **Create / Reset Database** on `/setup.php`
→ log in with **admin / password** → set **DVWA Security → Low** for the
introductory SQLi/XSS exercises.

## Automated run + answers
```bash
./scripts/solve-labs 7
```
It starts the stack, initialises DVWA, verifies Juice Shop SQLi login, tests
DVWA low-security SQLi/reflected XSS, checks Wireshark authentication, and
writes `answers/week7.json`.

## Cleanup
```bash
docker compose down -v     # from labs/week7
# or: ./scripts/lab down 7
```

**Ethics:** isolated lab, intentionally vulnerable apps. Never test web
applications you do not own or have written authorization to test.
