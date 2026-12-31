#!/usr/bin/env python3
"""pointer.py X Y WIDTH HEIGHT [left|right|middle]: click through zwlr_virtual_pointer_v1."""
import os, socket, struct, sys, time

x, y, w, h = map(int, sys.argv[1:5])
button = {"left": 0x110, "right": 0x111, "middle": 0x112}[sys.argv[5] if len(sys.argv) > 5 else "left"]
s = socket.socket(socket.AF_UNIX)
s.settimeout(5)
s.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))

def send(obj, op, body=b""):
    s.sendall(struct.pack("=II", obj, (8 + len(body)) << 16 | op) + body)

def u(*v):
    return struct.pack(f"={len(v)}I", *v)

def string(t):
    b = t.encode() + b"\0"
    return u(len(b)) + b + b"\0" * (-len(b) % 4)

buf = b""
def event():
    global buf
    while len(buf) < 8 or len(buf) < struct.unpack_from("=I", buf, 4)[0] >> 16:
        data = s.recv(4096)
        if not data:
            sys.exit("compositor closed the connection")
        buf += data
    obj, word = struct.unpack_from("=II", buf)
    body, buf = buf[8:word >> 16], buf[word >> 16:]
    return obj, word & 0xFFFF, body

def sync(cb):
    send(1, 0, u(cb))
    while True:
        obj, op, body = event()
        if obj == 1 and op == 0:
            sys.exit(f"protocol error: {body[12:]!r}")
        yield obj, op, body
        if obj == cb:
            return

REGISTRY, MANAGER, POINTER = 2, 4, 5
IFACE = "zwlr_virtual_pointer_manager_v1"
send(1, 1, u(REGISTRY))
name = None
for obj, op, body in sync(3):
    if obj == REGISTRY and op == 0:
        n, length = struct.unpack_from("=II", body)
        if body[8:8 + length - 1].decode() == IFACE:
            name = n
if name is None:
    sys.exit(f"compositor lacks {IFACE}")
send(REGISTRY, 0, u(name) + string(IFACE) + u(1, MANAGER))
send(MANAGER, 0, u(0, POINTER))

def now():
    return int(time.monotonic() * 1000) & 0xFFFFFFFF

# Clients need a moment to notice the seat gained a pointer.
time.sleep(0.3)
send(POINTER, 1, u(now(), x, y, w, h)); send(POINTER, 4)
time.sleep(0.1)
for state in (1, 0):
    send(POINTER, 2, u(now(), button, state)); send(POINTER, 4)
    time.sleep(0.05)
list(sync(6))
