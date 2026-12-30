# Rules of Engagement — Worked Example (Acme Logistics)

This is a **completed model RoE** for the fictional Acme Logistics engagement
described in Week 2. It shows what a filled-in Rules of Engagement looks like
for exam study; it is not a blank template. Real engagements should replace
the fictional names/dates and have both parties review and sign.

## 1. Engagement Summary

| Field | Value |
|---|---|
| Client (organization) | Acme Logistics |
| Client primary contact | Jordan Lee, IT Security Manager (fictional) |
| Testing firm / tester(s) | Example Security Consulting — Alex Rivera (lead) |
| Engagement type | Grey-box web/network assessment |
| Engagement objective | Identify exploitable weaknesses in Acme's public web applications and agreed internal warehouse segment before the holiday period, and provide a prioritized remediation report |
| Start / end window | 2026-01-12 09:00 through 2026-01-30 18:00 local |
| Reference authorization letter | Signed authorization letter dated 2026-01-05, signed by Acme COO |
| Master services agreement ref. | MSA-2026-014 (NDA included) |

**Objective in plain language:** Prove whether an external attacker could gain
unauthorized access to Acme's public web applications and demonstrate business
impact using safe, reversible proof, then report fixes before the holiday peak.

## 2. In-Scope Systems, IPs, and Services

| # | Hostname / IP range | Service / port | Notes |
|---|---|---|---|
| 1 | `www.acme-logistics.example` | HTTP/HTTPS (80/443) | Public marketing site |
| 2 | `portal.acme-logistics.example` | HTTP/HTTPS (80/443) | Customer portal |
| 3 | `warehouse-app.acme-logistics.example` | HTTPS (443) | Internal warehouse app, grey-box account supplied |
| 4 | `10.20.30.0/24` (warehouse lab VLAN only) | TCP scan of agreed hosts | Only hosts listed in Appendix A; provided by client |
| 5 | Warehouse Wi-Fi test SSID `ACME-TEST` in Warehouses A/B/C | Wi-Fi association/auth tests | Testing window 22:00–05:00 local |

Every asset above is owned/controlled by Acme Logistics or Acme has provided
written permission from the asset owner.

## 3. Out-of-Scope Systems and Actions

| # | Out-of-scope asset or action | Reason |
|---|---|---|
| 1 | Globex Cloud databases/infrastructure and any third-party SaaS | Owned by third party; not authorized by client |
| 2 | Production warehouse app during business hours (09:00–17:00) | Business availability risk |
| 3 | Real employee phishing/social engineering, physical entry/tailgating | Excluded from this engagement; requires separate written authorization |
| 4 | Any IP/host/service not listed in §2 or Appendix A | Default-deny scope |
| 5 | Denial-of-service, destructive payloads, ransomware, persistence beyond minimal proof | Prohibited by §5 |

If an out-of-scope asset is discovered reachable: stop, do not interact further,
record the observation, and notify the client contact.

## 4. Permitted Techniques

| Technique | Status | Conditions |
|---|---|---|
| Passive reconnaissance (OSINT, DNS, certificate transparency) | Allowed | During engagement window; no active contact with third parties |
| Port scanning (`nmap -sS/-sT`, `-sV`) | Allowed | Non-disruptive rate; -T3/-T4 max; notify before full range scans |
| Vulnerability scanning (Nikto/OpenVAS/Nessus) | Allowed with notice | Schedule 24h in advance; no DoS templates |
| Web app testing (SQLi, XSS, directory brute force) | Allowed | Only in-scope hosts; rate-limited; use test accounts; do not dump real customer PII |
| Credential brute force against authorized services | Allowed with notice | Only accounts/test SSIDs listed in Appendix A; max 5 attempts/min |
| Offline password/hash cracking of captured lab/test material | Allowed | Only material obtained within scope; no real staff credentials |
| Exploitation to demonstrate impact | Allowed | Reversible proof only (e.g., benign marker/read of a single test record) |
| Post-exploitation on authorized systems | Allowed with notice | Minimum necessary; no persistence beyond session; log all commands |

**Testing windows:** High-impact tests (vulnerability scans, brute force,
exploitation) only **22:00–05:00 local, Monday–Thursday**. Passive/read-only
checks may run 09:00–17:00. Stop immediately on unexpected outage or impact.

## 5. Prohibited Actions
- **Denial-of-Service / DDoS** — no volumetric, resource-exhaustion, or
  destructive testing.
- **Social engineering of real staff** — no phishing/vishing/pretexting without
  separate explicit authorization (Week 12 is a fictional isolated lab only).
- **Physical intrusion / tailgating** — not authorized.
- **Malware, ransomware, persistent backdoors** beyond minimal proof.
- **Accessing, copying, or exfiltrating real customer/employee data** — use
  synthetic/test records; never dump production PII to prove a bug.
- **Modifying/deleting production data** — benign reversible marker only and
  log it.
- **Attacking third parties** (Globex, payment processors, SaaS vendors).
- **Sharing engagement data** outside named testers and client contact; store
  encrypted at rest.
- **Continuing after unexpected impact** — stop and notify per §6.

## 6. Reporting Cadence and Communication

| Item | Detail |
|---|---|
| Primary non-urgent channel | Email to `security@acme-logistics.example` and Slack bridge `#acme-pentest` |
| Status update frequency | Daily by 17:00 local |
| Status update recipient | Jordan Lee (client), Alex Rivera (lead tester) |
| Draft report due | 2026-02-04 |
| Final report due | 2026-02-11 |
| Report format | PDF + encrypted CSV findings appendix |
| Severity scale | CVSS v3.1 |
| Re-test of fixes included | Yes — within 30 days of final report, limited to reported findings |

Each status update states: what was tested, what was found, observed impact,
and planned next steps.

## 7. Emergency Contacts and Incident Response

| Priority | Name (fictional) | Role | Phone | Email |
|---|---|---|---|---|
| 1 | Jordan Lee | IT Security Manager | +1-555-0100 | jordan.lee@acme-logistics.example |
| 2 | Priya Shah | On-call Operations Lead | +1-555-0101 | priya.shah@acme-logistics.example |
| 3 | Alex Rivera | Lead tester | +1-555-0199 | alex.rivera@example-security.example |

**Emergency steps:** 1) stop all active testing; 2) call priority-1 contact
and follow up in writing; 3) document timestamp, action, affected system,
observed impact; 4) do not attempt to fix/hide anything without instruction;
5) preserve logs/screenshots for incident review.

## 8. Data Handling and Closeout
- All client data is stored encrypted at rest on tester-controlled media only.
- No client data goes to personal devices/cloud accounts or outside named
  testers.
- At closeout, all client data, captured credentials, and tooling artifacts
  are securely deleted within **14 days**, with written deletion confirmation.
- Findings are reported responsibly to the client first, with an agreed
  remediation window before any external disclosure.

## 9. Signatures (fictional example)

| Role | Name | Signature | Date |
|---|---|---|---|
| Client authorized signer | M. Chen, COO (fictional) | /s/ M. Chen | 2026-01-05 |
| Client technical contact | Jordan Lee | /s/ J. Lee | 2026-01-05 |
| Lead tester | Alex Rivera | /s/ A. Rivera | 2026-01-05 |
| Testing firm authorized signer | S. Patel, Director | /s/ S. Patel | 2026-01-05 |

> An RoE is the document that proves you had permission: target, techniques,
> people, and time window. Keep the signed copy.
