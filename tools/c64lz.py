#!/usr/bin/env python3
"""c64lz.py - the Stronkie Soft C64 LZ packer (pack / unpack raw data).

Format (byte stream, depacked forward by lib/unlz.asm):
  $00-$7F  literal run: (t+1) bytes follow, copied as they are   (1..128)
  $80-$FE  match: length (t-$80)+3 (3..129), then a 16-bit distance
           (lo, hi) back from the current output position      (1..65535)
  $FF      end of data

Usage:
  c64lz.py pack   in.bin out.lz
  c64lz.py unpack in.lz out.bin
"""
import sys

MINM, MAXM, MAXLIT, MAXDIST = 3, 129, 128, 65535


def pack(data, chain=256):
    """Return (packed bytes, tokens) - tokens = list of (in_end, out_end)
    offsets after every token, used by crunch.py for the overlap check."""
    n = len(data)
    out = bytearray()
    tokens = []
    heads = {}
    prev = [-1] * n
    lit = bytearray()
    lit_start_out = 0

    def insert(i):
        if i + 2 < n:
            k = data[i] | (data[i + 1] << 8) | (data[i + 2] << 16)
            prev[i] = heads.get(k, -1)
            heads[k] = i

    def find(i):
        best_len, best_d = 0, 0
        if i + 2 >= n:
            return 0, 0
        k = data[i] | (data[i + 1] << 8) | (data[i + 2] << 16)
        j = heads.get(k, -1)
        tries = chain
        lim = min(MAXM, n - i)
        while j >= 0 and tries > 0:
            d = i - j
            if d > MAXDIST:
                break
            l = 0
            while l < lim and data[j + l] == data[i + l]:
                l += 1
            if l > best_len:
                best_len, best_d = l, d
                if l == lim:
                    break
            j = prev[j]
            tries -= 1
        return best_len, best_d

    def flush_lit(pos):
        nonlocal lit
        p = pos - len(lit)
        while lit:
            chunk = lit[:MAXLIT]
            lit = lit[MAXLIT:]
            out.append(len(chunk) - 1)
            out.extend(chunk)
            p += len(chunk)
            tokens.append((len(out), p))

    i = 0
    while i < n:
        l, d = find(i)
        if l >= MINM:
            # lazy match: is a longer match one byte later?
            insert(i)
            l2, d2 = find(i + 1)
            if l2 > l + 1:
                lit.append(data[i])
                i += 1
                continue
            flush_lit(i)
            out.append(0x80 + l - MINM)
            out.append(d & 0xFF)
            out.append(d >> 8)
            for k in range(1, l):
                insert(i + k)
            i += l
            tokens.append((len(out), i))
        else:
            insert(i)
            lit.append(data[i])
            i += 1
    flush_lit(i)
    out.append(0xFF)
    tokens.append((len(out), n))
    return bytes(out), tokens


def unpack(packed):
    out = bytearray()
    i = 0
    while True:
        t = packed[i]
        i += 1
        if t == 0xFF:
            return bytes(out)
        if t < 0x80:
            out.extend(packed[i:i + t + 1])
            i += t + 1
        else:
            l = t - 0x80 + MINM
            d = packed[i] | (packed[i + 1] << 8)
            i += 2
            for _ in range(l):
                out.append(out[-d])


if __name__ == "__main__":
    if len(sys.argv) != 4 or sys.argv[1] not in ("pack", "unpack"):
        sys.exit(__doc__)
    src = open(sys.argv[2], "rb").read()
    if sys.argv[1] == "pack":
        p, _ = pack(src)
        assert unpack(p) == src, "pack check failed"
        open(sys.argv[3], "wb").write(p)
        print(f"{len(src)} -> {len(p)} bytes ({100*len(p)//max(1,len(src))}%)")
    else:
        open(sys.argv[3], "wb").write(unpack(src))
