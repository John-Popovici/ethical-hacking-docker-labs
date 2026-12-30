# Week 12: Social Engineering — Phishing Mitigation Lab

## What this lab is
A safely contained **phishing-simulation** stack (GoPhish + MailHog) on an
isolated Docker network `phish_net` (`172.27.0.0/24`). You build and launch a
simulated "IT password expiry" campaign against three fictional employees,
then switch to the defender seat and learn to spot every phishing indicator in
the delivered email. **No real email ever leaves the host and no real
credentials are collected.**

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 12
LAB_WEEK=12 ./start.sh     # direct (leading zero 012 also works)
make run-week12            # headless start
```
Only one lab runs at a time; the launcher stops other labs first.

## Access points
| Service | Host address | Notes |
|---|---|---|
| GoPhish admin UI | `https://localhost:13333` | self-signed HTTPS; username `admin`; password is generated on first start and printed to the log |
| MailHog inbox (simulated victim) | `http://localhost:18025` | catch-all inbox; every simulated message lands here |
| MailHog SMTP | `172.27.0.11:1025` (internal) / host `localhost:11025` | GoPhish sends only to `mailhog:1025` inside `phish_net` |
| GoPhish phish/landing server | `http://172.27.0.10` (internal only) | reachable from `week12-attacker` |
| Attacker shell | `week12-attacker` | `connect` in launcher, or `docker exec -it week12-attacker bash` |

### Recover the GoPhish admin password
GoPhish generates a random password on first start (it is **not** `admin/admin`):
```bash
cd labs/week12
docker compose logs gophish | grep "Please login"
```
Log in as `admin` with that password. GoPhish then forces a **Reset Your
Password** screen; choose a new password (for example `LabPassw0rd!2026`).
The lab is disposable — `docker compose down` and a fresh start generates a new
password.

## Quick start (the complete steps are in LAB-GUIDE.md)
1. Start the stack (`./start.sh`, choose 12, type `connect`).
2. Log in to GoPhish, reset the generated password, and open MailHog.
3. Create Sending Profile `mailhog-relay`, Landing Page `acme-sso`, Email
   Template `it-password-expiry`, Group `staff`, and Campaign
   `password-expiry-sim` using the templates in `templates/`.
4. Launch the campaign; three simulated emails arrive in MailHog.
5. Defenders: read the raw source in MailHog and find the eight phishing
   indicators.

Automated run + answers:
```bash
./scripts/solve-labs 12
```

## Files
- `templates/sample-phish.html` — the simulated "ACME IT password expiry"
  email (GoPhish template with deliberate indicators)
- `templates/landing-page.html` — the fake ACME sign-in credential-harvest page
- `LAB-GUIDE.md` — full answers, indicator checklist, awareness checklist,
  ethics and quiz answers

## Cleanup
```bash
cd labs/week12 && docker compose down -v
# or from repo root: ./scripts/lab down 12
```

**Ethics:** Educational use only inside isolated Docker. No real phishing
delivery, no real credentials, internal networks only. Running phishing
simulations against real people or organisations without explicit **written
authorization** is illegal.
