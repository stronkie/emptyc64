# Music

Songs are text files; `tools/make_music.py song.txt build/song_data.asm` turns
them into data for `lib/music.asm` (include the data first, then the player).

```
; my song
tempo 6                          frames per step (6 = 125 BPM in 16ths on PAL)
voice1 pulse ad=09 sr=a6 pw=600  waveform tri / saw / pulse / noise, ADSR in hex,
voice2 saw   ad=08 sr=a8         pulse width in hex (0-fff)
voice3 noise ad=04 sr=00         noise = drums (low note = kick, high = hi-hat)
v1: c4 2 e4 2 g4 2 c5 4 | a4 2 ...   note + length in steps; r = rest; | is ignored
v2: c2 2 c3 2 ...
v3: c1 2 c7 2 e5 2 c7 2 ...
end loop                         or: end stop
```
Notes `c c# d d# e f f# g g# a a# b`, octaves 0-7 (`c4` = middle C).
Each voice runs on its own, so make them the same length for a loop.
The gate goes off 2 frames before the next note (so repeated notes are heard).

In the game:
```
        jsr music_init          ; once
        jsr music_play          ; every frame (raster IRQ)
        lda #10 / sta music_vol ; 0-15, turned down so effects are heard
        music_on                ; 0/1 - the M key toggles it
```
Sound effects: write songs for voices 1-2 only and play effects on voice 3
(`$D40E-$D414`) yourself.

Existing SID tunes (.sid from HVSC, like the ones Mark used in Snake and
The World of Stronkie) can be used instead: strip the 124-byte PSID header,
load the rest at its load address, call init/play from the header, and give
the composer's credit in the game and on itch.

## More than one song (and sound effects on voice 3)
`lib/music.asm` plays one song. For a game with a title tune, battle music,
a victory and a defeat jingle, write each song with voices 1-2 only and run
```
tools/make_songs.py build/songs.asm music/title.txt music/battle.txt music/win.txt
```
It prefixes every song's tables (`sg_title_...`) and makes `song_tab`: song 0,
1, 2 ... in the order given. The player's own tables become RAM; to switch,
copy the song's 21 bytes to `mus_wave` and restart voices 1-2 without clearing
voice 3 (see `song_select` / `music_init_23` in Stronkie's Battleships,
stronkie/battleships `C64/src/main.asm`). A faster copy of a song (same notes,
lower `tempo`) makes music that speeds up (the last ship in Battleships).
Keep `music_vol` at 15 and turn the music down with lower sustain levels in
the songs (`sr=7x`, `sr=6x`), so the effects on voice 3 stay loud: with
`music_on = 0` the player writes volume 0, which silences the effects too, so
switch the music off by not calling `music_play` (and gate voices 1-2 off).
