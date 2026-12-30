#!/usr/bin/env python3
"""Week 4 solver — nmap discovery, open ports, versions and selected NSE output."""
import json
import socket
import subprocess
import time
import xml.etree.ElementTree as ET


def run(cmd, timeout=240):
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    return p.returncode, p.stdout, p.stderr


def wait_tcp(host, port, timeout=120):
    end = time.time() + timeout
    while time.time() < end:
        try:
            with socket.create_connection((host, port), timeout=2):
                return True
        except OSError:
            time.sleep(2)
    return False


def parse_nmap_xml(xml_text):
    hosts = {}
    root = ET.fromstring(xml_text)
    for h in root.findall("host"):
        addrs = [a.attrib.get("addr") for a in h.findall("address") if a.attrib.get("addrtype") == "ipv4"]
        if not addrs:
            continue
        ip = addrs[0]
        status = h.find("status")
        state = status.attrib.get("state") if status is not None else ""
        name_el = h.find("hostnames/hostname")
        name = name_el.attrib.get("name") if name_el is not None else ""
        ports = []
        for port in h.findall("ports/port"):
            st = port.find("state")
            if st is None or st.attrib.get("state") != "open":
                continue
            svc = port.find("service")
            service_info = {}
            if svc is not None:
                service_info = {
                    "name": svc.attrib.get("name", ""),
                    "product": svc.attrib.get("product", ""),
                    "version": svc.attrib.get("version", ""),
                    "extrainfo": svc.attrib.get("extrainfo", ""),
                }
            ports.append(
                {
                    "port": int(port.attrib.get("portid", 0)),
                    "protocol": port.attrib.get("protocol", ""),
                    **service_info,
                }
            )
        hosts[ip] = {"state": state, "hostname": name, "open_ports": ports}
    return hosts


def main():
    out = {}
    wait_tcp("web", 80)
    wait_tcp("ssh-target", 22)
    wait_tcp("mysql-target", 3306, 180)
    wait_tcp("redis-target", 6379)

    _, ping_xml, _ = run(["nmap", "-sn", "172.21.0.0/24", "-oX", "-"])
    out["ping_sweep"] = parse_nmap_xml(ping_xml)

    _, scan_xml, _ = run(
        [
            "nmap", "-sT", "-Pn", "-sV", "--version-light", "-T4",
            "-p", "1-10000", "-oX", "-",
            "172.21.0.10", "172.21.0.11", "172.21.0.12", "172.21.0.13", "172.21.0.14",
        ],
        timeout=300,
    )
    out["services"] = parse_nmap_xml(scan_xml)

    _, banner, _ = run(["curl", "-sS", "http://web"])
    out["web_page_h1"] = ""
    if "<h1>" in banner:
        out["web_page_h1"] = banner.split("<h1>", 1)[1].split("</h1>", 1)[0].strip()

    # Selected NSE scripts (safe, offline)
    nse = {}
    for key, args in [
        ("redis_info", ["-Pn", "-p", "6379", "--script", "redis-info", "172.21.0.13"]),
        ("mysql_empty_password", ["-Pn", "-p", "3306", "--script", "mysql-empty-password", "172.21.0.12"]),
        ("ssh_auth_methods", ["-Pn", "-p", "22", "--script", "ssh-auth-methods", "172.21.0.11"]),
    ]:
        _, so, _ = run(["nmap"] + args, timeout=90)
        nse[key] = so.strip()
    out["nse"] = nse
    print(json.dumps(out, indent=2))


if __name__ == "__main__":
    main()
