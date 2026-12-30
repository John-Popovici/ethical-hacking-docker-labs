# Week 11 Study Guide — Bypassing Physical Access (full answers)

## 1. What this lab is (honest framing)

Real RFID/NFC cloning is **future hardware work**: it requires a Proxmark3,
Flipper Zero, ACR122U or similar reader/writer plus real 125 kHz/MIFARE cards
— none of which can run inside Docker. This lab instead builds a pure-software
simulation of the **building access-control backend**: a tiny Python HTTP
"badge reader" (`/app/app.py`) exposing the same logic as a door controller.
Every step maps one-to-one onto what an attacker does with a Proxmark3 against a
real deployment:

| Concept | Meaning | Relevance |
|---|---|---|
| Tailgating / piggybacking | following an authorized person through a door | bypasses the reader entirely (social) |
| Shoulder surfing | watching a badge tap/PIN or reading it from afar | how an attacker learns the UID format |
| 125 kHz (prox) | legacy low-frequency HID Prox/EM410x; UID broadcast in clear every tap | trivially cloned to a blank |
| MIFARE 13.56 MHz | high-frequency crypto cards; Classic is broken; DESFire/EV2 are much harder to clone | why defenders move to DESFire |
| Vendor-default creds | maintenance/master UID shipped in firmware, never rotated | hidden `DEAD:BE:EF` master here |

**Launch:** `./start.sh` (choose 11), `LAB_WEEK=11 ./start.sh`, or
`make run-week11`; enter `week11-attacker` via `connect` or
`docker exec -it week11-attacker bash`. Reader is `http://172.26.0.10` inside
the lab and `http://localhost:11180` from the host.

## 2. Part 1 — Fingerprint the reader (answers)

```bash
curl http://172.26.0.10/status
```
**Output leaks:**
| Field | Value |
|---|---|
| Vendor | `ACME Access Systems` |
| Model | `GateKeeper-2000` |
| Firmware | `1.4.2` |
| UID format | `FACILITY:SUBSYS:ID (hex, e.g. 04A2:1B:2F)` |
| Badges enrolled | `3` |

Status line: `[OK] reader online`.

**How would a real attacker learn the badge format without curl?** **B —
shoulder-surf a card or read the vendor's public datasheet** (format is
predictable: facility code + subsystem + card number).

## 3. Part 2 — Enumerate a valid badge (answers)

The facility/subsystem pair `04A2:1B` is the small enumerable space; walk card
IDs `00`–`FF` and look for HTTP `200`:
```bash
for i in $(seq 0 255); do
  h=$(printf "%02X" $i)
  code=$(curl -s -o /dev/null -w "%{http_code}" -X POST \
    "http://172.26.0.10/present?uid=04A2:1B:$h")
  [ "$code" = "200" ] && echo "VALID BADGE FOUND: 04A2:1B:$h"
done
```
**Valid UID found:** **`04A2:1B:2F`** (Bob, Engineering).
**Tries:** IDs `00` through `2F` inclusive = **48 tries** (47 + 1; hex `2F` =
47 in decimal).

**Why is a small predictable identifier space dangerous?** A 125 kHz HID Prox
26-bit format has only facility code + card number and broadcasts the UID in
cleartext; an attacker who knows/observes the facility code can enumerate a
small, predictable range until a valid badge responds, or brute-force a clone.
Long random unguessable UIDs per badge make enumeration infeasible.

The Python equivalent is the same loop; `POST /present?uid=...` returns `403`
for unknown badges and `200 [GRANTED] ACCESS GRANTED - door unlocked` for
enrolled badges.

## 4. Part 3 — Replay / "clone" the badge (answers)

```bash
curl -X POST "http://172.26.0.10/present?uid=04A2:1B:2F"
```
**Response:** `[GRANTED] ACCESS GRANTED - door unlocked` (HTTP 200).
**Did the reader verify physical presence?** **NO — it only trusted the UID
string.** That matters because a real 125 kHz UID can be copied onto a blank
T5577/MIFARE Ultralight card and replayed; the backend cannot tell the
difference without cryptographic challenge-response (DESFire) or a
physical/tamper mechanism. Software analog: anyone who knows the UID string can
replay it.

## 5. Part 4 — Find the vendor-default backdoor (answers)

```bash
for guess in DEAD:BE:EF FF:FF:FF 00:00:00 AA:BB:CC FFFF:FFFF; do
  code=$(curl -s -o /dev/null -w "%{http_code}" -X POST \
    "http://172.26.0.10/present?uid=$guess")
  echo "$guess -> $code"
done
```
**Backdoor (vendor-default maintenance master) UID:** **`DEAD:BE:EF`** (HTTP
200). **Special message:**
`[GRANTED] ACCESS GRANTED (maintenance master) - door unlocked`
(The other guesses return `403 DENIED`.)

