# Ethical Hacking Docker Labs

<!-- BADGES:START -->
[![cybersecurity](https://img.shields.io/badge/-cybersecurity-f44336?style=flat-square)](https://github.com/topics/cybersecurity) [![docker](https://img.shields.io/badge/-docker-2496ed?style=flat-square)](https://github.com/topics/docker) [![docker-compose](https://img.shields.io/badge/-docker--compose-blue?style=flat-square)](https://github.com/topics/docker-compose) [![edtech](https://img.shields.io/badge/-edtech-4caf50?style=flat-square)](https://github.com/topics/edtech) [![educational](https://img.shields.io/badge/-educational-4caf50?style=flat-square)](https://github.com/topics/educational) [![ethical-hacking](https://img.shields.io/badge/-ethical--hacking-blue?style=flat-square)](https://github.com/topics/ethical-hacking) [![kali-linux](https://img.shields.io/badge/-kali--linux-blue?style=flat-square)](https://github.com/topics/kali-linux) [![penetration-testing](https://img.shields.io/badge/-penetration--testing-blue?style=flat-square)](https://github.com/topics/penetration-testing) [![security-training](https://img.shields.io/badge/-security--training-blue?style=flat-square)](https://github.com/topics/security-training) [![vulnerability-assessment](https://img.shields.io/badge/-vulnerability--assessment-blue?style=flat-square)](https://github.com/topics/vulnerability-assessment)
<!-- BADGES:END -->

> **Part of the [Assume-Breach series](https://security.borck.education/)** — five hands-on security labs, two companion books, and a game. Browse them all at the [series hub](https://github.com/michael-borck/security-labs).

**▶ Start here: https://ethicalhacking.borck.education/** — or run `./start.sh`.

> **Using an AI assistant?** Make it a thinking partner, not an autopilot — and never run a command you
> can't explain. The series guide **[Learning with AI](https://github.com/michael-borck/security-labs/blob/main/LEARNING-WITH-AI.md)**
> shows how, including how to repeat each lab until you don't need the assistant at all.

A hands-on, self-paced ethical hacking lab series — 12 Docker-based modules you
can run anywhere. Each week has a short `README.md` (what it is + how to
launch), a full-answer `LAB-GUIDE.md` study guide (concepts, exact commands,
expected answers — no fill-in-the-blank worksheets), and an automated
`./scripts/solve-labs` extractor that runs the lab and collects the answers.

## Labs

| Week | Topic | Lab Focus | Key Tools/Services |
|------|--------|-----------|-------------------|
| 1 | Setup Docker Environment | Toolkit check + Wireshark | HAProxy, Wireshark/Xpra, Kali |
| 2 | Ethical and legal issues | Readings, model answers, RoE example | Docs only |
| 3 | Scope and proposal development | Traffic analysis | Wireshark + sample captures (`ex2`–`ex6`) |
| 4 | Reporting and engagement close out | Scanning targets | Nmap on targets, NSE, scan report |
| 5 | System and network enumeration | Enumeration | LDAP, SMB, MySQL, SNMP, netshoot |
| 6 | Password cracking | Cracking techniques | John, Hydra, SSH target |
| 7 | Web app vulnerabilities | SQLi, XSS | DVWA, Juice Shop, Wireshark |
| 8 | Privilege escalation | Escalation vectors | De-ICE S1.100 sim (web, SSH, FTP, mail) |
| 9 | Lateral movement | Pivoting | SSH/SOCKS tunnels, dual-network sim |
| 10 | Exploit development | Buffer overflows | GDB, pwntools, vulnerable 32-bit service |
| 11 | Bypassing physical access | Physical security | Access-control logic sim (RFID analog) |
| 12 | Social engineering | Phishing mitigation | GoPhish, MailHog, awareness |

## Shared base image

All labs share one Kali base image, `ghcr.io/michael-borck/ethical-base`,
built from [`base.Dockerfile`](base.Dockerfile) with the complete attacker
toolset (nmap, hydra, john, hashcat, wireshark/tshark, sqlmap, gobuster,
ldap-utils, smbclient, mysql client, snmp, enum4linux, sshpass, proxychains,
gdb, pwntools, ROPgadget, jq, …). Labs never install packages at container
start.

- **Default (online)**: `./start.sh` pulls the prebuilt image — no local build.
- **Fallback (offline, or to customise the tools)**: `make build-base` builds
  `base.Dockerfile` locally and tags it with the same name.
- CI ([`.github/workflows/build-base.yml`](.github/workflows/build-base.yml))
  builds and publishes it to GHCR on changes.

> After the first workflow run, set the package to **Public** at
> `github.com/users/michael-borck/packages/container/ethical-base/settings` so
> anyone can pull without authenticating.

## Usage — one lab at a time

**Easy launch (recommended):**
```bash
./start.sh                 # menu; chooses a week, starts it, drops you into the attacker shell
LAB_WEEK=4 ./start.sh      # jump straight to week 4 (04 also accepted)
```
The launcher stops any other running lab before starting the chosen week. At
the `lab>` prompt use `connect` (shell), `open` (browser tool), `services`,
`guide`, `stop`, `help`.

**Headless / scripted:**
```bash
make run-week4             # starts week 4 (stops other labs)
./scripts/lab up 4         # same helper
./scripts/lab down all     # stop every lab
make status                # list ready/docs-only weeks
```
Per-week manual equivalent (from the lab folder): `docker compose up -d`, then
`docker exec -it weekN-attacker bash`; stop with `docker compose down -v`.

## Automated answer extraction

Every week has an automated run-and-extract solver. It starts the lab through
the same compose files, waits for readiness, runs the week's probes inside the
attacker (or against the host APIs for weeks 1/12), and prints + saves
structured answers:

```bash
./scripts/solve-labs 4              # one week
./scripts/solve-labs all            # every week, one at a time
./scripts/solve-labs 4 5 6 --json answers/4-6.json
./scripts/solve-labs 10 --keep-up   # leave the lab running afterwards
```
Results are written to `answers/weekN.json` (git-ignored). `make solve-all`
and `make solve-weekN` wrap the same script.

## Podman and offline packs

- **Podman:** `CONTAINER_ENGINE=podman ./start.sh` (rootless Podman works;
  `podman-compose` or `podman compose` is needed; on macOS/Windows start the
  Podman machine). Week 10 is now an ordinary rootless-friendly container (no
  `privileged`, no host sysctl change) and is pinned to `linux/amd64` because
  the vulnerable binary is 32-bit x86; on Apple Silicon it runs under
  emulation, so enable binfmt/qemu-user-static if needed.
- **Offline ZIP:** `./scripts/make-offline-zip.sh 4` or `all` builds/pulls the
  images and writes a student ZIP; `./scripts/load-images.sh` loads them before
  start-up.
- **Docker permission:** if `docker info` says permission denied but you were
  added to the `docker` group, open a new shell or run through
  `sg docker -c './scripts/solve-labs all'`. The solver detects and re-execs
  through `sg docker` automatically.

## Structure

- `base.Dockerfile`, `base/` — shared attacker image (tools, prompt, labhelp,
  proxychains config).
- `labs/weekN/` — per-week `README.md`, `LAB-GUIDE.md` (full answers),
  `docker-compose.yml`, optional `Dockerfile.*` target images, seed files and
  `solution/solve.py`.
- `scripts/lab-console`, `start.sh` — interactive launcher.
- `scripts/lab` — headless lifecycle helper (`up`, `down`, `ps`, `status`).
- `scripts/solve-labs` — automated runner/answer extractor.
- `scripts/make-offline-zip.sh`, `scripts/load-images.sh` — offline image packs.
- `data/caps/` — shared packet captures for weeks 1/3/7.
- `docs/` — companion landing page and generated network diagrams.

**Note:** Educational only, isolated Docker networks. Follow ethics and get
written authorization before testing any real system.
