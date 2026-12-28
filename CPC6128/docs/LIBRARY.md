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

**SDCC 4.2 traps:** `if((x+=4)>=50)` does not store x when it is false: write `x+=4; if(x>=50)`; no chained array assignment (`a[i]=b[i]=1` went wrong, write two); no statement expressions;
a loop `i+=2` needs `<`, not `!=`; row 25 and lower is outside the screen (`ch()` ignores it).

## Big games (used from Robot on)

**Fixed-buffer rule.** The extra 64K is seen through a window at &4000-&7FFF. Everything that is copied out of it, and all sprite data, must lie outside that window. Put such buffers in the first file for `cc.sh` (`spr.c`, as `const u8 buf_[n]={0}`): they land just above &0100. `bbuf` (&9E00, 512 bytes) is always safe.

**Flicker-free sprites.** `Banks(reserve=(6,))`, `bgbank=6;` (forget it and the game crashes), draw the picture, `tobg(0,0,80,200)`. Then `struct sp s={0,0,w,h,0}; sput(&s,x,y,data);` moves a sprite, `soff(&s)` takes it away, `clean()` puts the background back, `blitbg()` changes the background. Data: mode 0 bytes, pen 0 see-through. With `sprm=1` the data are pairs *mask, byte*: also good for mode 1 (see Darts, `pairs()` in its make_data.py makes the 4 shifts). Bank 6 has 8 holes of 688 bytes between the screen lines blocks (&x7D0-&x7FF of every 2K, and the last 1.5K): room for small packed data.

**Texts in the bank.** `tools/strpool.py` + `lib/strpool.h`: write `_("text")`, it becomes `tx(number)`. `P.pack=1` makes them 40% smaller. `tx()` uses 3 buffers in `bbuf` in turn: do not keep a pointer, and never give one to `ask()` (it needs `bbuf` too).

**Songs in the bank.** `cpcmusic.blob(song)` is relocatable: unpack it to a low buffer, add the buffer address to its first 6 words, `mus_play(buffer)`. `tools/modmusic.py` turns an Amiga module into an AY song.

**Program parts (overlays).** `lib/overlay.h`, `tools/ovl.py` (and `ovsplit.py`): main program up to &7FFF, parts of 7.5K at &8000. The main program calls `ov(n)` before a function of part n. A part never calls another part. A part can also stay on the disc (`-DOV_DISC`, `ovl.py --disc 3`, `mkgame.py --file build/game.ov3:PART3.BIN:8000`).

**Split screens.** `split(0,0,0,1,1)`: lines 0-33, 34-85, 86-137, 138-189, 190-199. After a split use `setpal(band, 17 inks)` for mode 0 bands and `setpal4(band, 5 inks)` for mode 1 bands (the 5th is the border). Keep text row 17 empty.

**Keys.** `in()` also sees short taps when the game was busy for a few frames.

**SDCC traps.** `if((x+=4)>=50)` does not store x when it is false: write `x+=4; if(x>=50)`. No `a[i]=b[j]=v` with structs or arrays. Do not give a u32 struct member as argument (use a pointer). `strstr` is not reliable. Do not name your own functions `tile`, `grab`, `clean`. Check that a table of numbers above 255 is `u16`.

**Smaller.** `-DNO_ASK -DNO_MENU -DNO_INITIALS` leave out those functions.
