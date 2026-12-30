# Week 1 Study Guide — Setup & Security Toolkit (full answers)

This guide explains what the lab is, why it is built this way, and the exact
answers/results to expect. It is written for exam study: every question has a
complete answer, no blanks to fill in.

## 1. What this lab is

You are building and verifying the workstation you will use for every later
lab: a browser-accessible **Wireshark** desktop plus a real **Kali Linux**
attacker shell. Nothing is simulated — the tools are the genuine command-line
and GUI programs.

The environment has three containers on an isolated Docker bridge
`custom_network` (`192.168.1.0/24`):

| Host | Container | IP | Role |
|---|---|---|---|
| `proxy` | `week1-proxy` | `192.168.1.2` | HAProxy; the only address published to the host (`127.0.0.1:14500`) |
| `wireshark` | `week1-wireshark` | `192.168.1.3` | Wireshark desktop served by Xpra over HTTPS on container port `14500` |
| `attacker` | `week1-attacker` | `192.168.1.4` | Kali attacker shell where the CLI tools live |

### Why HAProxy is in front of Wireshark
HAProxy listens on port `14500` on the lab network and forwards raw TCP to
`wireshark:14500`. Wireshark/Xpra owns TLS, so HAProxy is a pure TCP
passthrough: the browser gets Xpra's self-signed certificate unchanged. The
Wireshark container is **not** published directly to the host; only HAProxy is.
Binding the published port to `127.0.0.1` keeps the browser desktop off the
LAN.

### Why Wireshark has NET_ADMIN + NET_RAW
Packet capture requires opening raw sockets and switching the interface into
promiscuous/monitor mode. Those capabilities are sufficient; the container
does **not** need `privileged: true`. If neither capability is present,
`dumpcap` fails with "Operation not permitted".

## 2. Launching and accessing

From the repository root:

```bash
./start.sh              # choose option 1
LAB_WEEK=1 ./start.sh   # non-menu shortcut (leading zeros like 01 also work)
make run-week1          # headless start
```

Only one lab runs at a time; switching weeks stops the previous lab first.

Access points:
- **Wireshark in the browser:** `https://localhost:14500` (note **https**).
  Accept the self-signed certificate warning; the Xpra password is
  **`wireshark`** by default. Set `LAB_WIRESHARK_PASSWORD=...` in `.env` to
  change it.
- **Attacker shell:** in the launcher type `connect`, or from a terminal:
  `docker exec -it week1-attacker bash` (Podman: `podman exec -it week1-attacker bash`).

## 3. Step-by-step activities and answers

### Activity 1 — Verify the attacker toolkit
Inside the attacker shell run:

```bash
whoami            # hacker
hostname -I       # 192.168.1.4
nmap --version
hydra -h 2>&1 | head -1
python3 --version
sqlmap --version
gobuster --version
john --help | head -3
```

**Answers/expectations**
- The attacker user is `hacker` (unprivileged in the container, with
  `NET_ADMIN` added so scanning works).
- Attacker IP: `192.168.1.4`.
- All tools are preinstalled in the shared `ethical-base` image: `nmap`,
  `hydra`, `john`, `hashcat`, `wireshark`/`tshark`, `sqlmap`, `gobuster`,
  `nikto`, `netcat`, `curl`, `wget`, `python3`, `gdb`, `pwntools`,
  `proxychains`, `sshpass`, `ldapsearch`, `smbclient`, `snmpwalk`, `jq`, etc.
  No packages are installed at container start.

### Activity 2 — Confirm the network layout
Inside the attacker shell:

```bash
ping -c 2 192.168.1.2     # proxy
ping -c 2 192.168.1.3     # wireshark
```

**Answers**
- All three containers are on `custom_network`, subnet `192.168.1.0/24`.
- Proxy `192.168.1.2`, Wireshark `192.168.1.3`, attacker `192.168.1.4`.
- The Docker bridge gateway is `192.168.1.1` (not a lab service).
- Docker's embedded DNS resolves the service names `proxy` and `wireshark`
  from the attacker container.

