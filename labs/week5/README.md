# Week 5: System and Network Enumeration

## What this lab is
After host discovery/scanning, **enumeration** queries each service for what
it is and what it knows. You enumerate four classic enterprise services in an
isolated network `172.22.0.0/24` — **LDAP, SMB, MySQL, SNMP** — and correlate
the findings (the same leaked backup password appears in both LDAP and MySQL).

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 5
LAB_WEEK=5 ./start.sh      # direct
make run-week5             # headless start
```
Only one lab runs at a time. Enter the attacker with `connect` or:
```bash
docker exec -it week5-attacker bash
```

## Lab network (`enum_net`, `172.22.0.0/24`)

| Host | IP | Service | Host access |
|---|---|---|---|
| attacker | `172.22.0.2` | Kali (all enumeration tools preinstalled) | `docker exec` |
| ldap | `172.22.0.10` | OpenLDAP (`dc=enum,dc=lab`, admin/admin) | `localhost:1389` |
| ldap-admin | `172.22.0.11` | phpLDAPadmin UI | http://localhost:14081 |
| mysql | `172.22.0.12` | MySQL 8 (`employees` db, root / `enumR0ot`) | `localhost:23306` |
| smb | `172.22.0.13` | Samba shares `public` (anon) + `staff` (jdoe / `Summer2024!`) | internal only |
| snmp | `172.22.0.14` | SNMP simulator (community `public`, device `enum-edge-router-01`) | internal only (UDP 161) |
| netshoot | `172.22.0.15` | network toolbox | `docker exec` |

SMB (445/tcp) and SNMP (161/udp) are intentionally **internal-only** to avoid
clashing with host services. phpLDAPadmin login: DN
`cn=admin,dc=enum,dc=lab`, password `admin`.

## Quick verification
```bash
docker exec -it week5-attacker bash
nmap -sn 172.22.0.0/24
ldapsearch -x -LLL -H ldap://172.22.0.10 -b dc=enum,dc=lab '(objectClass=inetOrgPerson)' cn uid description
```
Automated run + answers:
```bash
./scripts/solve-labs 5
```

## Cleanup
```bash
docker compose down -v     # from labs/week5
# or: ./scripts/lab down 5
```

**Ethics:** Educational only; fabricated data in an isolated Docker network.
Enumerating systems without written authorization is illegal.
