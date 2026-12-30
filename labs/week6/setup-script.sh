#!/bin/bash
# Week 6 — deterministic helper that regenerates the tracked wordlists/hashes
# and helper scripts. It needs no network access; the committed files are
# already ready to use.
set -euo pipefail
cd "$(dirname "$0")"

echo "==================================="
echo "Password Cracking Lab Setup"
echo "==================================="

mkdir -p wordlists hashes scripts

cat > hashes/easy-md5.txt << 'EOF'
5f4dcc3b5aa765d61d8327deb882cf99
e10adc3949ba59abbe56e057f20f883e
25d55ad283aa400af464c76d713c07ad
d8578edf8458ce06fbc5bb76a58c5ca4
EOF

cat > hashes/medium-sha256.txt << 'EOF'
5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8
ef92b778bafe771e89245b89ecbc08a44a4e166c06659911881f383d4473e94f
65e84be33532fb784c48129675f9eff3a682b27168c0ea744b2cf58ee02337c5
EOF

cat > hashes/john-format.txt << 'EOF'
admin:5f4dcc3b5aa765d61d8327deb882cf99
user1:e10adc3949ba59abbe56e057f20f883e
guest:25d55ad283aa400af464c76d713c07ad
EOF

cat > wordlists/basic.txt << 'EOF'
password
123456
password123
12345678
qwerty
admin
letmein
welcome
monkey
dragon
EOF

cat > wordlists/lab-wordlist.txt << 'EOF'
password
password123
123456
12345678
qwerty
letmein
admin
administrator
welcome
monkey
dragon
master
hello
football
iloveyou
abc123
111111
1234567
sunshine
princess
EOF

# Small offline rockyou-style sample (top common passwords). Replaces the old
# network fetch, which left an empty 0-byte file in the repo.
cat > wordlists/rockyou-small.txt << 'EOF'
123456
123456789
qwerty
password
12345
12345678
111111
1234567
123123
qwerty123
1q2w3e4r
admin
654321
555555
lovely
7777777
welcome
888888
princess
dragon
password1
123qwe
123abc
666666
letmein
monkey
EOF

cat > scripts/hash-identifier.py << 'EOF'
#!/usr/bin/env python3
import sys

def identify_hash(hash_string):
    n = len(hash_string)
    if n == 32:
        return "Likely MD5 (32 characters)"
    if n == 40:
        return "Likely SHA-1 (40 characters)"
    if n == 64:
        return "Likely SHA-256 (64 characters)"
    if n == 128:
        return "Likely SHA-512 (128 characters)"
    return f"Unknown hash type (length: {n})"

if len(sys.argv) > 1:
    print(f"Hash: {sys.argv[1]}")
    print(f"Type: {identify_hash(sys.argv[1])}")
else:
    print("Usage: python3 hash-identifier.py <hash>")
EOF

cat > scripts/password-gen.py << 'EOF'
#!/usr/bin/env python3
import hashlib
import sys

if len(sys.argv) > 1:
    password = sys.argv[1]
    print(f"Password: {password}")
    print(f"MD5:      {hashlib.md5(password.encode()).hexdigest()}")
    print(f"SHA-1:    {hashlib.sha1(password.encode()).hexdigest()}")
    print(f"SHA-256:  {hashlib.sha256(password.encode()).hexdigest()}")
else:
    print("Usage: python3 password-gen.py <password>")
EOF

chmod +x scripts/*.py

echo "Setup complete (offline). Start with ./start.sh or: docker compose up -d"
