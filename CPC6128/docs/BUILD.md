# Build

`make_data.py` turns pictures, music and tables into `data.c` + bank files. Then:

```sh
cc.sh build/game.bin [-DDEMO] main.c data.c            # prints the free memory, stops when it is too big
mkgame.py ../Game_CPC6128_V0.1.dsk NAME build/game.bin loading.png [--dither 12] [--bank build/game.b4 ...] [--file build/game2.bin:GAME2.BIN:100]
```
A disc holds 178K. The files on it: DISC.BIN and NAME.BIN (intro), LOADING.SCR, GAME.BIN, GAME.B4-B7.
