# Week 5 Study Guide — System & Network Enumeration (full answers)

## 1. What this lab is

Enumeration comes after host discovery and port scanning: you query each
service to learn *what it is and what it knows*. This lab runs four classic
enterprise services on isolated `enum_net` (`172.22.0.0/24`):

| Host | IP | Service | Credentials / notes |
|---|---|---|---|
| `attacker` | `172.22.0.2` | Kali workstation | all tools preinstalled |
| `ldap` | `172.22.0.10` | OpenLDAP (`dc=enum,dc=lab`) | anonymous search enabled; admin DN `cn=admin,dc=enum,dc=lab` / `admin` |
| `ldap-admin` | `172.22.0.11` | phpLDAPadmin web UI | http://localhost:14081 |
| `mysql` | `172.22.0.12` | MySQL 8.0.43, `employees` db | `root` / `enumR0ot` |
| `smb` | `172.22.0.13` | Samba shares `public`, `staff` | `jdoe` / `Summer2024!`; public anonymous |
| `snmp` | `172.22.0.14` | SNMP simulator (community `public`) | router `enum-edge-router-01` |
| `netshoot` | `172.22.0.15` | network toolbox | — |

**Launch:** from repo root `./start.sh` (choose 5), `LAB_WEEK=5 ./start.sh`, or
`make run-week5`; enter attacker with `connect` or
`docker exec -it week5-attacker bash`. Only one lab at a time. SMB 445/tcp and
SNMP 161/udp are internal-only.

## 2. Host and service discovery — answers

```bash
nmap -sn 172.22.0.0/24
nmap -sV -p389,445,3306 172.22.0.10 172.22.0.12 172.22.0.13
nmap -sU -p161 172.22.0.14
```
Also NSE:
```bash
nmap -p389 --script ldap-search 172.22.0.10
nmap -p445 --script smb-enum-shares,smb-os-discovery 172.22.0.13
nmap -p3306 --script mysql-info 172.22.0.12 --script-args mysqluser=root,mysqlpass=enumR0ot
nmap -sU -p161 --script snmp-sysdescr,snmp-interfaces 172.22.0.14
```
**Answers:**
- **Hosts responding:** the 7 lab hosts `.2`, `.10`, `.11`, `.12`, `.13`,
  `.14`, `.15` (plus Docker gateway `.1`). Attackers are `.2`; targets are
  `.10`–`.15`.
- **Open/service table:**
  | Host (IP) | Port | Service | Version / detail |
  |---|---|---|---|
  | `172.22.0.10` | 389/tcp | LDAP | OpenLDAP 2.x (osixia/openldap 1.5.0) |
  | `172.22.0.11` | 80/tcp (host 14081) | HTTP | phpLDAPadmin UI |
  | `172.22.0.12` | 3306/tcp | MySQL | MySQL 8.0.43 |
  | `172.22.0.13` | 445/tcp | SMB/CIFS | Samba (shares public, staff) |
  | `172.22.0.14` | 161/udp | SNMP | SNMPv2c agent, community `public` |

## 3. LDAP enumeration — full answers

```bash
ldapsearch -x -LLL -o ldif-wrap=no -H ldap://172.22.0.10 -b dc=enum,dc=lab
ldapsearch -x -LLL -o ldif-wrap=no -H ldap://172.22.0.10 -b dc=enum,dc=lab \
  '(objectClass=inetOrgPerson)' uid cn mail title description
ldapsearch -x -LLL -o ldif-wrap=no -H ldap://172.22.0.10 \
  -b 'ou=groups,dc=enum,dc=lab' cn member
```
(The `-o ldif-wrap=no` keeps long `description` values on one line.)

**Organisation/base:** base DN `dc=enum,dc=lab`; organisation/branding for the
directory context is **EnumCorp** (`ou=people`, `ou=groups`).

**Users (`inetOrgPerson`) — 4 accounts:**
| uid | cn (full name) | title | mail |
|---|---|---|---|
| `jdoe` | Jane Doe | Network Engineer | `jdoe@enum.lab` |
| `asmith` | Alex Smith | Helpdesk Technician | `asmith@enum.lab` |
| `adminservice` | Backup Service Account | Automated Backup Account | `adminservice@enum.lab` |
| `mharrison` | Marcus Harrison | Chief Information Security Officer | `mharrison@enum.lab` |

**🎯 Leaked backup password:** `adminservice`'s `description` says the nightly
backup password is **`BaK-2024-c0ld!`**. Where else does it appear? **MySQL**
(the `system_config` table `backup_pw` value).

**Groups:**
| Group cn | Members |
|---|---|
| `it-admins` | `uid=jdoe`, `uid=adminservice` |
| `support` | `uid=asmith` |
| `executives` | `uid=mharrison` |

