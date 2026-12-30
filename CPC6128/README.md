# Stronkie Soft CPC 6128 toolkit

**Moved (30 December 2026): the CPC toolkit now has its own repo, `stronkie/cpctoolkit`. Use and improve it there. This folder is the old copy, kept so older build scripts go on working.**

Everything a new chat needs to make, build and test an Amstrad CPC 6128 game (or a CPC port of an Amiga / C64 game)
for Mark Stronks / Stronkie Soft. Nothing has to be downloaded or worked out again.

## Start

```sh
. /home/claude/emptyc64/CPC6128/setup.sh     # SDCC, ZX0 packer, Caprice32 with the test harness (a few minutes the first time)
cp -r $CPCTK/templates/game <game repo>/CPC6128/src ; cd <game repo>/CPC6128/src ; ./build.sh
```
`build.sh` makes the full game disc and the free demo disc, with the Stronkie Soft intro and a loading picture in front.
On the CPC: `RUN"DISC`.

## What is in here

| | |
|---|---|
| `intro/` | the Stronkie Soft intro (logo drops in, rainbow bars, jingle; SPACE / FIRE skips). `ssintro.bin` is ready to use, `build.sh` makes it again |
| `lib/` | `crt0.s` (start-up, colour bands, sprites, keyboard, AY music and effects, banks, disc), `util.c` (text, menus, save / load, dev mode), `cpc.h` |
| `tools/` | `cc.sh` compile, `mkgame.py` finished disc, `cpcgfx.py` pictures, `cpcmusic.py` music, `cpctest.py` / `cpcrun.py` test in the emulator |
| `templates/game/` | a small complete game to start from (title, menu, sprite, music, save, demo build) |
| `docs/` | `CONVENTIONS.md`, `LIBRARY.md`, `BUILD.md`, `TESTING.md`, `PORT_LIST.md` |

Created By Mark Stronks, Stronkie Soft
