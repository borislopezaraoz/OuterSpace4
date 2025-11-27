#!/usr/bin/env python3
import os
import socket
import sys

home = os.environ.get("OUTERSPACE_HOME", os.path.join(os.getcwd(), "HUDs"))
sock_path = os.path.join(home, "OuterSpace.socket")

if not os.path.exists(sock_path):
    sys.stderr.write(f"Socket not found at {sock_path}\n")
    sys.exit(1)

if len(sys.argv) > 1:
    message = " ".join(sys.argv[1:])
else:
    message = sys.stdin.read()

if not message.endswith("\n"):
    message += "\n"

with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
    sock.connect(sock_path)
    sock.sendall(message.encode("utf-8"))
    sock.shutdown(socket.SHUT_WR)
    chunks = []
    while True:
        data = sock.recv(4096)
        if not data:
            break
        chunks.append(data)

sys.stdout.write(b"".join(chunks).decode("utf-8"))
