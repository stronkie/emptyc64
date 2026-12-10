# Testing

## Screenshots in VICE (no screen needed)
```sh
c64shot.py build/Game_V0.1.d64 --at 20 34 60 --out shots
```
Each `--at` is C64 seconds after power-on (one emulator run each, in warp, with
the real 1541 emulation so loading times are real). The intro (13 blocks)
is running at ~15 s and the game starts at ~25-30 s, depending on its size.
`--fast` uses VICE's quick virtual drive instead. Look at the PNGs with Read.

Directly with VICE:
```sh
xvfb-run -a x64sc -default -warp -sounddev dummy -drive8type 1541 \
   -autostart game.d64 -limitcycles 30000000 -exitscreenshot shot.png
```
(30 000 000 cycles = about 30 C64 seconds.)

## Checks before handing a build to Mark
1. `crunch.py` printed "verified" (the packed file depacks byte for byte).
2. Screenshot of the intro (logo, texts, bars) and of the title screen: version, DEMO on the demo, credit line.
3. The demo disk boots into the demo, the full disk into the full game.
4. Things the emulator can't press for you (joystick, CTRL+C=+D, M): read the code once more and tell Mark to try them on his real C64.

## Debugging tips
- A game that drops to READY right after the intro: the intro hands over with the
  kernal IRQ running, so never `cli` (also not inside a routine like a music
  switch) before your own IRQ vector is set - use `php / sei ... plp` in helpers.
- Find a crash without a screen: VICE's remote monitor (`-remotemonitor`, port 6510,
  without `-warp`), `break <addr>`, then `r` and `m 01e0 01ff` (the stack) - or run the
  unpacked .prg in py65 with the frame flag faked (see the Clover Snake C64 port).
- Want a number on screen? Store it in screen RAM (`sta $0400`) and take a screenshot.
- Kernal LOAD error codes (carry set, A): 4 = file not found (name! lowercase in c1541, PETSCII in `.text`), 5 = device not present.
- `64tass -L file.lst` gives a listing with every address.
