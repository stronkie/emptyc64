; =============================================================
;  c64.asm - hardware names and small macros (Stronkie Soft C64 toolkit)
;  .include "../../lib/c64.asm" at the top of a game (no code, only names)
; =============================================================

VIC      = $d000
SPR_X    = $d000                ; sprite n x = SPR_X + n*2
SPR_Y    = $d001
SPR_XMSB = $d010
SCROLY   = $d011                ; bit 7 = raster bit 8, bit 5 = bitmap, bit 4 = screen on
RASTER   = $d012
SPR_ENA  = $d015
SCROLX   = $d016                ; bit 4 = multicolour, bit 3 = 40 columns
SPR_EXPY = $d017
VMCSB    = $d018                ; screen / charset / bitmap address
VICIRQ   = $d019
IRQMASK  = $d01a
SPR_PRI  = $d01b
SPR_MC   = $d01c
SPR_EXPX = $d01d
SPR_SS   = $d01e                ; sprite-sprite collisions
SPR_SB   = $d01f                ; sprite-background collisions
BORDER   = $d020
BGCOL0   = $d021
BGCOL1   = $d022
BGCOL2   = $d023
SPR_MC0  = $d025
SPR_MC1  = $d026
SPR_COL  = $d027                ; sprite n colour = SPR_COL + n
SID      = $d400
SIDVOL   = $d418
COLRAM   = $d800
CIA1PRA  = $dc00                ; joystick port 2 / keyboard columns
CIA1PRB  = $dc01                ; joystick port 1 / keyboard rows
CIA1ICR  = $dc0d
CIA2PRA  = $dd00                ; bits 0-1: VIC bank (inverted)
CIA2ICR  = $dd0d

; kernal
SETLFS   = $ffba
SETNAM   = $ffbd
OPEN     = $ffc0
CLOSE    = $ffc3
CHKIN    = $ffc6
CHKOUT   = $ffc9
CLRCHN   = $ffcc
CHRIN    = $ffcf
CHROUT   = $ffd2
LOAD     = $ffd5
SAVE     = $ffd8
GETIN    = $ffe4
IRQVEC   = $0314                ; kernal IRQ vector (exit with jmp $ea81 / $ea31)

; colours
BLACK = 0
WHITE = 1
RED = 2
CYAN = 3
PURPLE = 4
GREEN = 5
BLUE = 6
YELLOW = 7
ORANGE = 8
BROWN = 9
LIGHTRED = 10
DARKGREY = 11
GREY = 12
LIGHTGREEN = 13
LIGHTBLUE = 14
LIGHTGREY = 15

; BASIC line "2026 SYS2061" so the program starts with RUN - put it first:
;        *= $0801
;        #basic_stub start
basic_stub .macro
        .word +, 2026
        .null $9e, format("%d", \1)
+       .word 0
        .endm

; set the raster IRQ: #set_irq handler, line
set_irq .macro
        lda #<\1
        sta IRQVEC
        lda #>\1
        sta IRQVEC+1
        lda #\2
        sta RASTER
        .endm
