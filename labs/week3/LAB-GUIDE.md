# Week 3 Study Guide — Traffic Analysis & Scoping (full answers)

## 1. What this lab is

You analyze captured network traffic in **Wireshark** to identify hosts,
protocols, services, anomalies, and cleartext leaks, then translate those
findings into a scoped penetration-test proposal. You also capture live traffic
between the attacker and the sample target in the isolated network
`traffic_net` (`172.30.0.0/24`).

| Host | IP | Role |
|---|---|---|
| `wireshark` | `172.30.0.2` | browser Wireshark desktop (`http://localhost:3000`, login `analyst` / `labpass`) |
| `sample-target` | `172.30.0.3` | netshoot container generating live traffic |
| `attacker` | `172.30.0.4` | Kali attacker/tshark CLI; shared captures mounted at `/caps` |

**Launch:** `./start.sh` (choose 3), `LAB_WEEK=3 ./start.sh`, or
`make run-week3`. In the launcher, `open` opens Wireshark (`http://localhost:3000`)
and `connect` gives the attacker shell (`docker exec -it week3-attacker bash`).
Only one lab runs at a time.

### Capture files (`/caps`, also host `data/caps`)
| File | Size | Format | Exercise |
|---|---|---|---|
| `ex2.cap` | 2395 bytes | NetXRay/XCP | FTP cleartext login |
| `ex3.cap` | 4295 bytes | NetXRay/XCP | repeated FTP password attempts |
| `ex4.cap` | 4408 bytes | NetXRay/XCP | TCP SYN port scan analysis |
| `ex5.dmp` | 48186 bytes | pcap | mixed browsing/HTTP/DNS/ARP traffic |
| `ex6.dmp` | 113994 bytes | pcap | suspicious IRC/HTTP/SMB traffic |

Wireshark can open all of them via **File → Open → `/caps/ex2.cap` …**.
From the attacker shell use `tshark`/`capinfos`:
```bash
capinfos /caps/ex2.cap
tshark -r /caps/ex5.dmp -q -z io,phs
tshark -r /caps/ex6.dmp -Y http.request -T fields -e http.host -e http.request.uri
```

## 2. Capture-by-capture findings (full answers)

### `ex2.cap` — FTP cleartext login (successful)
**20 packets** (ARP + TCP/FTP, 8 FTP frames) between **`10.2.0.1`** and
**`10.2.0.2`**. Protocol: **FTP** (TCP/21), plaintext. The server banner
identifies the FTP software: `Scott's FTP Server` / `BisonWare BisonFTP server
product V3.5` (stock FTP banners leak product/version).
Credentials are visible in cleartext:
- `USER fred`
- `PASS krueger`
- Server: `230 User logged in OK - Proceed`
- `QUIT` → `221 Thank you for visiting my FTP site.`

**Finding:** FTP sends username/password and commands in cleartext; an attacker
on the path can sniff credentials. Use FTPS/SFTP, not plain FTP.

### `ex3.cap` — FTP password guessing (failed)
**36 packets** (20 FTP frames), same `10.2.0.1`/`10.2.0.2` hosts and FTP
service (`fred`, BisonFTP banner). The capture shows repeated
`USER fred` + `PASS <guess>` attempts with `530 Incorrect password - Not
logged in`:
- passwords tried: `crueger`, `kooger`, `couger`, `mooger`
- followed by `QUIT` and `221`.

**Finding:** repeated 530 responses against one username indicate an online
brute-force/dictionary attempt; the capture shows failures (account/correct
password not found here). Detection: alerts on many failed FTP logins from one
source; mitigation: strong passwords, rate limiting/lockout, MFA where
possible, disable FTP/use SFTP, IDS rules.

