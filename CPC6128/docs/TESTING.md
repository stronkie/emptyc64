# Testing (Caprice32, no window needed)

```sh
cpctest.py build/game.bin script.txt --bank build/game.b4     # straight into the game
cpcrun.py /full/path/game.dsk script.txt                      # the real disc, RUN"DISC is typed for you
```
Script lines: `wait N` (1/50 s) | `tap key [frames]` | `down k..` / `up k..` | `keys a b c` | `shot file.png` | `peek @name n` | `poke @name xx` |
`waitmem @name xx timeout` | `savedsk file` | `pc`. `@name` = a C variable (cpctest only). Keys: letters, digits, space return esc up down left right f0-f9 ctrl shift copy.
The disc path must be a full path. The disc needs about 8 s for the intro and 12 s to load.

For board games: build with `-DTEST`, let the player choose at random and count the finished games (see `shell.c` in Tabletop Games).
