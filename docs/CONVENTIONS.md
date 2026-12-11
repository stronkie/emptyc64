# Mark's rules for every Stronkie Soft C64 game

## The machine
- Target: **Commodore 64, PAL**, 64 KB, one SID, **1541 disk drive** (.d64), **joystick in port 2**. Mark tests on his real C64 and in VICE.
- Write 6502 assembly (64tass). No extra hardware (no REU, no SuperCPU, no 2nd SID) unless Mark asks for an "Enhanced" edition - that goes on the same itch page as the normal C64 version. Every C64 version has its own C64 itch page, separate from the Amiga page.
- Take the machine over cleanly (own raster IRQ, CIA timer IRQ off) and keep the kernal LOAD working if the game loads files from disk.

## Names and credits
- Credit line everywhere: **"Created By Mark Stronks, Stronkie Soft"** (© year).
- The **Stronkie Soft logo** (`art/stronkiesoft_logo.png`) on the loading / title screen where it fits.
- Own names only: no trademarked game names or characters in the game, files or itch page.
- **Version number on the title or credits screen.**
- Files: `Stronkies<Game>_C64_V<x.y>.d64`, `..._C64_Demo.d64`; multi-disk `_Disk1`, `_Disk2` (or `_sideA`, `_sideB`). Only the .d64 names carry the version; files on the disk don't.

## Every game has
- The **Stronkie Soft boot intro** in front (`tools/add_intro.py`, done by the template's build.sh). Never change the intro per game, never leave it out without telling Mark.
- A **free demo** (a few levels / one mode), with DEMO on the title and in the game; it stays frozen when the full game is updated.
- A **developer mode** on **CTRL + C= + D** (the C64 has no ALT key; this matches CTRL+ALT+D on the Amiga - the same key in every Stronkie Soft game, Mark's rule since 5 Dec 2026). Never a typed word, never a function key. Show "DEV" on screen while it is on, don't save hi-scores while it is on. Add the keys to `Stronkie Soft – Games, Developer Modes & Cheats.xlsx` in `Downloads\Stronkie Soft`.
- Music turned down so effects can be heard; **M** = music on/off.
- **Crunched** program files (`tools/crunch.py`) so they load fast.
- A print kit when the game is released: manual, box and disk labels (PDF), like the existing C64 ones in `Downloads\Stronkie Soft\C64\snake` and `...\Ghost Zappers`.

## Versions
- V0.x while in development, V1.0 = "Final Release"; after that only bug fixes unless Mark asks for more.
- Every build: a new version number and a changelog entry (what changed and why).

## Never
- Never mention the GitHub repo or a GitHub link on itch pages, in readmes or in game files.
- Never use the built-in browser for itch - only Claude in Chrome (the "Feb2026" computer).
