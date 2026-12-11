#!/usr/bin/env python3
"""add_intro.py - put the Stronkie Soft intro in front of a C64 game.

  add_intro.py game.d64 game_with_intro.d64
  add_intro.py game.prg game.d64 --title "stronkie's snake" [--disk "snake,ss"]
  options: --jmp $c000   start address if the game is not a BASIC (SYS) program

What it does: the intro becomes the FIRST file on the disk and gets the
game's name, so LOAD"*",8,1 and LOAD"NAME",8 both start the intro. The
game's own start file is renamed to "game"; the intro loads and runs it
after 10 seconds (or when SPACE / FIRE is pressed). All other files stay
as they are. Names are written in lowercase (as c1541 shows them).
"""
import argparse, os, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
INTRO = os.path.join(HERE, "..", "intro")
GAMENAME = "game"


def c1541(*args):
    r = subprocess.run(["c1541", *args], capture_output=True, text=True, errors="replace")
    if r.returncode:
        sys.exit("c1541 failed: " + " ".join(args) + "\n" + r.stdout + r.stderr)
    return r.stdout


def list_disk(d64):
    out = c1541(d64, "-list")
    header, files = None, []
    for line in out.splitlines():
        if header is None:
            # header line: 0 "disk name       " id 2a
            m = re.match(r'\s*0\s+"(.*?)"\s+(\S+)', line)
            if m:
                header = (m.group(1).rstrip(), m.group(2))
            continue
        m = re.match(r'\s*(\d+)\s+"(.*?)"\s+(\w+)<?\s*$', line)
        if m:
            files.append((m.group(2), m.group(3).rstrip("<").lower()))
    return header, files


def build_intro(jmp):
    if jmp is None:
        packed = os.path.join(INTRO, "build", "ssintro_packed.prg")
        if not os.path.exists(packed):
            subprocess.run([os.path.join(INTRO, "build.sh")], check=True)
        return packed
    subprocess.run([os.path.join(INTRO, "build.sh"), GAMENAME, str(jmp)], check=True)
    return os.path.join(INTRO, "build", "ssintro_packed.prg")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("inp")
    ap.add_argument("out")
    ap.add_argument("--title", help="file name for the intro (= the game's name)")
    ap.add_argument("--disk", help='disk name and id, e.g. "snake,ss"')
    ap.add_argument("--jmp", help="start address for non-BASIC games, e.g. $c000")
    a = ap.parse_args()
    jmp = None
    if a.jmp:
        jmp = int(a.jmp.lstrip("$"), 16) if a.jmp.startswith("$") else int(a.jmp, 0)
    intro = build_intro(jmp)

    with tempfile.TemporaryDirectory() as td:
        files = []          # (host file, cbm name, type)
        if a.inp.lower().endswith(".prg"):
            title = (a.title or os.path.splitext(os.path.basename(a.inp))[0]).lower()[:16]
            disk = a.disk or f"{title[:16]},ss"
            files.append((a.inp, GAMENAME, "prg"))
        else:
            header, entries = list_disk(a.inp)
            if not entries:
                sys.exit("the disk has no files")
            first = next((e for e in entries if e[1] == "prg"), None)
            if first is None:
                sys.exit("no PRG file on the disk")
            if any(n == GAMENAME for n, _ in entries if (n, _) != first):
                sys.exit(f'the disk already has a file called "{GAMENAME}"')
            title = (a.title or first[0]).lower()[:16]
            disk = a.disk or f"{header[0]},{header[1]}"
            for i, (name, typ) in enumerate(entries):
                host = os.path.join(td, f"f{i}")
                suffix = {"prg": "", "seq": ",s", "usr": ",u", "rel": ",l"}.get(typ, "")
                c1541(a.inp, "-read", name + suffix, host)
                files.append((host, GAMENAME if (name, typ) == first else name, typ))
        tmp = os.path.join(td, "out.d64")
        c1541("-format", disk.lower(), "d64", tmp)
        args = ["-write", intro, title]
        for host, name, typ in files:
            suffix = {"prg": "", "seq": ",s", "usr": ",u"}.get(typ, "")
            args += ["-write", host, name + suffix]
        c1541(tmp, *args)
        shutil.copy(tmp, a.out)
    print(c1541(a.out, "-list").rstrip())


if __name__ == "__main__":
    main()
