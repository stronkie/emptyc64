#!/usr/bin/env python3
"""vicemon.py - run a .prg in VICE with the remote monitor and send monitor commands.

  vicemon.py game.prg "sleep 5" "break fe66" "g 080d" "sleep 8" "r" "chis 60"

Starts x64sc (no warp, so the timing is real), waits for BASIC, then sends the
commands one by one to the remote monitor (port 6510) and prints the answers.
"sleep N" waits N seconds (the C64 runs meanwhile).
Handy to find a crash that drops to READY: "break fe66" catches the BRK, then
"chis 60" shows the last 60 instructions (how it got there).
Note: VICE's inject autostart of a .prg does not type RUN here, so start the
program yourself with "g <entry>" (the SYS address, e.g. 080d).
"""
import socket, subprocess, sys, time

prg, cmds = sys.argv[1], sys.argv[2:]
p = subprocess.Popen(["xvfb-run", "-a", "x64sc", "-default", "-sounddev", "dummy", "-remotemonitor",
                      "-autostartprgmode", "1", "-autostart", prg],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(4)
s = socket.create_connection(("127.0.0.1", 6510))


def send(c, wait=1.0):
    s.sendall((c + "\n").encode())
    time.sleep(wait)
    s.settimeout(0.5)
    out = b""
    try:
        while True:
            d = s.recv(65536)
            if not d:
                break
            out += d
    except OSError:
        pass
    return out.decode(errors="replace")


send("")
for c in cmds:
    if c.startswith("sleep"):
        time.sleep(float(c.split()[1]))
        send("")
        continue
    print(">>", c)
    print(send(c))
p.kill()
subprocess.run(["pkill", "-f", "x64sc"])
