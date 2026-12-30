# Security Policy

## What this repository is

Teaching material for an ethical-hacking course. It ships **deliberately vulnerable
targets and real offensive tooling** — DVWA, OWASP Juice Shop, a phishing framework,
exposed databases, a telnet service, and a Kali-based attacker workstation. That is
the curriculum, not an oversight.

Run it on a machine you control. Do not deploy it on anything reachable from a
network you do not own.

## Reporting a vulnerability

Open an issue at
<https://github.com/michael-borck/ethical-hacking-docker-labs/issues>.

Please report:

- Anything that lets a lab container reach the **host** or the host's network when
  it should not.
- Anything that exposes a lab service **beyond `localhost`** by default.
- Supply-chain problems: unpinned or compromised images, workflow permissions.

Please do **not** report the items in the next section — they are the exercises.

## Deliberate by design

### Vulnerable targets

| Lab | What it runs | Why |
|---|---|---|
| 4, 7 | DVWA, OWASP Juice Shop | Exploitable by design; the point of the exercise. |
| 4, 5, 7 | MySQL / MariaDB / Redis / OpenLDAP with weak configuration | Enumeration and credential-attack practice. |
| 7 | telnet on `2323` | Cleartext protocol analysis — the lesson is *why not to use it*. |
| 8, 9 | SSH targets with weak credentials | Password attacks, lateral movement, pivoting. |
| 10 | 32-bit vulnerable login service (no canary/PIE, execstack, ASLR off per-process) | Exploit development. |
| 12 | GoPhish + MailHog | Phishing simulation, entirely self-contained; no mail leaves the host. |

### Raised privileges / capabilities

| Where | Setting | Why it is required |
|---|---|---|
| Week 10 `target` | `SYS_PTRACE`, `seccomp:unconfined` | `setarch -R` / `personality(ADDR_NO_RANDOMIZE)` disables ASLR per process (not privileged and no host sysctl change); gdb attaches inside the target for the walkthrough. No `privileged`. |
| Week 1 `wireshark` | `NET_ADMIN`, `NET_RAW` | Packet capture. Verified: `dumpcap` fails with "Operation not permitted" without them. |
| Weeks 3, 7 `wireshark` | `NET_ADMIN`, `NET_RAW` | Packet capture in the browser desktop. |
| Attacker boxes | `NET_ADMIN` | Interface manipulation for scanning and traffic work. |

## Hardening that is in place

**Nothing is reachable from outside the host.** Every published port binds
`127.0.0.1` via `${LAB_BIND:-127.0.0.1}`. Override per session/site with
`LAB_BIND=0.0.0.0` only if you understand the exposure.

**The browser desktops require a login.** Weeks 3 and 7 (`linuxserver/wireshark`
and `webtop`) require HTTP authentication (`analyst` / `labpass` by default;
override with `LAB_GUI_USER` / `LAB_GUI_PASSWORD`). Week 1's Wireshark/Xpra uses
`XPRA_PASSWORD` (`wireshark` by default; override `LAB_WIRESHARK_PASSWORD`).
Put overrides in a git-ignored `.env` beside the compose file.

**External images are pinned**, by version where the project publishes one and by
digest where only a rolling tag exists. The shared base carries all attacker tools;
labs do not install packages at container start. Local target images are built from
the pinned `Dockerfile.*` files in each lab (`make build-all` / compose auto-build).

**One lab at a time.** `./start.sh`, `scripts/lab`, and `scripts/solve-labs` stop any
other running week before starting a new one; lab networks/ports are not intended to
run concurrently.

**Week 10 no longer touches the host's ASLR setting.** It runs the target under
`setarch i386 -R` (per-process personality flag) with `seccomp:unconfined` and
`SYS_PTRACE` instead of `privileged: true` + writing
`/proc/sys/kernel/randomize_va_space`. Rootless Podman works for the lab.

## Known limitations

1. **Lab networks are not isolated from the host's network.** Containers can reach
   the network the host sits on, and several labs route or pivot between segments
   (Week 9 uses two bridges; `internal: true` would break it). The `127.0.0.1`
   bindings stop anything reaching *in*; nothing stops a determined student
   reaching *out*. On a managed network, know this before a class runs.
2. **Week 1 uses the original pinned `ffeldhaus/wireshark:0.5` image** (amd64-only
   and unmaintained; fixed HAProxy TCP frontend and correct `XPRA_PASSWORD`). It has
   a hard dependency on Xpra/old base layers but is kept for fidelity with the
   original lab; on Apple Silicon it runs under amd64 emulation. The other
   Wireshark labs use the maintained `linuxserver/wireshark` image.
3. **Anyone who can run containers on a machine can act as root on it.** A container
   runtime creates containers as root and mounts host paths on request, so
   permission to use it is effectively administrative access to that machine.
   Documented runtime behaviour, not something this repository introduces. On
   shared/managed machines: accept it, constrain the runtime, reimage between
   sessions, or use rootless Podman (no root equivalence).
