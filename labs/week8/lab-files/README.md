# Week 8 Lab Files

This directory is mounted at `/home/hacker/lab` inside the attacker container
(`week8-attacker`). It is the workspace for generated files produced by
`recon.sh` and `exploit.sh`:

- `users.txt` — usernames harvested from the employee directory
- `passwords.txt` — candidate weak passwords (common passwords + reversed names)
- `hydra.out` — Hydra SSH brute-force log
- `salary_dec2003.csv.enc` — encrypted file downloaded from anonymous FTP
- `salary_dec2003.csv` — decrypted payroll file

The tools themselves live in `../attacker-tools/` and are read-only inside the
container at `/home/hacker/tools`:

- `recon.sh` — network discovery, port scan, web directory harvest
- `exploit.sh` — FTP download, Hydra SSH attack, OpenSSL decryption

Expected answers are in `../LAB-GUIDE.md`. Nothing here is a real company or
real payroll data.
