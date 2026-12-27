# Library (lib/cpc.h has every function)

**Memory:** &0100 program and variables (limit &9E00, `cc.sh` checks it) | &9E00 `bbuf`, 512 bytes, always visible | &A000 mask table |
&A100 current bank | &A180-&A1FF `PASS`, stays when another program part is started | stack below &A400 | &A400 disc buffer | &C000 screen.
Extra 64K = banks 4-7, seen at &4000-&7FFF: pictures go there (`Banks` in cpcgfx.py makes GAME.B4-B7 and banks.h).
Read them with `bankcopy()` / `unzx0bank()`. The target may not be in &4000-&7FFF: use `bbuf` or the screen. `ask()` uses bank 7, &7880-&7FFF.

**Screen:** 40 x 25 cells in every mode. `mode(0)` = 16 colours with the small font (capitals only), `mode(1)` = 4 colours with the CPC font.
`split(a,b,c,d,e)` = another mode in each of the 5 bands (lines 0-33, 34-85, 86-137, 138-189, 190-199); `setpal(band,...)` = other colours per band.
`pic()` = title: mode 0 picture on rows 0-16, mode 1 text on rows 18-24. Sprites: `grab()` the background, `blitm()` the sprite, `blit()` the background back.
No flicker: draw after `while(intn<4) wait300();` when the moving part is above line 138 (see the match in Soccer Manager).

**Sound:** `mus_play(song)`, `sfx(S_ding)`; own effects with `SEG(...)`. Music text format is the same as in the C64 toolkit.

**Bigger than 40K?** Split the game in parts: `chain("GAME2.BIN")` loads and starts another part, banks and PASS stay
(Tabletop Games: 3 parts, Soccer Manager: 2 parts).

**SDCC 4.2 traps:** no chained array assignment (`a[i]=b[i]=1` went wrong, write two); no statement expressions;
a loop `i+=2` needs `<`, not `!=`; row 25 and lower is outside the screen (`ch()` ignores it).
