# Week 10: Exploit Development — Stack Buffer Overflow

## What this lab is
A classic **stack buffer overflow** turned into code execution. A tiny,
intentionally vulnerable TCP login service (`vuln-server.c`) is compiled
32-bit x86 with modern protections disabled (`-fno-stack-protector -z execstack
-no-pie`) and ASLR disabled **per process** with `setarch -R` (no privileged
mode, no host sysctl change). You find the offset with a cyclic pattern, confirm
EIP control, analyse bad characters, use a `jmp esp` gadget with shellcode, and
also try the **ret2win** shortcut into `secret_menu()`.

- **Full study guide with all answers:** [LAB-GUIDE.md](LAB-GUIDE.md)
- **Network:** `bof_net` `172.25.0.0/24` (isolated Docker bridge)

## Easy launch
From the repo root:
```bash
./start.sh                 # choose week 10
LAB_WEEK=10 ./start.sh     # direct
make run-week10            # headless start
```
Only one lab runs at a time; the target image builds automatically on first
start.

> The target is a **linux/amd64** image (32-bit x86 binary). On Apple Silicon it
> runs under Docker/Podman amd64 emulation — enable binfmt/qemu-user-static if
> needed. Rootless Podman works; no privileged mode is required.

## Containers & access

| Service | Container | IP | Role |
|---|---|---|---|
| target | `week10-target` | `172.25.0.10:4444` (host `localhost:24444`) | vulnerable service; binary also copied to shared `/exploits/vuln` |
| attacker | `week10-attacker` | `172.25.0.2` | Kali with gdb, pwntools, ROPgadget; `/exploits` shared with target |

```bash
docker exec -it week10-attacker bash
nc -zv 172.25.0.10 4444
ls -l /exploits        # vuln binary + exploit.py
```
The target's watchdog restarts the service after each crash, so repeated
attempts are safe.

## Quick demo
```bash
cd /exploits && python3 exploit.py           # working shellcode exploit
python3 exploit.py --ret2win                 # jump directly to secret_menu()
```
Automated run + answers:
```bash
./scripts/solve-labs 10
```

## Cleanup
```bash
docker compose down -v     # from labs/week10
# or: ./scripts/lab down 10
```

**Ethics:** Educational use only in isolated Docker. Exploit skills are for
authorized penetration tests and CTFs; written authorization is required before
testing any system you do not own.
