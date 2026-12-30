# Week 7 Study Guide — Web Application Vulnerabilities (full answers)

## 1. What this lab is

You test two deliberately vulnerable web applications inside an isolated
Docker network `security_net` (`172.20.0.0/24`), plus supporting services for
analysis and practice:

| Service | Container | Inside lab | Host |
|---|---|---|---|
| Attacker (Kali) | `week7-attacker` | `172.20.0.4` | `docker exec -it week7-attacker bash` |
| OWASP Juice Shop | `week7-juice-shop` | `http://juice-shop:3000` | `http://localhost:3012` |
| DVWA | `week7-dvwa` | `http://dvwa` | `http://localhost:8085` |
| DVWA DB | `week7-dvwa-db` | MariaDB internal | — |
| Wireshark desktop | `week7-wireshark` | `http://wireshark:3000` | `http://localhost:3000` (`analyst`/`labpass`) |
| Ubuntu desktop | `week7-ubuntu-desktop` | — | `http://localhost:6080` (`analyst`/`labpass`) |
| OpenLDAP | `week7-ldap` | `ldap://ldap:389` | `ldap://localhost:10389` (org Example Organization, domain `example.org`, admin pw `admin`) |
| MailHog | `week7-mailhog` | `http://mail:8025`, SMTP `1025` | `http://localhost:8025` |
| MySQL | `week7-mysql` | `mysql:3306` | `mysql --skip-ssl -h 127.0.0.1 -P 13306 -u user -p` (`userpassword`, DB `exampledb`) |
| Telnet | `week7-telnet` | `telnet:23` | `telnet localhost 2323` |
| Workstation / netshoot | — | `workstation`, `netshoot` | auxiliary |

Launch from repo root with `./start.sh` (choose 7), `LAB_WEEK=7 ./start.sh`,
or `make run-week7`. Enter the attacker via `connect` or
`docker exec -it week7-attacker bash`. Only one lab runs at a time.

## 2. Setup steps and initial state

### 2.1 DVWA database setup
Open `http://localhost:8085` (host) or `http://dvwa` (attacker). The first login
screen includes a **Create / Reset Database** button — visit `/setup.php`, click
it, wait for "Database has been created/reset", then log in:
- **Username:** `admin`
- **Password:** `password`

Go to **DVWA Security** and set security level to **Low** for the classic
exercises (then Medium/High later to see defences). In this pinned DVWA image
the setup page reports `DVWA version: Unknown` (the version string is unknown
to the app itself); it is the current DVWA development image pinned by digest.
(PHP version on the setup page: `8.5.6`.)

### 2.2 Juice Shop
Open `http://localhost:3012` and browse the shop; the challenge/score board is
at `/#/score-board`. The application version endpoint:
```bash
curl -s http://juice-shop:3000/rest/admin/application-version
# {"version":"20.1.1"} (matches the pinned v20.1.1 image)
```

### 2.3 Supporting services quick checks
```bash
curl -s -o /dev/null -w '%{http_code}\n' http://wireshark:3000/             # 401 (auth required)
curl -s -o /dev/null -w '%{http_code}\n' -u analyst:labpass http://wireshark:3000/  # 200
telnet telnet 23            # busybox telnetd banner / login (cleartext!)
mysql --skip-ssl -h mysql -u user -puserpassword exampledb -e 'SHOW TABLES;'
```
**Security observations:** Wireshark requires HTTP auth (`analyst`/`labpass`),
telnet is cleartext (credentials/session visible on the wire), MySQL/LDAP/MailHog
are internal practice services with weak lab credentials.

## 3. SQL injection — full explanation and answers

**What it is:** untrusted input is concatenated into a SQL query without
parameterization, so input can change the query's logic.

**DVWA SQL Injection (Low)** — page
`http://dvwa/vulnerabilities/sqli/` with cookie `security=low`:
- Input User ID `1` returns one user (admin).
- Payload **`' OR '1'='1`** (URL encoded `%27+OR+%271%27%3D%271`) is injected
  into `WHERE user_id = '$id'` → returns **all** users in the table
  (e.g. admin, gordonb, 1337, pablo, smithy).
- Other classic payloads: `1' OR '1'='1' -- `, `1' UNION SELECT user,password FROM users -- `.
- **Why it works:** the quote breaks out of the string literal; `OR '1'='1'`
  becomes always true; `--` comments out the rest of the query.
- **Full answer for the lab check:** after submitting `1' OR '1'='1`, the page
  renders multiple users (contains First name/Surname rows such as admin/Smith)
  rather than only one.

