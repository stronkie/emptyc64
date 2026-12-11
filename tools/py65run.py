#!/usr/bin/env python3
"""py65run.py - run routines of a C64 game in the py65 6502 emulator.

Much faster than VICE and needs no timing: call a routine by its label, drive
whole menus with a list of keys, read the screen back as text or as a PNG.
Made for Stronkie Soft Dev Tycoon (C64); see that repo's C64/tools for the
tests that used it (score and sales checked against the Amiga formulas, 30
years of weeks, every event, all easter eggs).

    64tass ... -o build/game.prg --labels=build/game.lbl src/main.asm
    from py65run import Game, run_keys, screen_text
    g = Game('build/game.prg', 'build/game.lbl')
    g.call('new_game_init')                 # jsr, returns A
    g.wr('money', 25000, 4); g.rd('money', 4)
    run_keys(g, 'develop_menu', [0x0d, 0x11, 0x0d])   # get_input gets these keys
    print(screen_text(g, 0xc000))

Load the UNPACKED .prg (py65 memory is all RAM: data under the I/O at $d000
is simply there).  Routines that wait for the raster IRQ need run_keys: it
answers wait_frame (returns at once), get_input (the next key) and, when you
name it, poll_input (a key every 50 calls, else 0).  Disk routines (kernal
LOAD / SAVE) can't run here: stop before them with stop=.
"""
import re
from py65.devices.mpu6502 import MPU


class Game:
    def __init__(self, prg, lbl):
        self.mpu = MPU()
        m = self.mpu.memory
        data = open(prg, 'rb').read()
        la = data[0] | data[1] << 8
        m[la:la + len(data) - 2] = list(data[2:])
        self.L = {}
        for line in open(lbl):
            mm = re.match(r'(\S+)\s*=\s*\$([0-9a-fA-F]+)', line)
            if mm:
                self.L[mm.group(1)] = int(mm.group(2), 16)

    def __getitem__(self, k):
        return self.L[k] if isinstance(k, str) else k

    def call(self, name, a=0, x=0, y=0, maxsteps=5_000_000):
        """jsr name (return address $f000); -> A (mpu.p has the flags)"""
        mpu = self.mpu
        mpu.sp = 0xfd
        mpu.memory[0x1ff] = 0xef
        mpu.memory[0x1fe] = 0xff
        mpu.a, mpu.x, mpu.y = a, x, y
        mpu.pc = self[name]
        n = 0
        while mpu.pc != 0xf000:
            mpu.step()
            n += 1
            if n > maxsteps:
                raise RuntimeError('too long: pc=%04x' % mpu.pc)
        return mpu.a

    def rd(self, name, n=1, off=0):
        a = self[name] + off
        return sum(self.mpu.memory[a + i] << (8 * i) for i in range(n))

    def wr(self, name, v, n=1, off=0):
        a = self[name] + off
        for i in range(n):
            self.mpu.memory[a + i] = (v >> (8 * i)) & 255


def run_keys(g, start, keys, get_input='get_input', wait_frame='wait_frame',
             poll_input=None, stop=None, maxsteps=30_000_000, trace=None):
    """run from start; get_input returns the keys one by one; ends when the
    routine returns, at stop, or when the keys run out (-> why, keys left)"""
    mpu = g.mpu
    mpu.sp = 0xfd
    mpu.memory[0x1ff] = 0xef
    mpu.memory[0x1fe] = 0xff
    mpu.pc = g[start]
    keys = list(keys)
    gi = g[get_input]
    wf = g[wait_frame] if wait_frame else None
    pi = g[poll_input] if poll_input else None
    st = g[stop] if stop else None
    polls = 0

    def rts():
        lo = mpu.memory[0x100 + ((mpu.sp + 1) & 255)]
        hi = mpu.memory[0x100 + ((mpu.sp + 2) & 255)]
        mpu.sp = (mpu.sp + 2) & 255
        mpu.pc = ((hi << 8) | lo) + 1

    for _ in range(maxsteps):
        if mpu.pc == 0xf000 or mpu.pc == st:
            return 'end', keys
        if mpu.pc == gi:
            if not keys:
                return 'keys done', keys
            k = keys.pop(0)
            if trace:
                trace(k)
            mpu.a = k
            mpu.p &= ~0x02
            rts()
            continue
        if mpu.pc == wf:
            rts()
            continue
        if mpu.pc == pi:
            polls += 1
            if polls % 50 == 0 and keys:
                k = keys.pop(0)
                if trace:
                    trace(k)
                mpu.a = k
                mpu.p &= ~0x02
            else:
                if not keys and polls > 100000:
                    return 'keys done', keys
                mpu.a = 0
                mpu.p |= 0x02
            rts()
            continue
        mpu.step()
    return 'too long: pc=%04x' % mpu.pc, keys


def screen_text(g, screen=0x0400, rows=range(25)):
    """the screen as text (upper/lower case font: screen codes)"""
    m = g.mpu.memory
    out = []
    for r in rows:
        line = ''
        for c in range(40):
            ch = m[screen + r * 40 + c] & 0x7f
            if 1 <= ch <= 26:
                line += chr(96 + ch)
            elif 0x41 <= ch <= 0x5a or 0x20 <= ch <= 0x3f:
                line += chr(ch)
            else:
                line += '.'
        out.append(line)
    return '\n'.join(out)


PAL = [(0, 0, 0), (255, 255, 255), (136, 57, 50), (103, 182, 189), (139, 63, 150), (85, 160, 73),
       (64, 49, 141), (191, 206, 114), (139, 84, 41), (87, 66, 0), (184, 105, 98), (80, 80, 80),
       (120, 120, 120), (148, 224, 137), (120, 105, 196), (159, 159, 159)]


def render(g, png, screen=0x0400, colram=0xd800, charset=0x1000, bg=0, mc=None, scale=2):
    """the text screen as a PNG.  charset: the address of the game's
    character set in memory.  mc: rows in multicolour mode with their colours
    {row: (bg0, bg1, bg2)} (colour RAM >= 8 is multicolour there)."""
    from PIL import Image
    m = g.mpu.memory
    img = Image.new('RGB', (320, 200))
    mc = mc or {}
    for r in range(25):
        for c in range(40):
            ch = m[screen + r * 40 + c]
            col = m[colram + r * 40 + c] & 15
            b0, b1, b2 = mc.get(r, (bg, 0, 0))
            for y in range(8):
                b = m[charset + ch * 8 + y]
                if r in mc and col >= 8:
                    for x in range(4):
                        p = (b >> (6 - 2 * x)) & 3
                        cc = PAL[[b0, b1, b2, col & 7][p]]
                        img.putpixel((c * 8 + 2 * x, r * 8 + y), cc)
                        img.putpixel((c * 8 + 2 * x + 1, r * 8 + y), cc)
                else:
                    for x in range(8):
                        img.putpixel((c * 8 + x, r * 8 + y), PAL[col if b & (0x80 >> x) else b0])
    img.resize((320 * scale, 200 * scale), Image.NEAREST).save(png)
