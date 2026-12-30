# Stronkie Soft C64 toolkit

Everything a new chat needs to make, build, test and release a Commodore 64
game (or a C64 port of an Amiga game) for Mark Stronks / Stronkie Soft - so
nothing has to be downloaded, rewritten or worked out again.

## Start of every new C64 chat

```sh
git clone --depth 1 https://github.com/stronkie/emptyc64 /home/claude/c64-toolkit
. /home/claude/c64-toolkit/setup.sh      # 64tass, VICE, ROMs, py65 (about a minute)
```

No GitHub? The same toolkit is in
`C:\Users\mstro\Downloads\Stronkie Soft\Tools for Claude\c64-toolkit.zip`.

Then read, in this order:

1. `docs/CONVENTIONS.md` - Mark's rules (machine, credits, logo, intro, demo, dev mode, versions)
2. `docs/BUILD.md` - project layout, assembler, memory, crunching, disks, the intro
3. `docs/MUSIC.md` - writing SID music as text
4. `docs/TESTING.md` - headless VICE screenshots and the cruncher check
5. `docs/RELEASE.md` - GitHub, Downloads, itch (Sunday release day)
6. `docs/PORT_LIST.md` - which Amiga games get a C64 version

## Start a new game

```sh
cp -r /home/claude/c64-toolkit/templates/game /home/claude/c64-toolkit/games/<name>
cd /home/claude/c64-toolkit/games/<name>
# edit NAME / TITLE / VERSION in build.sh and the texts in main.asm
./build.sh            # -> build/<Name>_V0.1.d64 and build/<Name>_Demo.d64, intro included
c64shot.py build/<Name>_V0.1.d64 --at 34      # screenshot after 34 C64 seconds
```

(Keep the game in the toolkit folder so the `../../lib` and `../../tools`
paths work; the game's real home is its own GitHub repo.)

## What is in here

| Folder / file | What |
|---|---|
| `setup.sh` | installs 64tass, VICE (x64sc + c1541), Xvfb, py65 and fetches the C64/1541 ROMs |
| `lib/c64.asm` | hardware names, colours, `#basic_stub`, `#set_irq` |
| `lib/input.asm` | joystick port 2, keys: CTRL+C=+D (dev mode), M (music), SPACE, RUN/STOP |
| `lib/music.asm` | small 3-voice SID player for songs made with `tools/make_music.py` |
| `lib/unlz.asm` | depacker for `tools/c64lz.py` data (pack levels, pictures, chapters) |
| `tools/crunch.py` | makes a self-extracting packed .prg (loads much faster), checked byte for byte |
| `tools/c64lz.py` | the packer itself (raw data in/out) |
| `tools/c64gfx.py` | PNG -> multicolour bitmap (Koala), sprites; C64 palette; previews |
| `tools/make_music.py` | text song -> data for `lib/music.asm` |
| `tools/make_songs.py` | several songs in one game (title, battle, win...), voice 3 left for effects |
| `tools/vicemon.py` | VICE remote monitor from a script: find where a program crashes |
| `tools/add_intro.py` | puts the Stronkie Soft intro in front of a game on a .d64 |
| `tools/py65run.py` | runs routines / whole menus of a game in py65 with a key list; the screen as text or PNG |
| `tools/c64shot.py` | runs a .d64/.prg in VICE without a screen and saves screenshots |
| `intro/` | the Stronkie Soft C64 boot intro (logo, raster bars, scroller, SID jingle) - see `intro/README.md` |
| `templates/game/` | a working game skeleton: title screen, version, credits, music, dev mode, demo build, intro |
| `art/` | the Stronkie Soft pixel logo (1x and 8x) |

Keep this repo up to date: when a chat improves a tool, copy it back here,
push, and refresh `c64-toolkit.zip` in `Downloads\Stronkie Soft\Tools for Claude`.

## Amstrad CPC 6128

The toolkit for CPC 6128 games has its own repo now: `stronkie/cpctoolkit` (the folder `CPC6128/` here is the old copy). The MSX2 toolkit is `stronkie/msxtoolkit`.
