; =============================================================
;  music.asm - small 3-voice SID player (Stronkie Soft C64 toolkit)
;
;  Songs are written as text and turned into data by tools/make_music.py
;  (see docs/MUSIC.md). Include the generated song file AND this file.
;
;    jsr music_init      ; once (sets up the SID, starts at the beginning)
;    jsr music_play      ; once per frame (50 Hz), e.g. in the raster IRQ
;    music_vol           ; 0-15, master volume (fade by changing it)
;    music_on            ; 0 = silent/paused, 1 = playing  (M key in games)
;
;  Uses zero page MUS_ZP..MUS_ZP+5 (default $02-$07) and A, X, Y.
;  Sound effects: leave voice 3 out of the song (mus_voices = 2) and use
;  $d40e-$d414 yourself.
; =============================================================

        .weak
MUS_ZP  = $02
        .endweak
mus_ptr = MUS_ZP               ; 3 x 2 bytes

music_init
        ldx #$18
        lda #0
-       sta $d400,x
        dex
        bpl -
        ldx #mus_voices-1
_iv     txa
        asl
        tay
        lda mus_seq_lo,x
        sta mus_ptr,y
        lda mus_seq_hi,x
        sta mus_ptr+1,y
        lda #1
        sta mus_time,x
        ldy mus_vofs,x
        lda mus_ad,x
        sta $d405,y
        lda mus_sr,x
        sta $d406,y
        lda mus_pwlo,x
        sta $d402,y
        lda mus_pwhi,x
        sta $d403,y
        dex
        bpl _iv
        lda #15
        sta music_vol
        lda #1
        sta music_on
        rts

music_play
        lda music_on
        bne +
        lda #0
        sta $d418
        rts
+       lda music_vol
        sta $d418
        ldx #mus_voices-1
_voice  stx mus_vi
        ldy mus_vofs,x
        dec mus_time,x
        beq _event
        lda mus_time,x          ; gate off 2 frames before the next note
        cmp #2
        bne _nextv
        lda mus_wave,x
        and #$fe
        sta $d404,y
        jmp _nextv
_event  txa
        asl
        tax                     ; x = voice*2 (pointer)
_fetch  lda (mus_ptr,x)
        cmp #$fe
        bcc _note
        bne _stop
        ldy mus_vi                 ; $fe = loop to the start of this voice
        lda mus_seq_lo,y
        sta mus_ptr,x
        lda mus_seq_hi,y
        sta mus_ptr+1,x
        jmp _fetch
_stop   ldx mus_vi                 ; $ff = stop here
        lda #1
        sta mus_time,x
        jmp _nextv
_note   sta mus_n
        jsr _inc
        lda (mus_ptr,x)
        pha
        jsr _inc
        ldx mus_vi
        pla
        sta mus_time,x
        ldy mus_vofs,x
        lda mus_n
        beq _nextv              ; rest
        tax
        lda freq_lo,x
        sta $d400,y
        lda freq_hi,x
        sta $d401,y
        ldx mus_vi
        lda mus_wave,x
        and #$fe
        sta $d404,y             ; restart the envelope
        lda mus_wave,x
        sta $d404,y
_nextv  ldx mus_vi
        dex
        bmi +
        jmp _voice
+       rts

_inc    inc mus_ptr,x
        bne +
        inc mus_ptr+1,x
+       rts

mus_vofs .byte 0, 7, 14
mus_time .fill 3
mus_vi      .byte 0
mus_n       .byte 0
music_vol .byte 15
music_on  .byte 1
