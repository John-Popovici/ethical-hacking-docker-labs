# Week 12 Study Guide — Social Engineering: Phishing Mitigation (full answers)

> **INTERNAL LAB ONLY.** This simulation runs entirely inside an isolated
> Docker network (`phish_net`, `172.27.0.0/24`). MailHog is a catch-all inbox on
> this host; no real email leaves the lab, no real credentials are collected.
> Using GoPhish or any phishing technique against real people or organisations
> without explicit written authorization is a crime.

## 1. What this lab is and why it matters

GoPhish is a phishing-simulation framework used by authorized security teams to
measure and improve human-layer defences. MailHog is a fake SMTP + web inbox
that captures every message so the simulation never touches real mail.

You will:
1. Operate GoPhish: recover its generated password, reset it, and create a
   Sending Profile, Landing Page, Email Template, Group and Campaign.
2. Deliver three simulated emails that land only in MailHog.
3. Switch to the defender view: read the raw email headers/HTML and identify
   the classic phishing indicators.
4. Turn those findings into an awareness checklist and defensible ethics
   answers.

Network layout:

| Container | IP | Role | Host access |
|---|---|---|---|
| `week12-gophish` | `172.27.0.10` | GoPhish admin :3333 (HTTPS) and phish/landing server :80 | admin `https://localhost:13333`; phish server internal only |
| `week12-mailhog` | `172.27.0.11` | SMTP :1025, web UI/API :8025 | `http://localhost:18025`, SMTP `localhost:11025` |
| `week12-attacker` | `172.27.0.2` | Kali base for payload craft / victim simulation | `docker exec -it week12-attacker bash` |

## 2. Launch and log in

From the repo root:
```bash
./start.sh              # choose 12, then type connect in the launcher
# or:
LAB_WEEK=12 ./start.sh
```

Recover GoPhish's random first-start admin password from the container log:
```bash
cd labs/week12
docker compose logs gophish | grep "Please login"
```
The log line looks like:
`Please login with the username admin and the password <random>`.

Open `https://localhost:13333` (accept the self-signed certificate warning).
Log in as username **`admin`** and the generated password. GoPhish immediately
redirects to **Reset Your Password**; set a new password (e.g.
`LabPassw0rd!2026`) and click Save Password. You are now logged in to the
dashboard.

MailHog inbox: `http://localhost:18025`.

**Answer:** GoPhish's first-start password is not `admin/admin`; it is random
and printed to `docker compose logs gophish`. Only after logging in does it
force you to choose a new password.

## 3. Build the simulation (attacker view)

Use GoPhish UI or the equivalent API values below. The full exact fields were
verified against GoPhish 0.12.1.

### 3.1 Sending Profile — `mailhog-relay`
GoPhish → **Sending Profiles** → *New Profile*:
- **Name:** `mailhog-relay`
- **Interface Type:** `SMTP`
- **From:** `security@acme-corp-secure.com` — **plain email address only**.
  GoPhish rejects `Display Name <addr>` in this field.
- Add a **custom header** `From: ACME IT Service Desk <security@acme-corp-secure.com>`
  to create the spoofed display name in the delivered message.
- Add a **custom header** `Reply-To: admin-reset@protonmail.com` (deliberate
  mismatch indicator).
- **Host:** `mailhog:1025` (resolves inside `phish_net`; use `mailhog:1025`, not
  localhost)
- **Username / Password:** leave blank — MailHog requires no authentication.
- **Ignore certificate errors:** enabled (plain SMTP to MailHog).
- Optional test: *Send Test Email* to `test@acme.com`; it appears in MailHog.

**Answers:** From address = `security@acme-corp-secure.com`; display name via
custom `From` header = `ACME IT Service Desk <security@acme-corp-secure.com>`;
Reply-To = `admin-reset@protonmail.com`; SMTP host `mailhog:1025`.

### 3.2 Landing Page — `acme-sso`
GoPhish → **Landing Pages** → *New Page* → **Source** tab: paste the contents
of `templates/landing-page.html`; set **Name** `acme-sso`; **Capture
Credentials** and **Capture Passwords** enabled; **Save**.

