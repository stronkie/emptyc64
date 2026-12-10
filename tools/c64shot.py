#!/usr/bin/env python3
"""c64shot.py - run a C64 disk or program in VICE (headless) and take screenshots.

  c64shot.py game.d64 --at 20 30 45 [--out shots/] [--name game] [--fast]

--at     C64 seconds after power-on (one emulator run per screenshot; loading
         with the real 1541 emulation takes about 1 second per 2.5 blocks)
--fast   VICE's fast "virtual drive" loading instead of the real 1541
--joy2   hold fire on joystick port 2 (not available headless: use keys)
Needs setup.sh (VICE + ROMs). Prints the PNG names. Exit code 1 if VICE failed.
"""
import argparse, os, subprocess, sys

PAL = 985248


def shot(image, secs, png, fast=False, extra=()):
    cmd = ["xvfb-run", "-a", "x64sc", "-default", "-sounddev", "dummy", "-warp",
           "-drive8type", "1541", "-autostart", image,
           "-limitcycles", str(int(secs * PAL)), "-exitscreenshot", png, "-jamaction", "1"]
    if fast:
        cmd[cmd.index("-autostart"):cmd.index("-autostart")] = ["+drive8truedrive", "-virtualdev8"]
    cmd[1:1] = []
    cmd += list(extra)
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    return os.path.exists(png), r.stdout[-2000:] + r.stderr[-2000:]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("image")
    ap.add_argument("--at", nargs="+", type=float, required=True)
    ap.add_argument("--out", default="shots")
    ap.add_argument("--name", default=None)
    ap.add_argument("--fast", action="store_true")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    name = a.name or os.path.splitext(os.path.basename(a.image))[0]
    ok_all = True
    for t in a.at:
        png = os.path.join(a.out, f"{name}_{t:g}s.png")
        if os.path.exists(png):
            os.remove(png)
        ok, log = shot(os.path.abspath(a.image), t, png, a.fast)
        print(png if ok else f"FAILED at {t}s:\n{log}")
        ok_all &= ok
    sys.exit(0 if ok_all else 1)


if __name__ == "__main__":
    main()
