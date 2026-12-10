; =============================================================
;  GAME NAME for the Commodore 64  -  V0.1
;  Created By Mark Stronks, Stronkie Soft (C) 2026
;
;  Template from the Stronkie Soft C64 toolkit (stronkie/emptyc64):
;  title screen with version + credits, looping SID music (M = on/off),
;  developer mode on CTRL + C= + D (shows DEV), DEMO build (-D DEMO=1),
;  a sprite moved with the joystick in port 2. Replace the game part.
;
;  Build: ./build.sh   ->  build/<name>_V0.1.d64 (+ _Demo.d64), with the
;                          Stronkie Soft intro in front
;  Memory: $0801 code + data, $0400 screen, $3000 sprites
; =============================================================

        .include "../../lib/c64.asm"

        .weak
DEMO    = 0
VERSION = "V0.1"                ; build.sh passes the real one
        .endweak

SCREEN  = $0400
SPRITES = $3000                 ; sprite n at SPRITES + n*64
MUS_ZP  = $02

        *= $0801
        #basic_stub start

start   sei
        lda #$7f
        sta CIA1ICR             ; our own raster IRQ instead of the kernal timer
        lda CIA1ICR
        lda #BLACK
        sta BORDER
        sta BGCOL0
        lda #$17                ; upper/lower case font
        sta VMCSB
        jsr music_init
        lda #10                 ; music turned down (Mark's rule)
        sta music_vol
        #set_irq irq, 250
        lda #$1b
        sta SCROLY
        lda #1
        sta IRQMASK
        asl VICIRQ
        cli

; ---------------------------------------------------------------
title   lda #0
        sta SPR_ENA
        jsr cls
        ldx #<t_title
        ldy #>t_title
        jsr print_block
-       jsr wait_frame
        jsr common_keys
        jsr read_joy2
        and #$10
        bne game
        lda key_space
        beq -

; ---------------------------------------------------------------
game    jsr cls
        ldx #<t_game
        ldy #>t_game
        jsr print_block
        ldx #63                 ; a placeholder sprite: a filled ball
-       lda ball,x
        sta SPRITES,x
        dex
        bpl -
        lda #SPRITES/64
        sta SCREEN+$3f8
        lda #YELLOW
        sta SPR_COL
        lda #160
        sta px
        lda #140
        sta py
        lda #1
        sta SPR_ENA
-       jsr read_joy2           ; wait until fire is let go
        and #$10
        bne -
_loop   jsr wait_frame
        jsr common_keys
        jsr read_joy2
        sta zp_joy
        lsr zp_joy              ; up
        bcc +
        dec py
+       lsr zp_joy              ; down
        bcc +
        inc py
+       lsr zp_joy              ; left
        bcc +
        dec px
+       lsr zp_joy              ; right
        bcc +
        inc px
+       lsr zp_joy              ; fire: back to the title screen
        bcs _back
        lda key_stop
        bne _back
        lda px                  ; (x up to 255 only in this template)
        sta SPR_X
        lda py
        sta SPR_Y
        jmp _loop
_back   jmp title

; ---------------------------------------------------------------
;  keys every screen handles: dev mode and music
; ---------------------------------------------------------------
common_keys
        jsr read_keys
        lda key_music
        beq +
        lda music_on
        eor #1
        sta music_on
+       lda key_dev
        beq +
        lda devmode
        eor #1
        sta devmode
+       ldx #2                  ; show DEV top right while it is on
-       lda devmode
        beq _off
        lda t_dev,x
        bne _put
_off    lda #$20
_put    sta SCREEN+37,x
        lda #RED
        sta COLRAM+37,x
        dex
        bpl -
        rts

wait_frame
        lda #0
        sta frameflag
-       lda frameflag
        beq -
        rts

irq     jsr music_play
        inc frameflag
        asl VICIRQ
        jmp $ea81

cls     ldx #0
-       lda #$20
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2e8,x
        lda #LIGHTGREY
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2e8,x
        inx
        bne -
        rts

; print_block: X/Y = list of (row, colour, text..., 0), ends with $ff
; every text is centred on its row
print_block
        stx zp_p
        sty zp_p+1
_pb     ldy #0
        lda (zp_p),y            ; row
        cmp #$ff
        beq _pdone
        tax
        iny
        lda (zp_p),y            ; colour
        sta zp_c
        ldy #2                  ; measure the text
-       lda (zp_p),y
        beq +
        iny
        bne -
+       dey
        dey
        sty zp_t                ; length
        lda #40
        sec
        sbc zp_t
        lsr                     ; first column
        clc
        adc rowlo,x
        sta zp_d
        lda rowhi,x
        adc #0
        sta zp_d+1
        lda zp_p                ; zp_p -> the text
        clc
        adc #2
        sta zp_p
        bcc +
        inc zp_p+1
+       ldy #0
-       cpy zp_t
        beq +
        lda (zp_p),y
        sta (zp_d),y
        lda zp_d+1              ; same place in colour RAM
        pha
        clc
        adc #>(COLRAM-SCREEN)
        sta zp_d+1
        lda zp_c
        sta (zp_d),y
        pla
        sta zp_d+1
        iny
        bne -
+       iny                     ; skip the 0
        tya
        clc
        adc zp_p
        sta zp_p
        bcc _pb
        inc zp_p+1
        bne _pb
_pdone  rts

        .include "../../lib/input.asm"
        .include "build/song_data.asm"
        .include "../../lib/music.asm"

rowlo   .for r := 0, r < 25, r += 1
        .byte <(SCREEN + r*40)
        .next
rowhi   .for r := 0, r < 25, r += 1
        .byte >(SCREEN + r*40)
        .next

ball    .byte $00,$7e,$00,$01,$ff,$80,$07,$ff,$e0,$0f,$ff,$f0,$1f,$ff,$f8,$1f,$ff,$f8
        .byte $3f,$ff,$fc,$3f,$ff,$fc,$7f,$ff,$fe,$7f,$ff,$fe,$7f,$ff,$fe,$7f,$ff,$fe
        .byte $3f,$ff,$fc,$3f,$ff,$fc,$1f,$ff,$f8,$1f,$ff,$f8,$0f,$ff,$f0,$07,$ff,$e0
        .byte $01,$ff,$80,$00,$7e,$00,$00,$00,$00,0

        .enc "screen"           ; texts below are screen codes (upper/lower case font)
t_dev   .text "DEV"

t_title .byte 5, YELLOW
        .text "GAME NAME", 0
        .if DEMO
        .byte 7, LIGHTRED
        .text "DEMO", 0
        .fi
        .byte 10, LIGHTGREY
        .text VERSION, 0
        .byte 13, CYAN
        .text "Created By Mark Stronks, Stronkie Soft", 0
        .byte 15, GREY
        .text "(C) 2026", 0
        .byte 19, WHITE
        .text "Press FIRE or SPACE to start", 0
        .byte 22, DARKGREY
        .text "M = music on/off", 0
        .byte $ff

t_game  .byte 1, GREY
        .text "Move with the joystick, FIRE = title", 0
        .byte $ff

zp_p    = $fb
zp_d    = $fd
zp_t    = $0a
zp_c    = $0b
zp_joy  = $0c
px      .byte 0
py      .byte 0
devmode .byte 0
frameflag .byte 0
