# Building a C64 game

## Assembler: 64tass
`64tass -C -a -o game.prg -L game.lst main.asm`
- `-C` case sensitive, `-a` ASCII source. Output is a normal .prg (2-byte load address first).
- Gaps between `*=` sections are filled with zeros (the cruncher packs them away).
- Labels starting with `_` are local to the label above them - don't use them across routines or include files.
- Strings: `.enc "screen"` gives screen codes for the upper/lower case font (`'a'` = $01, `'A'` = $41); the default encoding gives PETSCII (for kernal printing and file names - write file names in lowercase there, see below).
- **Put `.enc "screen"` right after the includes at the top of `main.asm`**: with `-a` the default encoding is PETSCII, so texts before the first `.enc "screen"` come out as capitals in reverse on the upper/lower case font.
- `--long-branch` lets 64tass turn a branch that is too far into a branch + jmp by itself (the template's build.sh uses it).
- `-D NAME=value` sets a constant from the command line (`DEMO=1`, `VERSION="V0.3"`); declare defaults inside `.weak` ... `.endweak`.

## Project layout (from `templates/game`)
```
main.asm      the game (includes ../../lib/*.asm)
song.txt      music as text -> build/song_data.asm
build.sh      music, assemble full + demo, crunch, add the intro, .d64
build/        everything generated (not in git)
```

## Memory on the C64
- `$0801` BASIC line + program (RUN starts it). `$0002-$00FF` zero page: free for us are about `$02-$0F` and `$FB-$FE` while the kernal/BASIC run; with the kernal off, almost all of it.
- VIC sees 16 KB at a time (bank via `$DD00`). Bank 0 (`$0000-$3FFF`) and bank 2 (`$8000-$BFFF`) see the ROM font at `$1000` / `$9000` - handy for text. Bitmaps need 8 KB on a `$2000` boundary; screen RAM 1 KB on a `$0400` boundary; sprites 64 bytes each.
- `$A000-$BFFF` (BASIC) and `$E000-$FFFF` (kernal) can hold data under the ROM: switch with `$01` (`$37` normal, `$36` no BASIC, `$35` no ROMs, `$34` all RAM, I/O gone).
- Keep the loader at `$033C-$03FB` free if you use the intro (it lives there for a moment) - after the game starts it is yours.

## Crunching
`tools/crunch.py game.prg game_packed.prg` - packs the whole program into a self-extracting .prg at `$0801`. It moves the packed data to the top of memory, depacks to the original address, sets `$01` to `$37` (change with `--final01`) and jumps to the SYS address (or `--entry $xxxx`). Every result is run on the py65 6502 emulator and compared byte for byte. If packing doesn't help (tiny programs), the file is kept as it is.
Bigger than $C000: the depacker runs with `$01 = $34` (all RAM), so a program can also have data at
`$D000-$DFFF` (under the I/O: read it with a short `sei / $01 = $34 / lda / $01 = $36 / cli`) and sprites
at `$E000+` (the VIC sees RAM there in bank 3), with the gap at `$C000-$CFFF` used at run time
(screen, state, charset). Stronkie Soft Dev Tycoon (56 KB, 147 blocks) works like that.
Big programs (up to about $C000) work too: the depacker may then sit under the BASIC ROM, so its last steps
(set `$01`, `cli`, jump) run from a small trampoline at `$0100`.

For data the game loads itself (levels, pictures, chapters): `tools/c64lz.py pack in.bin out.lz` and `lib/unlz.asm` (set `lz_src`, `lz_dst`, `jsr unlz`).

## Disks
`c1541` from VICE:
```sh
c1541 -format "my game,sg" d64 game.d64 -write game.prg "my game" -write level1.bin "level1"
c1541 game.d64 -list
```
c1541 turns lowercase PC names into normal C64 (PETSCII) names - write names in lowercase everywhere (and lowercase in `.text` strings used with SETNAM).

## The Stronkie Soft intro
`tools/add_intro.py game_packed.prg game.d64 --title "my game" --disk "my game,sg"` or
`tools/add_intro.py game.d64 game_with_intro.d64` (keeps all files).
The intro becomes the first file with the game's name; the game's start file becomes `game`. See `intro/README.md`.

## Graphics
- `c64gfx.py koala pic.png pic.kla` - multicolour 160x200 picture (draw at 160x200 or 320x200), Koala format; `c64gfx.py preview pic.kla check.png` to see it.
- `c64gfx.py sprites sheet.png sprites.bin [--mc --mc1 11 --mc2 1]` - 24x21 (or 12x21 multicolour) sprites, 64 bytes each (byte 64 = colour).
- In Python: `c64gfx.mc_bitmap(index_rows, bg)` gives bitmap / screen / colour + the number of cells with too many colours (max 3 + background per 4x8 cell).
