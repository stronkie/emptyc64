; =============================================================
;  SSINTRO - the Stronkie Soft boot intro for the Commodore 64
;  Stronkie Soft toolkit (stronkie/emptyc64), 2026
;
;  The Stronkie Soft logo fades in on a blue band, rainbow raster
;  bars run through the top and bottom border, the credit line
;  shimmers, a scroller runs along the bottom and an original SID
;  jingle plays. After 10 seconds (or SPACE / FIRE) everything
;  fades out and the intro loads and starts the game file GAMEFILE
;  from the same disk drive.
;
;  Build:  ./build.sh  (or tools/add_intro.py puts it on a game disk)
;  Defines (64tass -D):  GAMEFILE="game"   file to load after the intro
;                                           (lowercase, as c1541 shows it)
;                        GAMEJMP=0          0 = RUN it (BASIC SYS line),
;                                           else JMP to this address
;  Memory: $0400 text screen, $0c00 bitmap colours, $2000 bitmap,
;          $033c loader (copied there at the end), $4000 code + data
;  VIC bank 0: ROM upper/lower case font at $1800 for the text part.
; =============================================================

        .weak
GAMEFILE = "game"
GAMEJMP  = 0
        .endweak

TXTSCR  = $0400
BMPSCR  = $0c00
BITMAP  = $2000
MUS_ZP  = $02
zp_t    = $08                   ; temp
zp_p    = $09                   ; pointer (2)

LOGO_SCR = BMPSCR + LOGO_ROW*40
LOGO_COL = $d800 + LOGO_ROW*40
SCROLL_ROW = 23

LINE_TOP    = 8                 ; IRQ lines
LINE_BAND   = 66                ; blue band on (not a bad line)
LINE_BANDOFF= 164
LINE_SPLIT  = 170               ; bitmap -> text (last line of row 14)
LINE_SCROLL = 232
LINE_BOTTOM = 250

INTRO_FRAMES = 500              ; fade out starts after 10 s
FADE_SPEED   = 3                ; frames per fade step

; ---------------------------------------------------------------
        *= $0801
        .word (+), 2026
        .null $9e, format("%d", start)
+       .word 0
start   jmp main

; ---------------------------------------------------------------
        *= BITMAP + LOGO_ROW*320
        .binary "build/logo.bmp"

; ---------------------------------------------------------------
        *= $4000
main    sei
        lda #$7f                ; CIA timer IRQs off, the raster drives everything
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        lda #0
        sta $d020
        sta $d021
        sta $d015               ; no sprites
        lda #$0b                ; screen off while we set up
        sta $d011

        ; clear the text screen, bitmap colours, colour RAM, unused bitmap rows
        ldx #0
-       lda #$20
        sta TXTSCR,x
        sta TXTSCR+$100,x
        sta TXTSCR+$200,x
        sta TXTSCR+$2e8,x
        lda #0
        sta BMPSCR,x
        sta BMPSCR+$100,x
        sta BMPSCR+$200,x
        sta BMPSCR+$2e8,x
        sta $d800,x
        sta $d900,x
        sta $da00,x
        sta $dae8,x
        inx
        bne -
        ; (the bitmap rows above and below the logo are zeros in the file)

        ; texts (colour RAM stays black until the fade)
        lda #<texts
        sta zp_p
        lda #>texts
        sta zp_p+1
_txt    ldy #0
        lda (zp_p),y            ; row
        beq _txtdone
        tax
        lda rowlo,x
        sta _dst+1
        lda rowhi,x
        sta _dst+2
        iny
        lda (zp_p),y            ; colour
        sta rowcol,x
        iny
        lda (zp_p),y            ; first column
        clc
        adc _dst+1
        sta _dst+1
        bcc +
        inc _dst+2
+       iny
        lda (zp_p),y            ; length
        sta zp_t
        lda zp_p
        clc
        adc #4
        sta zp_p
        bcc +
        inc zp_p+1
+       ldy #0
-       lda (zp_p),y
_dst    sta TXTSCR,y
        iny
        cpy zp_t
        bne -
        tya
        clc
        adc zp_p
        sta zp_p
        bcc _txt
        inc zp_p+1
        bne _txt
_txtdone
        lda #3                  ; scroller colour (cyan)
        sta rowcol+SCROLL_ROW

        lda #0
        jsr set_level
        jsr music_init
        lda #0
        sta music_vol

        ; raster IRQ
        lda #<irq_top
        sta $0314
        lda #>irq_top
        sta $0315
        lda #LINE_TOP
        sta $d012
        lda #$1b
        sta $d011
        lda #1
        sta $d01a
        asl $d019
        cli

; ---------------------------------------------------------------
;  main loop - one pass per frame
; ---------------------------------------------------------------
loop    lda frameflag
        beq loop
        lda #0
        sta frameflag
        inc frame
        bne +
        inc frame+1
