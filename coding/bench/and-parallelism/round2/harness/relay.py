#!/usr/bin/env python3
# relay.py PORT SOCKET -- in an arm's own network (loopback alone): 127.0.0.1:PORT is the
# pass-through's unix socket, the arm's one way out. It brings the loopback up first.
import fcntl, socket, struct, sys, threading
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
ifr = struct.pack("16sH", b"lo", 0x1 | 0x40)          # IFF_UP | IFF_RUNNING
fcntl.ioctl(s, 0x8914, ifr)                            # SIOCSIFFLAGS
if len(sys.argv) < 3:
    sys.exit(0)
port, path = int(sys.argv[1]), sys.argv[2]


def pump(a, b):
    try:
        while True:
            d = a.recv(65536)
            if not d:
                break
            b.sendall(d)
    except OSError:
        pass
    try:
        b.shutdown(socket.SHUT_WR)
    except OSError:
        pass


def one(c):
    u = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    try:
        u.connect(path)
    except OSError:
        c.close(); return
    t = threading.Thread(target=pump, args=(u, c), daemon=True); t.start()
    pump(c, u); t.join(); c.close(); u.close()


l = socket.socket(); l.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
l.bind(("127.0.0.1", port)); l.listen(64)
print("relay on", port, flush=True)
while True:
    c, _ = l.accept()
    threading.Thread(target=one, args=(c,), daemon=True).start()
