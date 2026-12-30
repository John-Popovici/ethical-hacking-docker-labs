# Week 6 Study Guide — Password Security: Cracking & Defense (full answers)

## 1. What this lab is

Passwords are normally stored as **hashes** — one-way cryptographic
fingerprints — so a database leak does not immediately reveal plaintext
passwords. Attackers crack weak hashes **offline** (fast, no lockout) or guess
passwords **online** against a service such as SSH (slower, rate-limited,
logged). This lab gives you both experiences in an isolated Docker network:

- `week6-attacker` — Kali workspace with John the Ripper, Hydra, Python.
- `week6-ssh-target` — OpenSSH server with deliberately weak accounts:
  `root:password123`, `admin:letmein`, `user1:qwerty`.
- `week6-web-target` — static practice login page at `http://localhost:8080`
  (no real auth; the real password-attack targets are the hashes and SSH).

Launch from the repo root with `./start.sh` (choose 6), `LAB_WEEK=6 ./start.sh`,
or `make run-week6`. Enter the attacker with `docker exec -it week6-attacker bash`
(or `connect` in the launcher).

## 2. Hashing concepts and full answers

### Activity 1.1 — What is a hash?
```bash
echo -n "hello" | md5sum
```
**Answer:** `5d41402abc4b2a76b9719d911017c592` (MD5 of `hello`).

Try your own name with `echo -n "yourname" | md5sum`; the result is a 32-hex
character digest.

**Can you turn the hash back into your name?** **No — hashes are one-way
functions.** You can only guess candidate inputs and hash them to see if they
match (dictionary/brute-force attack). The `-n` matters: without it `echo` adds
a newline and you hash a different string.

### Activity 1.2 — Different hash types
```bash
echo -n "password" | md5sum     # 5f4dcc3b5aa765d61d8327deb882cf99
echo -n "password" | sha1sum    # 5baa61e4c9b93f3f0682250b6cf8331b7ee68fd8
echo -n "password" | sha256sum  # 5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8
```
**Full answer table:**

| Hash type | Digest length (hex chars) | Example of `password` |
|---|---|---|
| MD5 | 32 | `5f4dcc3b5aa765d61d8327deb882cf99` |
| SHA-1 | 40 | `5baa61e4c9b93f3f0682250b6cf8331b7ee68fd8` |
| SHA-256 | 64 | `5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8` |

The helper `python3 /scripts/hash-identifier.py <hash>` guesses the type from
length: 32 → MD5, 40 → SHA-1, 64 → SHA-256, 128 → SHA-512.

### Activity 1.3 — Why hash passwords?
**Answer: B — so even if someone steals the stored values, they cannot read
the passwords directly.** Hashing is one-way and fast to verify a login by
hashing the candidate password. Production systems should also use a unique
**salt** per password (and slow KDFs such as bcrypt/argon2) so identical
passwords do not hash identically and bulk cracking is much harder. Plain
MD5/SHA hashes like this lab's files are intentionally weak/fast for practice.

## 3. Offline cracking with John the Ripper — full answers

