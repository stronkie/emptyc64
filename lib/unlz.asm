; =============================================================
;  unlz.asm - depacker for tools/c64lz.py data (Stronkie Soft C64 toolkit)
;
;  Set lz_src (packed data) and lz_dst (where it goes), then jsr unlz.
;  Uses zero page lz_src, lz_dst, lz_ref (6 bytes, default $f9-$fe;
;  define LZ_ZP before including to move them) and A, X, Y.
;  Packed data may overlap the output if it sits at the END of the
;  area (that is what tools/crunch.py does).
; =============================================================

        .weak
LZ_ZP   = $f9
        .endweak
lz_ref  = LZ_ZP
lz_src  = LZ_ZP+2
lz_dst  = LZ_ZP+4

unlz    ldy #0
_next   lda (lz_src),y          ; token
        inc lz_src
        bne +
        inc lz_src+1
+       cmp #$80
        bcs _match
        tax                     ; literal run of A+1 bytes
        inx
_lit    lda (lz_src),y
        sta (lz_dst),y
        inc lz_src
        bne +
        inc lz_src+1
+       inc lz_dst
        bne +
        inc lz_dst+1
+       dex
        bne _lit
        beq _next
_match  cmp #$ff
        beq _done
        sec
        sbc #$7d                ; length 3..129
        tax
        lda lz_dst              ; ref = dst - distance
        sec
        sbc (lz_src),y
        sta lz_ref
        iny
        lda lz_dst+1
        sbc (lz_src),y
        sta lz_ref+1
        dey
        lda lz_src
        clc
        adc #2
        sta lz_src
        bcc _copy
        inc lz_src+1
_copy   lda (lz_ref),y
        sta (lz_dst),y
        inc lz_ref
        bne +
        inc lz_ref+1
+       inc lz_dst
        bne +
        inc lz_dst+1
+       dex
        bne _copy
        beq _next
_done   rts