+
        ; SPACE or FIRE (either port) skips to the fade out
        lda state
        cmp #2
        bcs _nokey
        lda #$7f
        sta $dc00
        lda $dc01
        and #$10                ; SPACE (or fire on port 1)
        beq _skip
        lda $dc00
        and #$10                ; fire on port 2
        bne _nokey
_skip   lda #2
        sta state
        lda #FADE_SPEED
        sta fadetimer
_nokey
        lda state
        beq _fadein
        cmp #1
        beq _show
        ; state 2: fade out
        dec fadetimer
        bne _effects
        lda #FADE_SPEED
        sta fadetimer
        lda level
        beq _exit
        sec
        sbc #1
        jsr set_level
        jsr apply_all
        jmp _effects
_fadein dec fadetimer
        bne _effects
        lda #FADE_SPEED
        sta fadetimer
        lda level
        clc
        adc #1
        jsr set_level
        jsr apply_all
        lda level
        cmp #15
        bne _effects
        lda #1
        sta state
        bne _effects
_show   lda frame+1             ; time for the fade out?
        cmp #>INTRO_FRAMES
        bcc _shimmer
        lda frame
        cmp #<INTRO_FRAMES
        bcc _shimmer
        lda #2
        sta state
        lda #FADE_SPEED
        sta fadetimer
_shimmer                         ; colour wave over the credit line
        lda frame
        lsr
        sta zp_t
        ldx #39
-       txa
        clc
        adc zp_t
        and #15
        tay
        lda credit_cols,y
        sta $d800+18*40,x
        dex
        bpl -
_effects
        jsr scroller
        jmp loop

_exit   ; ---- everything is black: give the machine back and load the game
        sei
        lda #0
        sta $d01a
        asl $d019
        sta $d418
        lda #$0b
        sta $d011
        ldx #loader_end-loader-1
-       lda loader_src,x
        sta loader,x
        dex
        bpl -
        jmp loader

; ---------------------------------------------------------------
;  set_level: A = 0 (black) .. 15 (full colour)
; ---------------------------------------------------------------
set_level
        sta level
        asl
        asl
        asl
        asl
        tay
        ldx #0
-       lda fadetab,y
        sta curfade,x
        asl
        asl
        asl
        asl
        sta curfadehi,x
        iny
        inx
        cpx #16
        bne -
        lda level               ; music volume follows the fade
        sta music_vol
        ldx #BAND_COLOUR
        lda curfade,x
        sta bandcol
        rts

; apply the current fade to the logo and the texts
apply_all
        ldx #0
-       .for half := 0, half < 2, half += 1
        lda logo_scr+half*200,x
        and #$0f
        tay
        lda curfade,y
        sta zp_t
        lda logo_scr+half*200,x
        lsr
        lsr
        lsr
        lsr
        tay
        lda curfadehi,y
        ora zp_t
        sta LOGO_SCR+half*200,x
        ldy logo_col+half*200,x
        lda curfade,y
        sta LOGO_COL+half*200,x
        .next
        inx
        cpx #200
        beq +
        jmp -
+       ldx #24                 ; text rows
_row    lda rowcol,x
        beq _nextrow
        tay
        lda curfade,y
        sta zp_t
        lda rowlo,x
        sta zp_p
        lda rowhi,x
        clc
        adc #>($d800-TXTSCR)
        sta zp_p+1
        ldy #39
        lda zp_t
-       sta (zp_p),y
        dey
        bpl -
_nextrow
        dex
        cpx #14
        bne _row
        rts

; ---------------------------------------------------------------
;  scroller on row 23: 2 pixels per frame
; ---------------------------------------------------------------
scroller
        lda xscroll
        sec
        sbc #2
        and #7
        sta xscroll
        cmp #7
        bne _sdone
        ldx #0                  ; shift the row one character left
-       lda TXTSCR+SCROLL_ROW*40+1,x
        sta TXTSCR+SCROLL_ROW*40,x
        inx
        cpx #39
        bne -
_sget   ldy scrollpos
        lda scrolltext,y
        cmp #$ff
        bne +
        lda #0
        sta scrollpos
        beq _sget
+       sta TXTSCR+SCROLL_ROW*40+39
        inc scrollpos
_sdone  rts

; ---------------------------------------------------------------
;  raster IRQs
; ---------------------------------------------------------------
irq_top                         ; line 8: bitmap mode, top raster bars
        lda #$3b                ; bitmap on, 25 rows, yscroll 3
        sta $d011
        lda #$38                ; screen $0c00, bitmap $2000
        sta $d018
        lda #$18                ; multicolour, 40 columns
        sta $d016
        lda #0
        sta $d021
        ldx #0
        lda #12
        jsr bars
        ldx bandcol
        lda #LINE_BAND          ; blue band on at the start of line 66
-       cmp $d012
        bne -
        stx $d021
        lda #<irq_split
        ldx #>irq_split
        ldy #LINE_BANDOFF-2
        jmp next_irq

