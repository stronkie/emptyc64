#!/bin/bash
# <Game> CPC 6128: full game + free demo disc
. "${CPCTK:-/home/claude/emptyc64/CPC6128}/setup.sh" >/dev/null; set -e; cd "$(dirname "$0")"; mkdir -p build
python3 make_data.py
cc.sh build/game.bin main.c data.c; mkgame.py ../StronkiesGame_CPC6128_V0.1.dsk GAME1 build/game.bin /tmp/tpl_loading.png --bank build/game.b4
cc.sh build/demo.bin -DDEMO main.c data.c; mkgame.py ../StronkiesGame_CPC6128_Demo.dsk GAME1 build/demo.bin /tmp/tpl_loading.png --bank build/game.b4
