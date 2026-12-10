#!/bin/sh
# build.sh - build the game (full + demo), crunch it and put the
# Stronkie Soft intro in front.  Needs: . ../../setup.sh  (once per session)
#   NAME     short file name (no spaces) used for the build files
#   TITLE    name on the disk directory (lowercase, max 16)
#   VERSION  shown on the title screen and used in the file names
set -e
cd "$(dirname "$0")"
NAME=GameName
TITLE="game name"
VERSION=V0.1
TK=../..
mkdir -p build
python3 $TK/tools/make_music.py song.txt build/song_data.asm
for KIND in full demo; do
  if [ $KIND = demo ]; then D=1; OUT=${NAME}_Demo; else D=0; OUT=${NAME}_${VERSION}; fi
  64tass -C -a -q --long-branch -D DEMO=$D -D "VERSION=\"$VERSION\"" -o build/$OUT.prg -L build/$OUT.lst main.asm
  python3 $TK/tools/crunch.py build/$OUT.prg build/${OUT}_packed.prg
  python3 $TK/tools/add_intro.py build/${OUT}_packed.prg build/$OUT.d64 \
          --title "$TITLE" --disk "$TITLE,ss" >/dev/null
  echo "build/$OUT.d64"
done
