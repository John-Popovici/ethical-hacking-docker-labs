#!/usr/bin/env python3
"""Week 3 solver — extract traffic-analysis answers from /caps with tshark."""
import glob
import json
import os
import subprocess


def run(cmd, timeout=60):
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    return p.returncode, p.stdout, p.stderr


def wait_files():
    for _ in range(30):
        files = sorted(glob.glob("/caps/*"))
        if files:
            return files
        import time
        time.sleep(1)
    return []


def main():
    out = {"captures": []}
    for path in wait_files():
        name = os.path.basename(path)
        size = os.path.getsize(path)
        rc, stdout, stderr = run(
            ["tshark", "-r", path, "-T", "fields", "-e", "frame.number"]
        )
        packets = len([x for x in stdout.splitlines() if x.strip()])
        if rc != 0:
            out["captures"].append(
                {"file": name, "size": size, "error": stderr.strip()[:300]}
            )
            continue

        def fields(*args):
            _, o, _ = run(["tshark", "-r", path, "-T", "fields"] + list(args))
            rows = []
            for line in o.splitlines():
                if line.strip():
                    rows.append([x.strip() for x in line.split("\t")])
            return rows

        proto_rows = fields("-e", "_ws.col.Protocol")
        protocols = sorted({r[0] for r in proto_rows if r and r[0]})
        ip_rows = fields("-e", "ip.src", "-e", "ip.dst")
        ips = sorted(
            {ip for row in ip_rows for ip in row if ip and ip != "0.0.0.0"}
        )
        http_rows = fields(
            "-e", "http.request.method", "-e", "http.host", "-e", "http.request.uri"
        )
        http = [
            {"method": m, "host": h, "uri": u}
            for m, h, u in http_rows
            if m or h or u
        ][:20]
        ftp_rows = fields(
            "-e", "ftp.request.command", "-e", "ftp.request.arg"
        )
        ftp = [
            {"cmd": c, "arg": a} for c, a in ftp_rows if c or a
        ][:40]
        dns_rows = fields("-e", "dns.qry.name")
        dns = sorted({r[0] for r in dns_rows if r[0]})[:30]

        out["captures"].append(
            {
                "file": name,
                "size_bytes": size,
                "packets": packets,
                "protocols": protocols,
                "ip_endpoints": ips,
                "http_requests": http,
                "ftp_commands": ftp,
                "dns_queries": dns,
            }
        )
    print(json.dumps(out, indent=2))


if __name__ == "__main__":
    main()
