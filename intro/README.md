# SSINTRO - the Stronkie Soft C64 boot intro

Runs before every Stronkie Soft C64 game (the C64 version of the Amiga SSIntro).

- The Stronkie Soft pixel logo (mascot + letters) as a multicolour bitmap on a blue band
- Rainbow raster bars moving through the top and bottom border
- "Many worlds, one hero, one universe." / "Created By Mark Stronks, Stronkie Soft" (colour wave) / "Commodore 64 - (C) 2026"
- A smooth scroller along the bottom
- An original SID jingle (C - Am - F - G - C, 9.6 s, `jingle.txt`, Stronkie Soft 2026)
- Fades in, plays 10 seconds, fades out (picture and music); SPACE or FIRE skips
- Then loads and RUNs the file `game` from the same drive

Size: 13 blocks on disk (17 KB unpacked, crunched to 3.2 KB) - about 8 seconds of loading with a normal 1541.

## Use
Normally through `tools/add_intro.py` (the template's build.sh does it):
```sh
tools/add_intro.py game.d64 game_with_intro.d64
tools/add_intro.py game_packed.prg game.d64 --title "my game" --disk "my game,sg"
tools/add_intro.py ... --jmp $c000      # a game that isn't started with RUN
```
Build it on its own: `./build.sh [file] [jmp]` -> `build/ssintro_packed.prg`.

## Files
| File | What |
|---|---|
| `ssintro.asm` | the intro (raster IRQs at lines 8 / 162 / 232 / 250, fade, scroller, loader) |
| `make_intro_data.py` | logo -> bitmap (no colour clashes), fade table, texts |
| `jingle.txt` | the music, as text (see docs/MUSIC.md) |
| `StronkieSoft_C64_Intro_Test.d64` | test disk: the intro followed by the template game |

Don't change the intro per game. Improvements go here, for all games at once.