### `ex4.cap` — TCP SYN port scan
38 packets, all TCP, between **`10.1.0.2`** (scanner) and **`10.1.0.1`**
(target). The scanner sends SYN packets from a series of increasing source
ports to destination ports 1, 2, 3, 4, ... 12, then 34–45 etc.
- Most ports answer **RST, ACK** → closed.
- Ports **7/tcp** and **9/tcp** answer **SYN, ACK** → open services (echo/discard
  style simple TCP servers).
- No full three-way handshakes are completed after SYN/ACK (the scanner resets/
  doesn't follow through) → classic **half-open SYN scan** (`nmap -sS` style)
  from `10.1.0.2` against `10.1.0.1`.

**Finding:** reconnaissance/port-scanning activity; sequential port probes from
one host and RST/SYN-ACK pattern. For scope: include scanner host `10.1.0.2`
and target `10.1.0.1` only if the client owns/authorizes that subnet; otherwise
it is evidence of an attacker/monitoring event to investigate. Detection:
alert on many SYNs/RSTs from one source; mitigation: firewall/IDS, minimize
open ports, rate-limit.

### `ex5.dmp` — mixed web browsing traffic (benign)
265 packets. Internal host **`172.17.8.66`** communicates with public web
servers; DNS server **`4.2.2.1`** (and gateway/ARP around `172.17.200.1/.2`).
Main protocols: **ARP, DNS, TCP, HTTP**.
Visible HTTP conversations include:
- `161.58.73.170` — `www.packet-level.com` (many GETs for pages/images,
  HTTP/1.0 200/304)
- `207.46.249.61` — `windowsupdate.microsoft.com` / `download.windowsupdate.com`
  (`GET /qmgr/rel1083.11/x86/en/Drizzle.cab`, `/ident.cab` — Windows Update)
- `208.38.50.34` — `www.essentialtalk.com` (`GET /popUp.js`, images, CSS)
- User-Agent seen: `Mozilla/4.0 (compatible; MSIE 5.5; Windows NT 5.0)` and
  `Progressive Download` (BITS/Windows Update).

**Finding:** normal web browsing/Windows Update-style HTTP traffic to several
public hosts. Useful for scoping: third-party public destinations are likely
out-of-scope; internal host `172.17.8.66` and its egress behavior are in-scope
if the client owns that subnet. HTTP is cleartext (URLs/headers visible).

### `ex6.dmp` — suspicious/compromised-host traffic (malware indicators)
514 packets. Internal host **`172.16.1.10`** communicates with many external
hosts. Protocols include **DNS, HTTP, IRC (TCP 6667), SMB (445), and others**.
Key findings:
- **IRC C2-style traffic** to `69.64.34.124:6667`: cleartext credentials/ident
  - `USER ghmfeirsfnw 0 0 :damn-0262937047`
  - `PASS l0m3za`
  - `USERHOST damn-0262937047`
- **Suspicious executable download** over HTTP from `216.127.33.119`
  (`ysbweb.com` / `www.ysbweb.com`):
  `GET /ysb/exe/ysbinstall_1000489_3.exe` and
  `GET /ist/scripts/ysb_exe.php?account_id=1000489&user_level=3`.
- DNS traffic to `68.164.173.62` includes lookups for `www.ysbweb.com`,
  `ysbweb.com`, and **`uld3r.q8hell.org`** (suspicious domain); connections also
  go to `68.164.194.35`, `68.45.134.187`, `67.38.252.160`, `216.127.33.119`,
  `69.64.34.124`; SMB/port 445 probes from external `63.144.115.50` to
  `172.16.1.10:445` (and TFTP, DCERPC, NNTP, NetBIOS activity) — scanning/
  lateral attempts. TFTP is UDP 69 and carries binary data; DCERPC/SMB pipes and
  NNTP also appear in the protocol hierarchy.
- `172.16.1.10` also has activity to `207.46.196.46`, `80.167.183.40`,
  `216.155.193.156`, `80.67.66.62`, etc.

**Finding:** indicators of compromise: compromised internal host
`172.16.1.10` using IRC bot credentials and downloading an executable from
`ysbweb.com` (`216.127.33.119`), plus external SMB probing. Cleartext
protocols leak credentials. Recommended immediate scope: isolate/inspect
`172.16.1.10`, block IOCs, preserve captures; include internal host in testing
but treat third-party public IPs as out-of-scope for active scanning.

## 3. Live capture exercise

1. Open **http://localhost:3000**; log in with `analyst` / `labpass` (HTTP basic
   auth; without credentials the page returns 401).
