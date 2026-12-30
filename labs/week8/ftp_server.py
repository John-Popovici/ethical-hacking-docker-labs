#!/usr/bin/env python3
"""Week 8 anonymous read-only FTP target (pyftpdlib, isolated lab only)."""
from pyftpdlib.authorizers import DummyAuthorizer
from pyftpdlib.handlers import FTPHandler
from pyftpdlib.servers import FTPServer

authorizer = DummyAuthorizer()
# Anonymous read-only access to /var/ftp (mounted from ./ftp-data).
authorizer.add_anonymous("/var/ftp", perm="elr")

handler = FTPHandler
handler.authorizer = authorizer
handler.banner = "220 De-ICE S1.100 lab FTP ready."
handler.passive_ports = range(40000, 40011)

server = FTPServer(("0.0.0.0", 21), handler)
server.serve_forever()