**Which group is `adminservice` a member of?** **`it-admins`** (IT
administrators with elevated directory access).

**phpLDAPadmin GUI:** open `http://localhost:14081`; login DN
`cn=admin,dc=enum,dc=lab`, password `admin`; browse `ou=groups` and
`ou=people`. Confirms the same group membership visually.

## 4. SMB enumeration — full answers

```bash
smbclient -L //172.22.0.13 -N
smbclient //172.22.0.13/public -N -c 'ls; get WELCOME.txt -'
smbclient //172.22.0.13/staff -U 'jdoe%Summer2024!' -c 'ls; get staff_roster.txt -'
enum4linux 172.22.0.13        # or enum4linux-ng -A 172.22.0.13
```
**Shares visible (anonymous):**
| Share | Type | Comment / access |
|---|---|---|
| `public` | Disk | anonymous read-only; contains `policy.txt`, `WELCOME.txt` |
| `staff` | Disk | requires valid user (`jdoe`); contains `staff_roster.txt` |

(There may also be IPC$/print shares in `smbclient -L` output; the two
interesting data shares are `public` and `staff`.)

**WELCOME.txt answer:** EnumCorp **PUBLIC SHARE (read-only, anonymous)** —
anyone on the internal network can read it; it explicitly says sensitive
material is NOT here and points to the `staff` share requiring an account such
as `jdoe`. It contains no secret itself (good hygiene lesson: public shares
should never hold credentials).

**Authenticated staff share:** yes, `jdoe` / `Summer2024!` can list/read it.
`staff_roster.txt` repeats the staff directory and notes the backup password is
documented in LDAP (`adminservice`) and should not also be stored in MySQL
`system_config` — the correlation clue.

**Wrong password result:** **Access is denied — `NT_STATUS_LOGON_FAILURE`**
(no anonymous fallback on `staff`).
```bash
smbclient //172.22.0.13/staff -U 'jdoe%WrongPass' -c 'ls'
# tree connect failed: NT_STATUS_LOGON_FAILURE
```

**enum4linux checks (all that apply):** **shares, user/group list, OS/workgroup
info, password policy** — enum4linux does *not* enumerate running processes.
(`enum4linux-ng` is the maintained Python alternative if `enum4linux` is
missing; both are installed.)

## 5. MySQL enumeration — full answers

```bash
mysql --skip-ssl -h 172.22.0.12 -u root -p'enumR0ot'
```
At `mysql>`:
```sql
SHOW DATABASES;
USE employees;
SHOW TABLES;
SELECT * FROM employees;
SELECT * FROM system_config;
SELECT * FROM salaries;
```
**Databases:** `information_schema`, `mysql`, `performance_schema`, `sys`,
**`employees`** (the application DB).

**Tables in `employees`:** `departments`, `employees`, `salaries`,
`system_config`.

**`system_config` values:**
| cfg_key | cfg_value |
|---|---|
| `smtp_relay` | `smtp.internal.enum.lab` |
| `backup_user` | `adminservice` |
| `backup_pw` | **`BaK-2024-c0ld!`** |
| `admin_portal` | `https://admin.enum.lab` |
| `helpdesk_phone` | `+1-555-0144` |

**Does `backup_pw` match the LDAP leak?** **Yes — `BaK-2024-c0ld!` is the same
password** found in `adminservice`'s LDAP `description`.

**Employees table:** 5 rows — `jdoe` Jane Doe (IT, Network Engineer),
`asmith` Alex Smith (Support, Helpdesk Technician), `adminservice` Backup
Service Account (IT, Automated Backup Account), `mharrison` Marcus Harrison
(Executive, CISO), `ckent` Clark Kent (Editorial, Staff Writer — extra employee
not in LDAP).

**Why `salaries` is a problem:** it contains confidential payroll data
(`annual_salary`, `bank_account`, `confidential=TRUE`) for 5 employees; leaving
it reachable via a default/weak root credential is direct PII/financial
confidentiality and fraud risk. Summary: 98000/54000/61000/240000/47000 annual
salaries with full bank account strings.

## 6. SNMP enumeration — full answers

> **MySQL client note:** Kali ships the MariaDB `mysql` client. MySQL 8's
> auto-generated self-signed TLS certificate makes the client fail with
> `ERROR 2026 (HY000): TLS/SSL error: self-signed certificate in certificate
> chain`. Add `--skip-ssl` to every `mysql` command in this lab
> (`mysql --skip-ssl -h 172.22.0.12 -u root -penumR0ot`).