2. Select the lab interface (usually `eth0`) and start capture.
3. From the attacker shell generate traffic to the sample target:
   ```bash
   ping -c 4 172.30.0.3
   nc -zv 172.30.0.3 1-100 || true
   ```
   (or from the host `docker exec -it week3-target nmap -sV 172.30.0.4`).
4. Stop capture and filter `icmp` or `ip.addr == 172.30.0.3`.

**Expected answers:** see ICMP echo requests/replies between attacker
`172.30.0.4` and target `172.30.0.3`; capture container has `NET_ADMIN` +
`NET_RAW` capabilities (not privileged) so `dumpcap` can capture; the browser
desktop requires authentication by default.

## 4. Useful Wireshark/tshark filters
Wireshark authentication check: `curl -s -o /dev/null -w '%{http_code}' http://localhost:3000/`
returns **401** without credentials and **200** with `-u analyst:labpass`.
- FTP commands/creds: `ftp`, `ftp.request.command == "USER"` /
  `"PASS"`, or Follow → TCP Stream.
- HTTP: `http.request`, `http.host`, `http.request.uri`.
- DNS: `dns.qry.name`.
- Find cleartext passwords: display filter `ftp.request.command == "PASS"` or
  follow TCP streams of telnet/FTP/IRC.
- Conversations/endpoints: **Statistics → Conversations** / **Endpoints**;
  tshark `-q -z conv,tcp`, `-z io,phs`.
- Export objects: **File → Export Objects → HTTP**.

## 5. Scope and proposal (model answers)

Based on the captures and client briefing (Acme-style engagement), a defensible
scope/proposal:

**In-scope (example)**
- Internal host `172.17.8.66` (client workstation subnet) — web egress analysis
- Internal host `172.16.1.10` (suspected compromised host) — forensic review and
  controlled validation in the authorized subnet `172.16.1.0/24`
- Lab/owned services and FTP/HTTP/IRC endpoints that the client owns/controls
  (confirm actual asset list with client before active testing)

**Out-of-scope**
- Third-party public hosts (`161.58.73.170`, `207.46.249.61`, `ysbweb.com`
  `216.127.33.119`, `69.64.34.124`, Microsoft update, etc.) — do not scan/attack
  third parties; only analyze existing capture data
- Any production system not explicitly listed in written authorization
- Denial-of-service, destructive data modification, or persistence

**Rules / proposal points**
- No DoS; passive analysis first; active scanning only with written
  authorization and agreed windows; immediately report critical findings
  (cleartext FTP credentials, suspected malware/IRC C2) to the client contact;
  handle captured credentials/evidence confidentially and delete at closeout.
- Deliverables: findings summary (hosts/protocols/anomalies), evidence
  screenshots/tshark output, risk ranking, remediation recommendations (replace
  FTP with SFTP/FTPS, segment/isolate infected host, block IOCs, enforce
  encrypted protocols, monitoring for brute force), and scope assumptions.

**Ethics:** analysis only — do not actively attack third-party IPs seen in the
captures; document assumptions; evidence handling per RoE.

## 6. Automated answer extraction
```bash
./scripts/solve-labs 3
```
The solver starts the stack, runs `tshark` over `/caps/ex2.cap`–`ex6.dmp`,
extracts packet counts, protocols, IP endpoints, HTTP requests, FTP commands,
and DNS queries, checks Wireshark auth, and writes `answers/week3.json`.