**What it is:** a fake "ACME - Sign in" page containing a form with username,
password and the hidden `rid` value `{{.RId}}`. Any submitted credentials are
recorded in the Campaign results ("Submitted Data"). This is the
credential-harvest page.

### 3.3 Email Template — `it-password-expiry`
GoPhish → **Email Templates** → *New Template* → **Import Email**: paste
`templates/sample-phish.html`; click **Import Template** (it extracts the
subject from `<title>`), set **Name** `it-password-expiry`, **Save**.

**Answer — subject:** `Action Required: Password Expires in 24 Hours`.

**What the template variables do:**
- `{{.FirstName}}` — mail-merged recipient first name (personalisation does
  not prove legitimacy).
- `{{.URL}}` — the phishing link; expands to the campaign URL plus `?rid=...`
  (e.g. `http://172.27.0.10?rid=...`), a bare internal IP rather than a real
  ACME domain.
- `{{.Tracker}}` — a transparent 1x1 tracking pixel loaded from
  `http://172.27.0.10/track?rid=...`; loading it registers an "Email Opened"
  event.

### 3.4 Group — `staff`
GoPhish → **Users & Groups** → *New Group* named `staff`; add three fictional
employees (Import CSV or Add):
- Alex Taylor — `alex.taylor@acme.com`
- Jamie Rivera — `jamie.rivera@acme.com`
- Casey Morgan — `casey.morgan@acme.com`

### 3.5 Campaign — `password-expiry-sim`
GoPhish → **Campaigns** → *New Campaign*:
- **Name:** `password-expiry-sim`
- **Email Template:** `it-password-expiry`
- **Landing Page:** `acme-sso`
- **Sending Profile:** `mailhog-relay` (the URL field in some versions is not
  shown separately; the template's `{{.URL}}` resolves to the GoPhish phish
  server)
- **URL:** `http://172.27.0.10` (the internal GoPhish phish server; it is not
  published to the host)
- **Launch Date:** now; **Groups:** `staff`
- Click **Launch Campaign**.

**Expected:** three messages appear in MailHog at `http://localhost:18025`;
the Campaign Dashboard shows 3 emails sent. Each message's link has a unique
`rid` (for example `http://172.27.0.10?rid=ABC123`).

## 4. Simulate a victim (from the attacker container)

The host browser cannot reach the internal `172.27.0.10`, so simulate the
victim click from `week12-attacker`. Get a real `rid` from a delivered message
in MailHog (or the campaign results).

```bash
docker exec -it week12-attacker bash   # or type connect in the launcher

# 1) Open the link (records a click and returns the landing page)
curl -sS "http://172.27.0.10/?rid=<RID>" | head

# 2) Load the tracking pixel (records Email Opened)
curl -sS "http://172.27.0.10/track?rid=<RID>" -o /dev/null

# 3) Submit fake credentials to the landing form (records Submitted Data)
curl -sS -X POST \
  --data "username=alex.taylor@acme.com&password=LabTest123%21&rid=<RID>" \
  "http://172.27.0.10/?rid=<RID>" -o /dev/null
```

**Expected results after simulating one victim:**
- Emails Sent: **3**
- Emails Opened: at least **1** (from `/track` or opening the message)
- Links Clicked: at least **1** (from the `/?rid=` request)
- Submitted Data: **1** (the fake credentials post)
- Error / Bounced: **0**

**Answer to "which single metric best predicts whether a credential was
actually stolen?"** **D — Submitted Data.** Opens/clicks show exposure, but
submitted data proves a user entered credentials.

## 5. Defender view — the eight phishing indicators

Open a delivered message in MailHog and switch to **Source** (raw headers +
HTML). For the template in this lab, the answers are:

1. **Spoofed display name** — `ACME IT Service Desk` appears as the friendly
   From name (custom From header), while the actual address is
   `security@acme-corp-secure.com`. The brand name is not proof of identity.
2. **Lookalike From domain** — `acme-corp-secure.com`, a lookalike of the
   fictional real domain `acme.com`; the domain was registered by someone other
   than ACME. Check the domain carefully, not just the display name.
3. **Mismatched Reply-To** — `admin-reset@protonmail.com`, a free webmail
   address unrelated to the claimed corporate sender. Replies would go to the
   attacker.
