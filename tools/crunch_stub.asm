; crunch_stub.asm - self-extracting stub for tools/crunch.py (do not use directly)
; Defines from crunch.py: PACKED (file), HIGH (where the packed data runs from),
; OUTADDR (where the program goes), ENTRY (where to jump), FINAL01 ($01 after)

        *= $0801
        .word (+), 2026
        .null $9e, format("%d", start)
+       .word 0

start   sei
        lda #$34                ; all RAM, so the packed data can sit up to $fff0
        sta $01
        ; copy the block (packed data + depacker) up to HIGH, from the top down
        ldx #>(blk_end-blk)
        ldy #<(blk_end-blk)
        beq _pages
_part   dey
        lda blk+((blk_end-blk) & $ff00),y
        sta HIGH+((blk_end-blk) & $ff00),y
        tya
        bne _part
_pages  cpx #0
        beq _go
        lda #<(blk+((blk_end-blk) & $ff00))
        sta $fb
        lda #>(blk+((blk_end-blk) & $ff00))
        sta $fc
        lda #<(HIGH+((blk_end-blk) & $ff00))
        sta $fd
        lda #>(HIGH+((blk_end-blk) & $ff00))
        sta $fe
_pl     dec $fc
        dec $fe
        ldy #0
_pb     dey
        lda ($fb),y
        sta ($fd),y
        tya
        bne _pb
        dex
        bne _pl
_go     jmp core

blk     .binary PACKED
        .logical HIGH + (* - blk)
core    lda #<HIGH
        sta lz_src
        lda #>HIGH
        sta lz_src+1
        lda #<OUTADDR
        sta lz_dst
        lda #>OUTADDR
        sta lz_dst+1
        jsr unlz
        ; the last steps run from $0100: this code may sit under a ROM
        ; ($a000-$bfff, $e000-$ffff) that switching $01 brings back
        ldx #tramp_end-tramp-1
-       lda tramp,x
        sta $0100,x
        dex
        bpl -
        jmp $0100
tramp   lda #FINAL01
        sta $01
        cli
        jmp ENTRY
tramp_end
        .include "../lib/unlz.asm"
        .here
blk_end
