#!/usr/bin/env python3
"""c64gfx.py - picture tools for the C64 (Stronkie Soft toolkit).

As a module:  palette, nearest(), to_indices(), mc_bitmap(), hires_sprites(), mc_sprites()
As a program:
  c64gfx.py koala   in.png out.kla [--bg 0]   160x200 multicolour picture (Koala format:
                                                 load addr $6000, bitmap, screen, colour, bg)
  c64gfx.py mcbin   in.png out_prefix [--bg 0]  writes out_prefix.bmp/.scr/.col (8000/1000/1000)
  c64gfx.py sprites in.png out.bin [--mc] [--bg 0] [--mc1 11 --mc2 1]
                    cuts the picture into 24x21 sprites (12x21 fat pixels with --mc),
                    left to right, top to bottom; 64 bytes each
  c64gfx.py preview file.kla out.png            renders a Koala file as a PC picture
Input pictures are matched to the nearest C64 colours (Pepto palette).
For a 160-wide multicolour picture draw at 160x200 (fat pixels); a 320x200
picture is halved automatically.
"""
import sys
from PIL import Image

# Pepto's PAL palette (VICE default-like)
PALETTE = [
    (0x00, 0x00, 0x00), (0xFF, 0xFF, 0xFF), (0x68, 0x37, 0x2B), (0x70, 0xA4, 0xB2),
    (0x6F, 0x3D, 0x86), (0x58, 0x8D, 0x43), (0x35, 0x28, 0x79), (0xB8, 0xC7, 0x6F),
    (0x6F, 0x4F, 0x25), (0x43, 0x39, 0x00), (0x9A, 0x67, 0x59), (0x44, 0x44, 0x44),
    (0x6C, 0x6C, 0x6C), (0x9A, 0xD2, 0x84), (0x6C, 0x5E, 0xB5), (0x95, 0x95, 0x95),
]
NAMES = ["black", "white", "red", "cyan", "purple", "green", "blue", "yellow",
         "orange", "brown", "light red", "dark grey", "grey", "light green",
         "light blue", "light grey"]


def dist(a, b):
    return (a[0] - b[0]) ** 2 * 3 + (a[1] - b[1]) ** 2 * 4 + (a[2] - b[2]) ** 2 * 2


def nearest(rgb, allowed=range(16)):
    return min(allowed, key=lambda c: dist(rgb, PALETTE[c]))


def to_indices(img, bg=None, colour_map=None):
    """PIL image -> 2D list of C64 colour indices. Transparent pixels -> None (= bg).
    colour_map: optional {(r,g,b): index} for exact colours."""
    img = img.convert("RGBA")
    w, h = img.size
    px = img.load()
    out = []
    cache = {}
    for y in range(h):
        row = []
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                row.append(None)
                continue
            key = (r, g, b)
            if colour_map and key in colour_map:
                row.append(colour_map[key])
                continue
            if key not in cache:
                cache[key] = nearest(key)
            row.append(cache[key])
        out.append(row)
    return out


def mc_bitmap(ind, bg=0):
    """ind: 200 rows x 160 fat pixels of colour indices (None = background).
    Returns (bitmap 8000, screen 1000, colour 1000). Cells with more than 3
    colours besides the background get the rest mapped to the nearest one."""
    bmp = bytearray(8000)
    scr = bytearray(1000)
    col = bytearray(1000)
    clashes = 0
    for cy in range(25):
        for cx in range(40):
            counts = {}
            for y in range(8):
                for x in range(4):
                    c = ind[cy * 8 + y][cx * 4 + x]
                    if c is None or c == bg:
                        continue
                    counts[c] = counts.get(c, 0) + 1
            chosen = sorted(counts, key=lambda c: -counts[c])[:3]
            if len(counts) > 3:
                clashes += 1
            while len(chosen) < 3:
                chosen.append(0 if bg != 0 else 11)
            c1, c2, c3 = chosen
            scr[cy * 40 + cx] = (c1 << 4) | c2
            col[cy * 40 + cx] = c3
            lut = {bg: 0, c1: 1, c2: 2, c3: 3}
            for y in range(8):
                byte = 0
                for x in range(4):
                    c = ind[cy * 8 + y][cx * 4 + x]
                    if c is None:
                        c = bg
                    if c not in lut:
                        c = nearest(PALETTE[c], [bg, c1, c2, c3])
                    byte = (byte << 2) | lut[c]
                bmp[cy * 320 + cx * 8 + y] = byte
    return bmp, scr, col, clashes


