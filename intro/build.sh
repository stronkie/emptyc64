#!/bin/sh
# build.sh - build the Stronkie Soft C64 intro (SSINTRO)
#   ./build.sh [GAMEFILE] [GAMEJMP]     defaults: game 0 (file name in lowercase, as c1541 lists it)
# Output: build/ssintro.prg (unpacked) and build/ssintro_packed.prg
set -e
cd "$(dirname "$0")"
GAMEFILE="$(echo "${1:-game}" | tr A-Z a-z)"
GAMEJMP="${2:-0}"
mkdir -p build
python3 make_intro_data.py
python3 ../tools/make_music.py jingle.txt build/jingle_data.asm
64tass -C -a -q -D "GAMEFILE=\"$GAMEFILE\"" -D "GAMEJMP=$GAMEJMP" \
       -o build/ssintro.prg -L build/ssintro.lst ssintro.asm
python3 ../tools/crunch.py build/ssintro.prg build/ssintro_packed.prg