irq_split                       ; band off, then switch to text mode
        ldx #0
        lda #LINE_BANDOFF
-       cmp $d012
        bne -
        stx $d021
        lda #LINE_SPLIT
-       cmp $d012
        bne -
        lda #$1b                ; text mode
        sta $d011
        lda #$16                ; screen $0400, upper/lower case font $1800
        sta $d018
        lda #$08
        sta $d016
        lda #<irq_scroll
        ldx #>irq_scroll
        ldy #LINE_SCROLL
        jmp next_irq

irq_scroll                      ; smooth scroll for the bottom row
        lda xscroll
        sta $d016               ; 38 columns, so new letters slide in
        lda #<irq_bottom
        ldx #>irq_bottom
        ldy #LINE_BOTTOM
        jmp next_irq

irq_bottom                      ; bottom raster bars, music, frame tick
        lda #$08
        sta $d016
        ldx #32
        lda #252
        jsr bars
        jsr music_play
        inc frameflag
        inc barphase
        lda #<irq_top
        ldx #>irq_top
        ldy #LINE_TOP
next_irq
        sta $0314
        stx $0315
        sty $d012
        asl $d019
        jmp $ea81

; bars: A = first line (low byte), X = start in the colour table
; draws 32 lines of border colours, 2 lines per colour. The colour is
; looked up before the wait, so it changes right at the start of a line.
bars    sta zp_t
-       lda $d012
        cmp zp_t
        bne -
        txa
        clc
        adc barphase
        and #63
        sta _bi
        ldy #32
_bl     ldx _bi
        lda barcols,x
        tax
        lda curfade,x
        ldx $d012
-       cpx $d012
        beq -
        sta $d020
        tya
        and #1
        bne +
        lda _bi
        clc
        adc #1
        and #63
        sta _bi
+       dey
        bne _bl
        ldx $d012
-       cpx $d012
        beq -
        sty $d020               ; y = 0: black again
        rts
_bi     .byte 0

; ---------------------------------------------------------------
;  the loader: copied to $033c at the end, loads GAMEFILE and starts it
; ---------------------------------------------------------------
loader_src
        .logical $033c
loader  lda #$37
        sta $01
        jsr $fda3               ; IOINIT: CIAs, SID, keyboard
        jsr $fd15               ; RESTOR: kernal vectors
        jsr $ff5b               ; CINT: screen and VIC
        lda #0
        sta $d020
        sta $d021
        lda #$0b                ; screen stays off while loading
        sta $d011
        cli
        lda #_fname_end-_fname
        ldx #<_fname
        ldy #>_fname
        jsr $ffbd               ; SETNAM
        lda #1
        ldx $ba                 ; the drive the intro came from
        cpx #8
        bcs +
        ldx #8
+       ldy #1                  ; load to the file's own address
        jsr $ffba               ; SETLFS
        lda #0
        jsr $ffd5               ; LOAD
        bcs _err
        .if GAMEJMP == 0
        stx $2d                 ; end of the BASIC program
        sty $2e
        lda #$1b
        sta $d011
        jsr $a659               ; CLR + reset the text pointer
        jmp $a7ae               ; RUN
        .else
        jmp GAMEJMP
        .fi
_err    lda #2
        sta $d020
        lda #$1b
        sta $d011
        jmp ($a002)             ; BASIC warm start
_fname  .text GAMEFILE
_fname_end
        .here
loader_end = loader + (* - loader_src)
        .cerror loader_end > $03fc, "loader too big"

; ---------------------------------------------------------------
;  data
; ---------------------------------------------------------------
        .include "build/intro_data.asm"
        .include "build/jingle_data.asm"
        .include "../lib/music.asm"

logo_scr .binary "build/logo.scr"
logo_col .binary "build/logo.col"

rowlo   .for r := 0, r < 25, r += 1
        .byte <(TXTSCR + r*40)
        .next
rowhi   .for r := 0, r < 25, r += 1
        .byte >(TXTSCR + r*40)
        .next
rowcol  .fill 25, 0              ; text colour per row (0 = no text)

barcols ; 64 entries, rainbow bars with black gaps
        .byte 0,9,2,8,10,15,7,1,7,15,10,8,2,9,0,0
        .byte 0,6,4,14,3,13,1,1,13,3,14,4,6,0,0,0
        .byte 0,11,12,15,1,1,15,12,11,0,0,0,0,0,0,0
        .byte 0,9,8,7,1,7,8,9,0,0,0,0,0,0,0,0

curfade   .fill 16
curfadehi .fill 16
frameflag .byte 0
frame     .word 0
state     .byte 0               ; 0 fade in, 1 show, 2 fade out
level     .byte 0
fadetimer .byte FADE_SPEED
bandcol   .byte 0
barphase  .byte 0
xscroll   .byte 7
scrollpos .byte 0
