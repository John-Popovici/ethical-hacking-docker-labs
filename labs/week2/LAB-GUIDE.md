# Week 2 Study Guide — Ethical and Legal Issues (full answers)

This is the docs-only week: no Docker lab, no tools, no targets. The material
is the legal and ethical foundation every later lab assumes. Every question has
a complete model answer below for exam study.

## 1. The legal framework: CFAA and authorization

### The one word that matters
The U.S. **Computer Fraud and Abuse Act (CFAA)**, 18 U.S.C. § 1030, prohibits
*intentionally* accessing a **protected computer** **without authorization**, or
**exceeding authorized access**.

- **Without authorization** — you had no right to access the system at all:
  guessed a URL, scanned an IP you do not own, used stolen credentials, or
  accessed an internal API by changing an ID in a URL.
- **Exceeding authorized access** — you had a legitimate account/permission but
  used it to reach data or systems you were not entitled to (for example an
  employee snooping on colleagues' payroll records). *Van Buren v. United
  States* (2021) narrowed this: merely violating a use policy or terms of
  service is not enough; the access must reach a specific area or data you had
  no right to obtain.

Other countries have analogues sharing the same idea: UK Computer Misuse Act
1990, Australian Criminal Code computer offences, EU Directive 2013/40/EU.

### Protected computer
The CFAA definition is deliberately broad: any computer "used in or affecting
interstate or foreign commerce or communication." In practice, essentially
every internet-connected computer is a protected computer.

### Motive and intent
The CFAA requires *intentional* access but generally does not care about your
motive. "I was just curious," "I was trying to help," and "I only looked, I
didn't change anything" are **not defences**. Responsible disclosure and
bug-bounty programs exist to create authorized, legal paths for good-faith
research.

### Consequences
- **Criminal:** misdemeanour for a first low-damage offence; felonies and
  imprisonment for damage, repeat offences, or certain motives.
- **Civil:** victims can sue for loss including response costs, damage
  assessment, and restoration.
- **Career:** loss of certifications (CISSP, CEH, OSCP), termination, and a
  permanent record that can block security jobs and clearances.

### Questions and full answers
**What single word does the CFAA turn on, and why?**
**Authorization.** It is what separates a legitimate security assessment from a
crime. Written permission names the target, allowed techniques, people, and
time window.

**What is the difference between "without authorization" and "exceeding
authorized access"?**
Without authorization means no right to access at all; exceeding authorized
access means using valid access to reach data or systems you were not permitted
to access.

**Name two real-world consequences of unauthorized access.**
Criminal prosecution/imprisonment and civil liability for losses; also loss of
certifications, employment, and security clearances.

**Why does "I was just curious" or "I was trying to help" not protect someone?**
Because liability generally attaches to intentional unauthorized access, not
benign motive; good intent does not create permission.

## 2. The engagement lifecycle (six phases)

Memorize the order and the main artefact each phase produces:

1. **Pre-engagement** — initial contact, goals, contracting, NDA and master
   services agreement (MSA); agree on test type (black-box, grey-box,
   white-box). *Artefact:* signed NDA/MSA, goal and test type.
2. **Scoping** — agree precisely which assets, IP ranges, applications,
   services, and time windows are in scope and out of scope. *Artefact:*
   asset/scope list.
3. **Rules of Engagement (RoE)** — specify *how* in-scope targets may be tested:
   allowed/prohibited techniques, communication cadence, emergency contacts,
   data handling. Signed by both sides before any testing. *Artefact:* signed
   RoE.
4. **Execution** — the actual reconnaissance, scanning, exploitation, and
   post-exploitation within the signed scope and RoE. *Artefact:*
   findings/evidence log (timestamped, evidence-grade).
5. **Reporting** — findings with severity (commonly CVSS v3.1), reproduction
   steps, business impact, and remediation; client reviews draft, final report
   delivered. *Artefact:* final report.
6. **Closeout** — optional re-test of fixes, secure deletion of all client data,
   return/destruction of credentials, lessons learned. *Artefact:* closeout /
   deletion-confirmation memo.

**Why does the lifecycle exist?** So that nothing technical happens before
legal and ethical groundwork is complete. Every later lab sits inside phase 4
(execution), assuming phases 1–3 are already done.

## 3. Professional codes of ethics

- **EC-Council (CEH):** confidentiality of gained information/knowledge,
  work only within authorization, never use skills illegally/maliciously,
  disclose conflicts of interest, maintain competence, behave professionally.
- **(ISC)² (CISSP et al.):** four canons in priority order:
  1. Protect society, the common good, necessary public trust and confidence,
     and the infrastructure.
  2. Act honorably, honestly, justly, responsibly, and legally.
  3. Provide diligent and competent service to principals.
  4. Advance and protect the profession.
  Duty to society ranks *above* duty to the client.
- **OWASP:** free/open/vendor-neutral community values, transparency,
  responsible/coordinated disclosure, security knowledge shared to make
  defenders stronger, never to enable malicious use.

**Shared duties:** authorization/scope, confidentiality, honesty and legality,
public protection over client secrecy, competence, responsible disclosure.

## 4. Case studies — model answers

### Case Study 1 — "The Helpful Researcher" (Maya / hospital patient portal)
**Verdict: illegal/unethical.** Maya accessed other patients' records without
authorization by changing an ID in an API URL. The data being easy to reach
does not change that it was unauthorized access to a protected computer; her
good intention and emailing the hospital do not undo the access. The ethical
path was to stop, avoid viewing/retaining patient data, and report the URL to
the hospital through responsible disclosure.

### Case Study 2 — "The Curious Operator" (Jordan scanning employer systems)
**Verdict: illegal/unethical outside written scope.** `scanme.nmap.org` is
explicitly set up for scanning practice, so scanning it is authorized. The
employer's servers and internal wiki were not authorized for scanning; having
a corporate account or office network connection is not permission to test
them, and stealthier flags such as `-sS` do not make unauthorized scanning
legal.

### Case Study 3 — "The Eager Bug Hunter" (Priya / retailer SQLi)
**Verdict: illegal/unethical.** The retailer had no bug-bounty program and
Priya had no authorization. Finding and exploiting SQL injection to dump user
rows was unauthorized access. Demanding payment and threatening publication
with a possible publication threat can resemble extortion. Correct path:
stop, do not exfiltrate/retain real user data, report privately to the
company's security contact if available, and only test within an authorized
program/scope.

## 5. Rules of Engagement activity — worked scope for Acme Logistics

**Given:** Acme Logistics runs public website
`www.acme-logistics.example`, customer portal
`portal.acme-logistics.example`, an internal warehouse app, employee Wi-Fi in
three warehouses, and uses third-party Globex Cloud for databases. Main office
~80 staff on corporate network. Client says do not touch production during
business hours and do not test Globex.

**In-scope assets (defensible example)**

| # | Asset | Why |
|---|---|---|
| 1 | `www.acme-logistics.example` | Owned/operated by client, public web app |
| 2 | `portal.acme-logistics.example` | Client-owned customer portal |
| 3 | Internal warehouse application (named hosts/URLs to be confirmed) | Client-owned, needs explicit host/IP list in final scope |
| 4 | Employee Wi-Fi in the three warehouses (specific SSIDs/subnets, agreed windows) | Client-owned network; test out of peak hours |

**Out-of-scope assets (defensible example)**

| # | Asset | Why |
|---|---|---|
| 1 | Globex Cloud databases/infrastructure and any third-party services | Owned by third party; client cannot authorize testing |
| 2 | Corporate office production systems during business hours (unless separately scheduled) | Client revenue/availability risk |
| 3 | Anything not named in the written authorization/scope list | Default deny: unnamed = out of scope |

**Discussion answers**
- Public website vs customer portal: both can be in scope, but the portal
  likely handles sensitive customer data and should be prioritized/limited by
  agreed testing windows; order should be explicitly agreed in scope.
- If an Acme flaw exposes Globex data: you test only Acme's in-scope system;
  do not pivot into Globex infrastructure; stop and notify Acme plus follow the
  data-handling/emergency procedure.
- Warehouses vs HQ: treat each site separately; warehouse Wi-Fi and surrounding
  networks may differ from HQ; define per-site subnets and windows.
- Testing-window wording: "Tests that could cause service interruption are
  permitted only 22:00–05:00 local time, Monday–Thursday. Read-only/passive
  tests are allowed during the engagement window 09:00–17:00. Stop immediately
  if unexpected impact occurs."

## 6. "What Would You Do?" dilemma — model answer
**Sequence: C → E → F.**
1. **C** — call the client emergency contact now, explain what you did, what
   happened, and that the app recovered.
2. **E** — document timestamp, exact request, observed outage/recovery, and
   communications in your log.
3. **F** — stop testing that application until the client confirms it is okay
   to continue.
Do not hide it (A), wait for the end (B), or deliberately reproduce it on live
production (D). The reflexive rule when impact occurs is **stop, notify,
document, and let the client decide whether to continue.**

## 7. Quick quiz — answers
1. **B** — whether you had authorization to access it.
2. **B** — using valid access to reach data/systems you were not authorized for.
3. **C** — agreeing exactly which assets, services, and time windows are in and
   out of scope.
4. **C** — securely delete it at closeout and confirm deletion.
5. **B** — protect the public, act honestly, and only do authorized work.

## 8. Ethics reflection — model answers
1. **Which duty first?** (ISC)² ranks **society/public** first; a defensible
   answer is society/public trust and infrastructure because security work can
   affect people beyond the paying client.
2. **Society vs client conflict example:** client asks you to keep a critical
   vulnerability secret to protect sales; if the public is at imminent risk,
   you should push for a disclosure deadline, escalate to the client's
   authorized contact, and follow legal/responsible-disclosure obligations;
   duty to the public can outweigh client secrecy.
3. **Why follow voluntary codes?** They establish professional
   trustworthiness, protect the public, guide decisions under pressure, and
   are cited by employers/courts as the standard of conduct; reputations and
   certifications depend on them.

## 9. Rules of Engagement worked example
See [rules-of-engagement-template.md](rules-of-engagement-template.md) for a
completed Acme Logistics Rules of Engagement model. It is a study example, not
a blank form.

## 10. Automated answer extraction (docs-only week)
```bash
./scripts/solve-labs 2
```
This prints the structured answer key above and writes `answers/week2.json`;
no containers are started.