4. **Urgency / fear** — "due to expire **within 24 hours**" and "avoid having
   your email, files, and VPN access **suspended**". Pressure to act quickly is
   a social-engineering lever.
5. **Link text vs href mismatch** — visible link text resembles
   `secure.acme.com/verify`, while the actual `href` is `http://172.27.0.10?rid=...`
   (a bare internal IP) or a lookalike domain. Hover/inspect before clicking.
6. **Tracking pixel** — an invisible 1x1 `<img>` with
   `src="http://172.27.0.10/track?rid=..."` (from `{{.Tracker}}`). Loading it
   tells the sender the email was opened and which recipient opened it.
7. **Credential-harvest page** — the link leads to a fake "ACME - Sign in" form
   (`landing-page.html`) that asks for corporate username/password and posts
   them to GoPhish, not a legitimate SSO domain.
8. **Branding/spelling errors** — the typo **"Verifcation"** (instead of
   Verification) and inconsistent **© 2025 AcmeCorp Security Operations**
   copyright/footer branding. Real corporate comms are proof-read and
   consistent.

**Tally:** 8 of 8 indicators are present in this template. An email with three
or more of these tells is almost certainly **PHISHING**.

Other raw-source details you can cite: `X-Mailer: gophish`; `Return-Path`
uses the lookalike sender; `Message-Id` is generated by GoPhish; the HTML
quoted-printable body contains the tracker image and internal link.

## 6. Build a one-page awareness checklist (model answers)

Five plain-language rules a non-technical colleague can follow:
1. **Slow down:** urgent threats ("account closes in 24 hours") are a red
   flag; verify through a separate known channel (phone/Teams/in person).
2. **Check the real address and domain:** hover the sender/link and read the
   actual email domain and URL; lookalike domains are common.
3. **Never enter your password from an email link:** navigate to the known
   company portal/app yourself; do not trust a login page reached via a link.
4. **Report suspicious mail:** use your organization's Report Phishing button
   or forward to the IT/security team; don't reply or click.
5. **Remember personalisation is not proof:** attackers can know your name,
   department, or role — that does not make a message legitimate.

**Bonus technical controls:** MFA/passkeys, DMARC/SPF/DKIM enforcement,
external-sender banner warnings, link rewriting/link isolation, email
filtering and phishing simulation training.

## 7. Ethics — full answers

Mark each scenario LEGAL or ILLEGAL:
| Scenario | Answer |
|---|---|
| Running this lab's GoPhish against the fictional MailHog inbox | **LEGAL** (isolated fictional simulation) |
| Sending the sample phish to your own personal email to "test" it | **ILLEGAL/without authorization** — it contacts real external mail providers and is outside the isolated lab |
| Running a phishing simulation for your employer with written authorization | **LEGAL** (authorized scope and targets) |
| Phishing a coworker as a prank | **ILLEGAL/unauthorized** — no written authorization/consent |
| Buying a real phishing kit and emailing random people | **ILLEGAL** (fraud/unauthorized access/spam) |
| Using these skills to teach colleagues how to spot phishing | **LEGAL** (defensive awareness education) |

**What would you do?** Manager asks you to "just quickly phish the whole
company, no paperwork". **Answer: C — refuse until there is written
authorization and a clear scope.** A manager's verbal request is not written
authorization from the organization; you need defined targets, dates,
data-handling rules, and an approved plan.

## 8. Quick quiz — answers
1. **B** — MailHog acts as a catch-all inbox that keeps every message inside
   the lab.
2. **C** — a mismatched Reply-To to `something@protonmail.com` on a
   "corporate" email is a phishing sign.
3. **B** — `{{.Tracker}}` inserts a 1x1 image that registers an "open".
4. **False** — personalising an email with your first name does not prove it
   is legitimate.
5. **B** — written authorization before running a phishing simulation against
   any real person or mailbox.

## 9. Automated answer extraction
```bash
./scripts/solve-labs 12
```
The solver starts the stack, scrapes the generated admin password from the
GoPhish log, logs in through the web UI + forced password reset, reads the API
key, creates the SMTP profile/page/template/group/campaign via GoPhish's API,
launches the campaign, verifies 3 messages in MailHog, simulates a victim
click/open/form submit, extracts dashboard metrics, and saves everything to
`answers/week12.json`.
