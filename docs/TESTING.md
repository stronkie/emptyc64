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

Run one emulator at a time: several `c64shot.py` runs side by side can
stall VICE (each gets its own Xvfb, but they still get in each other's way).
A CPU JAM no longer stops VICE with a question: the run goes on and the
screenshot is still taken.

## A screenshot build for screens behind a key press
The emulator cannot press keys or the joystick for you. Give the game a
`SHOT` constant (`.weak SHOT = 0`) and, when it is set, jump straight to the
screen you want to see (a level, the result box, the help page), then
`64tass -D SHOT=3 ...` and `c64shot.py build/shot3.prg --at 9 --fast`.
An automatic test build (`-D TEST=1`) that plays every level with the
developer "solve" and prints OK/BAD per level catches level and logic bugs
without any key presses (see Pipe Panic, stronkie/Stronkies-Pipedream C64/src).

## A scripted build: menus without a person
For menu games that read keys through one routine (`get_input`), give that
routine a `SCRIPT` build: `.if SCRIPT` it takes the next byte from a key list
(`script .byte $31, K_DOWN, K_RET, ...`, PETSCII codes), waits ~25 frames, and
falls back to the real keyboard at the 0. Then whole flows (new game, choosing,
swapping, buying, playing a round) run in VICE by themselves:
`64tass ... -D SCRIPT=2` and `c64shot.py build/script2.prg --at 26 --fast`.
See Stronkie's Soccer Manager (stronkie/soccormanager C64/src/script.asm).

## Testing game logic in py65
Big logic (a season of a manager game, level checks) runs much faster in py65
than in VICE: assemble with `--labels=x.lbl`, load the .prg into py65, call a
routine by label with a return address of $f000 on the stack and step until
PC = $f000. Routines that wait for the raster IRQ can't be called that way.

## Menus in py65: tools/py65run.py
`py65run.py` loads the unpacked .prg + the 64tass label file and calls routines by
label (`g.call('do_week')`), reads/writes variables (`g.rd('money', 4)`), runs whole
menus with a key list (`run_keys(g, 'develop_menu', [0x0d, 0x11, 0x0d])`: it answers
`get_input` with the keys and makes `wait_frame` return at once; name `poll_input`
for a main loop that polls) and gives the screen back as text (`screen_text`) or a
PNG (`render`). No timing, seconds instead of minutes - good for checking every
event, every screen and formulas against the Amiga version on random inputs (see
Stronkie Soft Dev Tycoon, C64/tools). Kernal LOAD/SAVE can't run there (`stop=`).

## Debugging tips
- A routine that keeps a value in X/Y across `jsr sfx` (or any helper): check the
  helper keeps X/Y. In Dev Tycoon every menu key ran the first action because the
  sound effect routine used X.
- Something that runs every frame from `wait_frame` (an office animation) must save
  the print position and the temporaries it shares with the screens, or a wait in
  the middle of a screen hangs or prints in the wrong place.
- Zero page after RUN is not empty (BASIC left values there): clear $02-$7f at start.
- A game that drops to READY right after the intro: the intro hands over with the
  kernal IRQ running, so never `cli` (also not inside a routine like a music
  switch) before your own IRQ vector is set - use `php / sei ... plp` in helpers.
- Find a crash without a screen: VICE's remote monitor (`-remotemonitor`, port 6510,
  without `-warp`), `break <addr>`, then `r` and `m 01e0 01ff` (the stack) - or run the
  unpacked .prg in py65 with the frame flag faked (see the Clover Snake C64 port).
- Want a number on screen? Store it in screen RAM (`sta $0400`) and take a screenshot.
- Kernal LOAD error codes (carry set, A): 4 = file not found (name! lowercase in c1541, PETSCII in `.text`), 5 = device not present.
- `64tass -L file.lst` gives a listing with every address.

## Quick test of a .prg / finding a crash
- `c64shot.py game.prg` autostarts a .prg from a temporary disk with the real
  1541 (slow). Faster to check a build: crunch it, put it on a test .d64 with
  `c1541` and take screenshots at load time + N seconds (Battleships
  `C64/src/shot.sh`).
- `tools/vicemon.py game.prg "sleep 5" "break fe66" "g 080d" "sleep 8" "chis 60"`
  runs the program under VICE's remote monitor and prints the last
  instructions before a BRK (the usual "drops to READY" crash). Two causes
  found that way in Battleships: a routine ending in `rts` that was reached
  with `jmp` from the start (the RTS pops garbage), and a print routine whose
  row in Y was destroyed by a helper (it wrote over the code).
- A scripted joystick (`-D SCRIPT=n`, a table of joystick bits + frames fed
  into the input routine) plays menus, placing and aiming by itself:
  Battleships `C64/src/test.asm`.
