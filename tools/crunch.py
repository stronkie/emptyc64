#!/usr/bin/env python3
"""crunch.py - make a self-extracting, packed C64 .prg (loads faster from disk).

  crunch.py game.prg game_packed.prg [--entry $080d] [--final01 $37] [--no-verify]

The packed file loads at $0801 and is started with RUN (or LOAD"*",8,1 + RUN).
It moves the packed data to the top of memory, depacks the program to its own
load address and jumps to it. --entry defaults to the SYS address of the
BASIC line when the program loads at $0801.

Every packed file is checked: the 6502 emulator (py65) runs the stub and the
result is compared byte for byte with the original program.
"""
import argparse, os, re, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import c64lz  # noqa: E402

TOP = 0xFFF0          # nothing goes above this ($fffa-$ffff are the CPU vectors)


def num(s):
    s = s.strip()
    if s.startswith("$"):
        return int(s[1:], 16)
    if s.lower().startswith("0x"):
        return int(s, 16)
    return int(s)


def sys_address(prg):
    """Return the SYS address of a BASIC line like 10 SYS2061."""
    body = prg[2:]
    m = re.search(rb"\x9e\s*\(?\s*(\d+)", body[:80])
    return int(m.group(1)) if m else None


def assemble(defs, out):
    cmd = ["64tass", "-C", "-a", "-q", "-o", out]
    for k, v in defs.items():
        cmd += ["-D", f"{k}={v}"]
    cmd.append(os.path.join(HERE, "crunch_stub.asm"))
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        sys.exit("64tass failed:\n" + r.stdout + r.stderr)


def verify(packed_prg, load, data, entry, high, max_steps=60_000_000):
    from py65.devices.mpu6502 import MPU
    mpu = MPU()
    mem = mpu.memory
    for i in range(len(mem)):
        mem[i] = 0
    la = packed_prg[0] | packed_prg[1] << 8
    mem[la:la + len(packed_prg) - 2] = list(packed_prg[2:])
    mpu.pc = 0x080D
    mpu.sp = 0xF0
    steps = 0
    prev = 0
    while not (mpu.pc == entry and (prev >= high or 0x100 <= prev < 0x110)):   # the jump out of the depacker (via the $0100 trampoline)
        prev = mpu.pc
        mpu.step()
        steps += 1
        if steps > max_steps:
            return False, "the depacker never reached the entry address"
    if bytes(mem[load:load + len(data)]) != data:
        bad = next(i for i in range(len(data)) if mem[load + i] != data[i])
        return False, f"byte ${load+bad:04x} differs"
    return True, f"{steps} instructions"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("inp")
    ap.add_argument("out")
    ap.add_argument("--entry", help="jump address (default: the BASIC SYS address)")
    ap.add_argument("--final01", default="$37", help="value for $01 before the jump (default $37)")
    ap.add_argument("--no-verify", action="store_true")
    a = ap.parse_args()

    prg = open(a.inp, "rb").read()
    load = prg[0] | prg[1] << 8
    data = prg[2:]
    entry = num(a.entry) if a.entry else (sys_address(prg) if load == 0x0801 else None)
    if entry is None:
        sys.exit("no BASIC SYS line found: give --entry $xxxx")
    if load < 0x0200:
        sys.exit("programs that load below $0200 can't be crunched")

    packed, tokens = c64lz.pack(data)
    assert c64lz.unpack(packed) == data

    with tempfile.TemporaryDirectory() as td:
        pf = os.path.join(td, "packed.bin")
        open(pf, "wb").write(packed)
        defs = {"PACKED": f'"{pf}"', "HIGH": "$1000",  # (first pass: any address that fits)
                "OUTADDR": load,
                "ENTRY": entry, "FINAL01": num(a.final01)}
        tmp = os.path.join(td, "t.prg")
        assemble(defs, tmp)                       # first pass: find the sizes
        t = open(tmp, "rb").read()
        # stub size = everything before the packed data
        stub_len = t[2:].find(packed)
        blk = 0x0801 + stub_len
        block_len = len(t) - 2 - stub_len         # packed data + depacker
        # lowest HIGH so the depacker never overwrites packed data it still needs
        high = max(load + out_end - in_end for in_end, out_end in tokens)
        high = max(high, blk)
        if high + block_len > TOP:
            sys.exit(f"too big: program ${load:04x}-${load+len(data):04x} + packed "
                     f"{len(packed)} bytes doesn't fit below ${TOP:04x}")
        defs["HIGH"] = high
        assemble(defs, a.out)

    out = open(a.out, "rb").read()
    if len(out) >= len(prg):
        import shutil
        shutil.copy(a.inp, a.out)
        print(f"{os.path.basename(a.inp)}: {len(data)} bytes - packing doesn't make it smaller, "
              "kept as it is")
        return
    msg = (f"{os.path.basename(a.inp)}: {len(data)} -> {len(out)-2} bytes "
           f"({(len(out)-2)*100//len(data)}%), {(len(data)+253)//254} -> {(len(out)+251)//254} blocks, "
           f"entry ${entry:04x}")
    if not a.no_verify:
        ok, info = verify(out, load, data, entry, high)
        if not ok:
            os.remove(a.out)
            sys.exit("VERIFY FAILED: " + info)
        msg += f", verified ({info})"
    print(msg)


if __name__ == "__main__":
    main()
