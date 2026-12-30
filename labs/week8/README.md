# Week 8: De-ICE S1.100 — Privilege Escalation & Service Exploitation

## What this lab is
A Docker simulation of the classic **De-ICE S1.100** vulnerable machine: a
public-facing corporate web server with an employee directory, anonymous FTP,
weak SSH credentials, mail services, and an encrypted payroll file. You perform
recon → service enumeration → username harvesting → SSH brute force →
anonymous FTP download → OpenSSL decryption, then write findings and fixes.

- **Full study guide with every answer:** [LAB-GUIDE.md](LAB-GUIDE.md)
- **Network:** `lab_network` `172.20.0.0/24` (isolated Docker bridge)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 8
LAB_WEEK=8 ./start.sh      # direct
make run-week8             # headless start
```
Only one lab runs at a time; images build automatically on first start.

## Targets (service name = DNS inside lab, plus fixed IP)

| Service | Container | IP | Internal ports | Host access |
|---|---|---|---|---|
| `smtp` | `week8-smtp` | `172.20.0.2` | 1025 SMTP, 8025 MailHog UI | http://localhost:8025, localhost:1025 |
| `ssh-target` | `week8-ssh-target` | `172.20.0.3` | 22 OpenSSH | `localhost:2222` → 22 |
| `ftp` | `week8-ftp` | `172.20.0.4` | 21 pyftpdlib (anonymous, read-only) | internal only |
| `web` | `week8-web` | `172.20.0.5` | 80 Apache (employee directory) | internal only |
| `mail` | `week8-mail` | `172.20.0.6` | 110 POP3, 143 IMAP (Dovecot) | internal only |
| `attacker` | `week8-attacker` | `172.20.0.7` | Kali toolkit | `docker exec -it week8-attacker bash` |

Attacker workspace:
- `/home/hacker/tools/recon.sh` and `/home/hacker/tools/exploit.sh` (read-only)
- `/home/hacker/lab` (writable working files: `users.txt`, `passwords.txt`,
  downloaded/decrypted files)

## Credentials / lab facts (spoilers in the guide)
- Web directory lists 5 employees; usernames are first initial + last name
  (`aadams`, `bbanter`, `ccoffee`, `ddeeds`, `eeikman`).
- Anonymous FTP exposes `incoming/salary_dec2003.csv.enc`.
- SSH weak account: `aadams:smadaa` (password is username reversed);
  `bbanter:password` also exists.
- Payroll file decryption password: `HeadOfSecurity`.

## Quick start inside the attacker
```bash
docker exec -it week8-attacker bash
bash /home/hacker/tools/recon.sh
bash /home/hacker/tools/exploit.sh
```
Automated run + answers:
```bash
./scripts/solve-labs 8
```

## Cleanup
```bash
docker compose down -v     # from labs/week8
# or: ./scripts/lab down 8
```

**Ethics:** Educational use only, isolated Docker network. Every cred/service
is fake and local; testing real systems requires written authorization.