**OWASP Juice Shop SQL injection — login bypass:**
Send JSON to `POST http://juice-shop:3000/rest/user/login`:
```bash
curl -s -X POST -H 'Content-Type: application/json' \
  -d '{"email":"'"'"' OR 1=1--","password":"x"}' \
  http://juice-shop:3000/rest/user/login
```
**Expected answer:** the response contains an `authentication` object with a
JWT `token` and user `admin@juice-sh.op` — you logged in as the admin without
knowing the password. Variants such as `' OR true--` / `admin' OR '1'='1'--`
are equivalent; the exact quoted payload depends on how the login query wraps
the email (`SELECT ... WHERE email = '<input>'`). (The solve script tries the
standard variants and records which succeeded/token present.)

**Fix:** use parameterized/prepared statements (bound parameters), least
privilege DB users, validate/sanitize input as defense in depth, never build
SQL by string concatenation; return generic login errors.

## 4. Cross-site scripting (XSS) — full explanation and answers

**What it is:** untrusted input is rendered into HTML without output encoding,
so attacker-supplied JavaScript runs in a victim's browser (steals cookies/
tokens, performs actions as the victim, defaces content).

**DVWA Reflected XSS (Low)** — `http://dvwa/vulnerabilities/xss_r/?name=...`
with cookie `security=low`:
```html
<script>alert('XSS')</script>
```
(or simple `<b>XSSTEST</b>` to prove raw HTML injection). **Expected answer:**
the payload appears unescaped in the page and executes in the browser (the lab
solver tests `<b>XSSTEST</b>` and confirms raw HTML appears). Medium/high DVWA
levels filter/encode differently; the fix is contextual output encoding.

**DVWA Stored XSS (Low)** — `http://dvwa/vulnerabilities/xss_s/`: submit a
guestbook message `<script>alert('stored XSS')</script>`; it is stored in the
DB and executes every time the page is visited. **Answer:** stored XSS
persists; fix with output encoding plus input validation/CSP.

**Juice Shop XSS challenges** (examples): search for
`<iframe src="javascript:alert('XSS')">` in the search box (DOM XSS) or submit
a product review containing script markup (stored XSS, depending on version) —
the Score Board shows solved challenges. The key answer is that the app
reflects/stores HTML unsanitized in the relevant sink; exploit impact includes
token theft (localStorage JWT in Juice Shop) and arbitrary actions.

**Fixes:** context-aware output encoding (HTML/attribute/JS/URL), input
validation/allow-lists, Content Security Policy, `HttpOnly` cookies, framework
auto-escaping, sanitize stored rich text, and never trust `innerHTML`.

## 5. Recon tools and supporting-service exercises

- `nmap -sV juice-shop dvwa wireshark ldap mysql telnet` from the attacker shows
  exposed services/versions on the lab network.
- `gobuster dir -u http://dvwa -w /usr/share/wordlists/dirb/common.txt` discovers
  DVWA paths (e.g. `login.php`, `setup.php`, `vulnerabilities/`).
- `nikto -h http://dvwa` reports web server headers/misconfigurations.
- LDAP: `ldapsearch -x -H ldap://ldap -b dc=example,dc=org` explores the OpenLDAP
  practice directory.
- Telnet: `telnet telnet 23` demonstrates cleartext login banners; in Wireshark
  on the same network you can see why telnet is obsolete.
- MySQL: connect with `user`/`userpassword` to `mysql:3306`/host `13306` and
  inspect `exampledb`.
- Ubuntu desktop (`http://localhost:6080`) and Wireshark (`http://localhost:3000`)
  both use **analyst / labpass**; unauthenticated requests return 401.

## 6. Ethics and defences (full answers)

- Only test applications you own or have explicit written authorization to
  test. Both apps here are intentionally vulnerable and isolated.
- Authorization matters even for "just checking" a URL parameter; unauthorized
  SQLi/XSS is a crime in most jurisdictions.
- Defences that beat injection generally:
  1. Parameterized queries / safe ORM APIs (SQLi).
  2. Contextual output encoding + CSP + sanitization (XSS).
  3. Least-privilege database accounts and segmented networks (limit blast radius).
  4. Secure cookies (`HttpOnly`, `Secure`, `SameSite`) and short-lived tokens.
  5. WAF is only a speed bump; fix the code.

## 7. Automated answer extraction
```bash
./scripts/solve-labs 7
```
The solver starts the stack, initialises DVWA's database, logs in as
`admin/password`, verifies low-security SQLi and reflected XSS, probes Juice
Shop's version and SQLi login, checks Wireshark authentication, and writes
`answers/week7.json`.