Use numeric OIDs (`-On`) and empty `MIBS` so no downloadable MIB package is
needed (Kali's base MIBs are enough for names, but numeric works offline):
```bash
MIBS= snmpwalk -v2c -c public -On 172.22.0.14 1.3.6.1.2.1.1
MIBS= snmpwalk -v2c -c public -On 172.22.0.14 1.3.6.1.2.1.2.2.1.2
snmpget -v2c -c public 172.22.0.14 1.3.6.1.2.1.1.1.0
snmpget -v2c -c public 172.22.0.14 1.3.6.1.2.1.1.5.0
```
**Device profile answers:**
| Field | Value |
|---|---|
| sysDescr | `Cisco IOS Software, ENUM-2901 Software (15.7(3)M3), RELEASE SOFTWARE (fc2)...` (Cisco IOS, ENUM-2901) |
| sysName | `enum-edge-router-01` |
| sysContact | `noc@enum.lab` |
| sysLocation | `HQ Datacenter - Rack 12 - Edge Rack` |
| sysUpTime | `684512340` TimeTicks (79 days, 5:25:23.40) |
| sysServices | `78` |

**What kind of device?** **Router** (Cisco IOS edge router). **Interfaces
reported:** **4** — `GigabitEthernet0/0`, `GigabitEthernet0/1`, `Serial0/0/0`,
`Null0` (ifDescr OIDs ending .1–.4; ifNumber is 4).

**Is community `public` good security?** **No — it is a weak default.** SNMPv1/v2c
sends the community string in cleartext (like a password), and `public` is the
factory default; read access leaks device model, uptime, contact, interfaces —
useful reconnaissance and potential pivot info. Use SNMPv3 auth/priv,
long non-default credentials, ACLs, and disable SNMP where not needed.

## 7. Correlate and report — model answers

**Chain from `public` SNMP to payroll:**
1. SNMP with `public` reveals router/device details and contact `noc@enum.lab`.
2. LDAP anonymous search reveals `adminservice` account and its `description`
   leaks the backup password **`BaK-2024-c0ld!`**.
3. MySQL `employees.system_config` repeats **`BaK-2024-c0ld!`** as `backup_pw`
   (credential reuse / poor secret hygiene).
4. That password (and the exposed staff share / `jdoe` credentials) could grant
   access to SMB resources or backup systems; in a real engagement credential
   reuse could escalate from a public share to payroll data (`salaries`).

**One hardening fix per service:**
| Service | Fix |
|---|---|
| LDAP | Disable anonymous bind/search; remove secrets from `description`; least-privilege ACLs; strong admin passwords; TLS (LDAPS) |
| SMB | Disable/limit anonymous shares; strong unique passwords + least privilege; require SMB signing; no sensitive data in public shares |
| MySQL | Restrict network exposure/firewall; strong unique root/app credentials; least-privilege DB users; encrypt/audit sensitive tables |
| SNMP | Disable v1/v2c `public`/default communities; use SNMPv3 authPriv; ACLs; monitor/segment management plane |

## 8. Ethics — answers
| Scenario | Legal? |
|---|---|
| Enumerating this Docker lab | **LEGAL** (authorized isolated lab) |
| Running `snmpwalk -c public` against your home router | **ILLEGAL/unethical without authorization** — you don't own/control the ISP equipment? Only test equipment you own or are authorized to test; a home router you own is yours, but unauthorized third-party devices are not. Model answer for the lab: only test your own/authorized equipment. |
| `ldapsearch` on a company's server because it answered anonymously | **ILLEGAL** without authorization — open access does not create consent |
| Enumerating a system named in your signed engagement scope | **LEGAL** |
| Using a password you found to log into a real account | **ILLEGAL** unless explicitly authorized as part of the engagement/test account |
| Dumping a client's `salaries` table to your personal laptop | **ILLEGAL** — violates scope/data handling; evidence must be controlled and minimized |

**Scenario answer:** Do **not** send the password to a classmate over Discord;
report it via the lab/engagement channel, keep client data confidential, and
treat leaked credentials as sensitive findings (rotate/notify per RoE). Sharing
credentials or engagement data outside the authorized channel violates
confidentiality and the client's trust.

## 9. Quick quiz — answers
1. **B** — enumeration comes after discovery/scanning.
2. **A** — `ldapsearch -x` uses simple authentication and anonymous bind when no
   `-D`/password is supplied.
3. **B** — `smbclient -L //host -N` lists shares anonymously (the `-L` flag
   must come before `//host` in standard syntax; the option order shown in the
   quiz is the anonymous-list command).
4. **B** — the community string acts most like a **password**.
5. **True** — weak SNMP community strings expose model, uptime, contact and
   interfaces.
6. **B** — `SHOW TABLES;` lists tables in the current database.

## 10. Automated answer extraction
```bash
./scripts/solve-labs 5
```
The solver starts the stack, runs LDAP/SMB/MySQL/SNMP queries from
`week5-attacker`, extracts users/groups, the leaked backup password, shares
and staff roster, database/system_config/salaries, SNMP device facts and
interface count, and writes `answers/week5.json`.