### Activity 2.1 — First crack
```bash
echo "5d41402abc4b2a76b9719d911017c592" > myfirst.txt   # MD5 of hello
john --format=raw-md5 myfirst.txt
john --show --format=raw-md5 myfirst.txt
```
**Answer:** the cracked password is **`hello`**. The exact time varies by CPU,
but it is effectively instant because common-word candidates are tried in
seconds. (Specifying `--format=raw-md5` avoids John guessing the format from a
bare 32-hex line; in this lab's GUI/CLI instructions this is the reliable form.)

### Activity 2.2 — Using a wordlist
```bash
head /wordlists/basic.txt
echo "5f4dcc3b5aa765d61d8327deb882cf99" > test2.txt
john --format=raw-md5 --wordlist=/wordlists/basic.txt test2.txt
john --show --format=raw-md5 test2.txt
```
**Answer:** **`password`**. It is the first entry in `/wordlists/basic.txt` —
cracking succeeds immediately because the hash is an unsalted MD5 of a common
dictionary word. Yes, it was in the wordlist.

### Activity 2.3 — Create and crack your own
```bash
echo -n "cat" | md5sum            # e.g. 28d0... (use your own word)
```
Put the digest in `myhash.txt` and run John with a wordlist. If the word is in
the wordlist it cracks; if not, John cannot invent a word outside the supplied
candidates (it may fail or take a brute-force mode). For example `cat` is not
in the lab wordlists, so John with only the wordlist will not find it — add it
to a custom wordlist and rerun to see it succeed.

### Source hash files — complete answer key
`/hashes/easy-md5.txt`:
| Hash | Plaintext |
|---|---|
| `5f4dcc3b5aa765d61d8327deb882cf99` | `password` |
| `e10adc3949ba59abbe56e057f20f883e` | `123456` |
| `25d55ad283aa400af464c76d713c07ad` | `12345678` |
| `d8578edf8458ce06fbc5bb76a58c5ca4` | `qwerty` |

Crack them with:
```bash
john --format=raw-md5 --wordlist=/wordlists/basic.txt --pot=/tmp/pot /hashes/easy-md5.txt
john --show --format=raw-md5 --pot=/tmp/pot /hashes/easy-md5.txt
```

`/hashes/medium-sha256.txt` (SHA-256):
| Hash | Plaintext |
|---|---|
| `5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8` | `password` |
| `ef92b778bafe771e89245b89ecbc08a44a4e166c06659911881f383d4473e94f` | `password123` |
| `65e84be33532fb784c48129675f9eff3a682b27168c0ea744b2cf58ee02337c5` | `qwerty` |

```bash
john --format=raw-sha256 --wordlist=/wordlists/lab-wordlist.txt --pot=/tmp/sha.pot /hashes/medium-sha256.txt
john --show --format=raw-sha256 --pot=/tmp/sha.pot /hashes/medium-sha256.txt
```

`/hashes/john-format.txt` (`user:hash` lines; all MD5):
| Line | Plaintext |
|---|---|
| `admin:5f4dcc3b5aa765d61d8327deb882cf99` | `password` |
| `user1:e10adc3949ba59abbe56e057f20f883e` | `123456` |
| `guest:25d55ad283aa400af464c76d713c07ad` | `12345678` |

```bash
john --format=raw-md5 --wordlist=/wordlists/lab-wordlist.txt --pot=/tmp/jf.pot /hashes/john-format.txt
john --show --format=raw-md5 --pot=/tmp/jf.pot /hashes/john-format.txt
```

**Why wordlists matter:** an unsalted fast hash of a dictionary password falls
in milliseconds to a wordlist attack. Salt + slow KDF + strong passphrase
defeats both precomputed tables and fast offline guessing.

## 4. Online attack with Hydra — full answers

### Activity 3.1 — Find the target
```bash
getent hosts ssh-target
```
**Answer:** Docker DNS resolves `ssh-target` to the target container's lab IP;
you can simply use `ssh-target` everywhere. `nmap -p22 ssh-target` should show
OpenSSH (port 22) open.

### Activity 3.2 — Hydra against admin
```bash
printf 'password\n123456\nletmein\n' > minilist.txt
hydra -l admin -P minilist.txt ssh://ssh-target -t 1 -f
```
**Answer:** Hydra finds **`admin` / `letmein`** (3rd candidate). It reports
roughly:
`[22][ssh] host: ... login: admin password: letmein`
The lab also defines `root:password123` and `user1:qwerty` on the same target.
Verify a login from the attacker:
```bash
sshpass -p letmein ssh -o StrictHostKeyChecking=no admin@ssh-target whoami
# admin
```

### Activity 3.3 — Understanding the danger
**If Hydra can guess 100 passwords per second, how many in one day?**
`100 × 60 × 60 × 24 = 8,640,000` attempts/day (about 8.64 million). Online
services should therefore enforce rate limiting, account lockout/backoff, MFA,
and monitoring; long unique passphrases make guessing infeasible. SSH should
disable password auth in favor of keys or restrict sources/MFA.

## 5. Creating strong passwords — full answers
Password-strength concepts:
- **Length matters most:** 12+ characters (more for admin/root accounts);
  a multi-word passphrase is easy to remember and hard to guess.
- **Uniqueness:** never reuse passwords across sites — a breach on one site
  must not unlock another. Use a password manager.
- **Predictability:** avoid your name, pet, birthday, team, common words with
  `1`/`!` appended, and keyboard patterns (`qwerty`, `123456`).
- **Rules that help:** at least 12 chars, unique per site, generated/random or
  passphrase, stored in a password manager.
- **Rules that are bad practice:** change every month without reason (NIST
  recommends changing on evidence of compromise), includes birthday/name,
  written on a sticky note.

**Example strong passphrases/passwords:** `Coffee@Plant7Desk!`,
`7-River-Lantern-Cactus!`, generated random strings of 16+ characters.

**Lab's Python strengthchecker** (`python3 -c ...`) labels short/common ones
WEAK and flags `MyDog123` as MEDIUM (has digit but still predictable) and
`MyDogIsMax2024!` as STRONG by the simple demo rules — in reality predictability
matters too, so avoid family/pet names even with numbers/symbols.

## 6. Ethics — full answers
| Scenario | Answer |
|---|---|
| Testing passwords on your own computer | **LEGAL** |
| Trying to crack your friend's Facebook | **ILLEGAL** (no authorization) |
| Testing a company's security with written permission | **LEGAL** |
| Cracking passwords outside an authorized lab | **ILLEGAL** |
| Selling cracked passwords online | **ILLEGAL** |
| Testing your organization's WiFi without permission | **ILLEGAL** |

**What would you do if you accidentally discover a colleague's password is
`password123`?** **C — privately tell them to change it** (and report/verify
through proper channels if it affects company systems). Do not share, use it to
log in as them, or post it publicly. Accessing their account would be
unauthorized even if the password was weak.

## 7. Quick quiz — answers
1. **B** — a hash is a one-way transformation of a password.
2. **D** — `Tr0ub4dor&3` is strongest among the listed (longer/mixed),
   though `MyDogIsMax2024!` style passphrases are even better when unpredictable.
3. **B** — John the Ripper cracks offline passwords; Hydra attacks online
   services.
4. **True** — you need permission to test passwords on any system you do not own.
5. **D** — 12+ characters (longer is better).

## 8. Troubleshooting
- **John says "No password hashes loaded":** use an explicit
  `--format=raw-md5` or `--format=raw-sha256` as shown above, and avoid
  trailing whitespace in the hash file.
- **Hydra finds nothing:** wait a few seconds for `week6-ssh-target` healthcheck
  to pass; verify `ssh-target` resolves in the attacker container; use `-t 1`
  for reliable single-connection testing.
- **`setup-script.sh`:** optional and fully offline now; it regenerates the
  committed wordlists/hashes/scripts deterministically. You do not need to run
  it.

## 9. Automated answer extraction
```bash
./scripts/solve-labs 6
```
The solver runs John with the supplied wordlists, extracts all cracked
plaintexts (easy-md5, medium-sha256, john-format), runs Hydra against
`ssh-target` for `admin`, verifies SSH login, and saves `answers/week6.json`.
