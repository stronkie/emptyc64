; =============================================================
;  input.asm - joystick and keys (Stronkie Soft C64 toolkit)
;
;  read_joy2    A = joystick port 2, bits set when pressed:
;               0 up, 1 down, 2 left, 3 right, 4 fire   (Z flag: nothing)
;  read_keys    call once per frame; sets the flags below (1 = pressed
;               THIS frame, so holding a key does not repeat):
;    key_dev    CTRL + C= + D   - developer mode on/off (Mark's rule: the
;                                 same key in every game; C64 has no ALT,
;                                 so C= takes its place: CTRL+ALT+D on Amiga)
;    key_music  M               - music on/off
;    key_space  SPACE
;    key_stop   RUN/STOP
;  Only the keyboard matrix is read (no kernal), so it also works with
;  the kernal IRQ switched off.
; =============================================================

read_joy2
        lda #$ff
        sta $dc00
        lda $dc00
        eor #$ff
        and #$1f
        rts

; read one keyboard column: A = column mask ($fe..$7f) -> A = rows (0 = pressed)
kb_col    sta $dc00
        lda $dc01
        rts

read_keys
        lda #0
        sta kb_now
        lda #$7f                ; column 7: CTRL (bit 2), SPACE (4), C= (5), STOP (7)
        jsr kb_col
        sta kb_c7
        and #%00100100          ; CTRL and C= both down?
        bne _nodev
        lda #$fb                ; column 2: D (bit 2)
        jsr kb_col
        and #%00000100
        bne _nodev
        lda kb_now
        ora #1
        sta kb_now
_nodev  lda #$ef                ; column 4: M (bit 4)
        jsr kb_col
        and #%00010000
        bne +
        lda kb_c7                 ; not with CTRL/C= held
        and #%00100100
        cmp #%00100100
        bne +
        lda kb_now
        ora #2
        sta kb_now
+       lda kb_c7
        and #%00010000
        bne +
        lda kb_now
        ora #4
        sta kb_now
+       lda kb_c7
        and #%10000000
        bne +
        lda kb_now
        ora #8
        sta kb_now
+       lda #$ff
        sta $dc00
        ; flags = pressed now and not last frame
        lda kb_last
        eor #$ff
        and kb_now
        tax
        lda kb_now
        sta kb_last
        txa
        and #1
        sta key_dev
        txa
        lsr
        and #1
        sta key_music
        txa
        lsr
        lsr
        and #1
        sta key_space
        txa
        lsr
        lsr
        lsr
        and #1
        sta key_stop
        rts

key_dev   .byte 0
key_music .byte 0
key_space .byte 0
key_stop  .byte 0
kb_now      .byte 0
kb_last     .byte 0
kb_c7       .byte 0