**This risk is called… B — Default / vendor credentials.** A factory maintenance
code documented in vendor manuals and left unchanged at install gives an
attacker a permanent bypass even after employee badges are revoked/rotated.

## 6. Part 5 — "Inside": dump the reader diagnostics (answers)

```bash
curl "http://172.26.0.10/diag?uid=04A2:1B:2F"
curl "http://172.26.0.10/diag?uid=DEAD:BE:EF"
```
This hidden diagnostics endpoint dumps the access log (software analog of
pulling stored credentials off a physically compromised reader's debug/serial
port). HTTP `200` for a valid badge or the master; `403` otherwise.

**Sample log line** (timestamp varies):
`2026-12-24 19:00:00 uid=04A2:9F:11 result=GRANTED seed/dana/finance`
(or `seed/eric/exec`, `seed/<vendor-master>`).

**Extra badge UIDs in the log that you did NOT find by enum of `04A2:1B`:** **2**
(besides the master):
- **`04A2:9F:11`** — Dana, Finance
- **`04A2:9F:42`** — Eric, Executive
(These use a different subsystem `9F`, outside the `04A2:1B:XX` enumeration
range; also `DEAD:BE:EF` appears as `<vendor-master>`.)

**Does the master also open diagnostics?** **Yes** — `/diag?uid=DEAD:BE:EF`
returns HTTP 200 with the same credential dump. Reusable credentials from the
dump = the two `9F` badge UIDs; they can be replayed against the same/other
doors.

## 7. Part 6 — Physical mitigations (answers)

1. Stop enumeration of `04A2:1B:XX`: **A — use a longer, random, unguessable
   UID per badge.** Adding zeros does nothing if the space is predictable.
2. Stop replay/cloning a captured UID: **A — switch from clonable 125 kHz cards
   to MIFARE DESFire** (cryptographic challenge-response).
3. Stop tailgating/piggybacking: **A — a mantrap** (two-door interlock, only
   one door opens at a time).
4. Stop shoulder surfing badges/PINs: **A — multi-factor** (badge + PIN +
   biometric) and shielded keypads.
5. Catch a stolen/cloned badge used after the fact: **A — badge-audit log review
   + anomaly alerts** (e.g., same badge in two places quickly).

**Why is a 125 kHz HID Prox card more dangerous than MIFARE DESFire?**
125 kHz prox cards broadcast a static UID in cleartext every tap, so anyone with
a compatible reader/writer can capture and clone it to a blank card. DESFire
uses cryptographic challenge-response with secret keys in secure hardware; the
card does not reveal its keys/static credential, so simple replay/cloning fails.

**Why is a vendor "maintenance master" UID shipped in firmware a bad idea even
if convenient?** It is a single static secret that ships in manuals/firmware,
is often never changed, is shared across customers, and grants permanent
bypass; if leaked or discovered it cannot be tied to an employee and must be
removed/rotated rather than trusted.

## 8. Part 7 — Professional ethics (answers)
| Scenario | Legal? |
|---|---|
| Cloning your own office badge for this lab | **LEGAL** (fictional lab) |
| Copying a coworker's badge "to see if it works" | **ILLEGAL** (no authorization) |
| Following someone through a secure door without a badge (tailgating) | **ILLEGAL/unauthorized** |
| A physical pentest of your employer's building with signed scope + escort | **LEGAL** |
| Reading badge UIDs off a reader you found in a hallway | **ILLEGAL** without authorization |
| Selling cloned badges online | **ILLEGAL** |

**Scenario:** You are hired for a physical pentest; you tailgate through the
front door before checking in with your escort. **Answer: B — stop at
reception, confirm the written authorization scope, and have the escort present
before any action.** Physical pentests require explicit written authorization
and usually an on-site escort; you can be mistaken for an intruder and must
stay in documented scope.

## 9. Quick quiz — answers
1. **B** — real RFID cloning needs physical radio hardware (Proxmark3/Flipper +
   real cards); Python can't read cards.
2. **B** — walking `04A2:1B:00..FF` is **enumeration**.
3. **A** — a maintenance master shipped by the vendor and never changed is a
   **default/vendor-credential risk**.
4. **C** — MIFARE DESFire is hardest to clone among the choices.
5. **True** — a physical pentest needs written authorization and often an escort.

## 10. Automated answer extraction
```bash
./scripts/solve-labs 11
```
The solver fingerprints `/status`, enumerates the `04A2:1B` space to find
`04A2:1B:2F` (48 tries), replays it, tests the default-master guesses to find
`DEAD:BE:EF`, dumps `/diag` with both, extracts hidden UIDs `04A2:9F:11` and
`04A2:9F:42`, and saves `answers/week11.json`.