### Activity 3 — Open Wireshark through HAProxy
Open `https://localhost:14500` on your host. The browser warns about a
self-signed certificate — accept it. Enter password `wireshark`.

**Answers**
- URL: `https://localhost:14500` (TLS is expected; `http://` will not work).
- Default password: `wireshark`.
- The request path is host `127.0.0.1:14500` → HAProxy container port `14500`
  → TCP backend `wireshark:14500` → Xpra serves the Wireshark desktop.
- Verify the proxy layer from the host: `curl -kI https://localhost:14500/`
  returns an HTTP response from Xpra (through HAProxy), or use
  `docker exec week1-proxy cat /usr/local/etc/haproxy/haproxy.cfg` to see the
  `frontend wireshark_web` → `backend wireshark_xpra` mapping.

### Activity 4 — Make a first capture
1. In the Wireshark/Xpra browser window choose the `eth0` interface and start
   capturing.
2. From the attacker shell generate traffic to the Wireshark container:
   ```bash
   ping -c 4 192.168.1.3
   ```
3. Stop the capture and apply the display filter `icmp`.
4. Open one of the packaged capture files (`ex2.cap`…`ex6.dmp`) from
   `/home/wireshark/` via **File → Open**.

**Answers**
- You should see 4 ICMP echo requests from `192.168.1.4` to `192.168.1.3`
  and 4 echo replies.
- The packaged files in `./data` are mounted at `/home/wireshark`; they are
  shared with the Week 3 traffic-analysis lab in `data/caps/`:
  `ex2.cap`, `ex3.cap`, `ex4.cap` (FTP/login exercises), `ex5.dmp`, `ex6.dmp`.
- Capturing live traffic needs the `wireshark` container's `NET_ADMIN` and
  `NET_RAW` capabilities; it does not need `privileged`.

## 4. Exam review (questions with full answers)

**Q: What is the difference between a container and a virtual machine?**
A: Containers share the host kernel and isolate processes/filesystems/network
namespaces; VMs virtualise hardware and run a full guest kernel. That is why
the lab is fast to start and why capabilities (NET_ADMIN) matter for packet
capture.

**Q: Why bind published lab ports to `127.0.0.1`?**
A: It prevents other machines on the LAN from reaching intentionally
vulnerable services or browser desktops; only the local host can connect.

**Q: Why use HAProxy instead of publishing Wireshark directly?**
A: It gives one controlled ingress point and lets the Wireshark service stay
internal to the lab network. Here it is a TCP passthrough because Xpra serves
HTTPS itself, so end-to-end TLS is preserved to the Wireshark container.

**Q: What capability does Wireshark need, and why?**
A: `NET_ADMIN` and `NET_RAW`, because `dumpcap` needs raw packet sockets and
interface configuration. Without them capture fails with "Operation not
permitted".

**Q: Why does `make build-base` exist if labs pull a prebuilt image?**
A: Online/default use pulls `ghcr.io/michael-borck/ethical-base:latest` for a
zero-build start. `make build-base` rebuilds the same tag locally from
`base.Dockerfile` for offline use or when customising the shared toolset.

## 5. Troubleshooting

- **`docker` permission denied:** log out/in after joining the `docker` group,
  or run through `sg docker -c '...'`; Podman rootless also works with
  `CONTAINER_ENGINE=podman`.
- **Browser warning / blank page on 14500:** use `https://`, not `http://`;
  wait ~10 s for Xpra to start; confirm HAProxy is running
  (`docker compose ps` in `labs/week1`).
- **"Operation not permitted" in Wireshark:** confirm the compose file still
  grants `NET_ADMIN` and `NET_RAW`.
- **Apple Silicon:** the pinned `ffeldhaus/wireshark:0.5` image is amd64-only
  and runs under emulation; this is a known limitation documented in
  `SECURITY.md`.

## 6. Automated answer extraction

```bash
./scripts/solve-labs 1
```

The extractor starts the stack, verifies the attacker tool versions and
container IPs, checks that HAProxy passes HTTPS through to Xpra on
`https://127.0.0.1:14500`, and saves the results to `answers/week1.json`.