def render_mc(bmp, scr, col, bg):
    """Koala parts -> 320x200 RGB preview."""
    im = Image.new("RGB", (320, 200))
    px = im.load()
    for cy in range(25):
        for cx in range(40):
            s = scr[cy * 40 + cx]
            cols = [bg, s >> 4, s & 15, col[cy * 40 + cx] & 15]
            for y in range(8):
                b = bmp[cy * 320 + cx * 8 + y]
                for x in range(4):
                    c = PALETTE[cols[(b >> (6 - 2 * x)) & 3]]
                    px[cx * 8 + x * 2, cy * 8 + y] = c
                    px[cx * 8 + x * 2 + 1, cy * 8 + y] = c
    return im


def load_picture(path, w, h):
    im = Image.open(path).convert("RGBA")
    if im.size == (w * 2, h):
        im = im.resize((w, h), Image.NEAREST)
    elif im.size != (w, h):
        im = im.resize((w, h), Image.LANCZOS)
    return im


def sprites(ind, mc=False, bg=0, mc1=11, mc2=1):
    """Cut an index picture into sprites (64 bytes each)."""
    w = 12 if mc else 24
    rows, cols = len(ind) // 21, len(ind[0]) // w
    out = bytearray()
    for sy in range(rows):
        for sx in range(cols):
            spr_col = None
            for y in range(21):
                for x in range(w):
                    c = ind[sy * 21 + y][sx * w + x]
                    if c is not None and c != bg and c not in (mc1, mc2) and spr_col is None:
                        spr_col = c
            for y in range(21):
                bits = 0
                for x in range(w):
                    c = ind[sy * 21 + y][sx * w + x]
                    if mc:
                        v = 0 if c is None or c == bg else 1 if c == mc1 else 3 if c == mc2 else 2
                        bits = (bits << 2) | v
                    else:
                        bits = (bits << 1) | (0 if c is None or c == bg else 1)
                out += bits.to_bytes(3, "big")
            out.append(spr_col if spr_col is not None else 1)  # byte 64 = sprite colour
    return out


def main(argv):
    if len(argv) < 3:
        sys.exit(__doc__)
    cmd = argv[0]
    opts = {}
    rest = []
    i = 1
    while i < len(argv):
        if argv[i].startswith("--"):
            if argv[i] == "--mc":
                opts["mc"] = True
            else:
                opts[argv[i][2:]] = int(argv[i + 1])
                i += 1
        else:
            rest.append(argv[i])
        i += 1
    bg = opts.get("bg", 0)
    if cmd in ("koala", "mcbin"):
        ind = to_indices(load_picture(rest[0], 160, 200))
        bmp, scr, col, clashes = mc_bitmap(ind, bg)
        if cmd == "koala":
            open(rest[1], "wb").write(b"\x00\x60" + bmp + scr + col + bytes([bg]))
        else:
            for ext, d in ((".bmp", bmp), (".scr", scr), (".col", col)):
                open(rest[1] + ext, "wb").write(d)
        print(f"done, {clashes} cells had too many colours")
    elif cmd == "sprites":
        img = Image.open(rest[0])
        ind = to_indices(img)
        open(rest[1], "wb").write(sprites(ind, opts.get("mc", False), bg,
                                          opts.get("mc1", 11), opts.get("mc2", 1)))
    elif cmd == "preview":
        d = open(rest[0], "rb").read()[2:]
        render_mc(d[:8000], d[8000:9000], d[9000:10000], d[10000] & 15).save(rest[1])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
