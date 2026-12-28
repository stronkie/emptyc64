;; Stronkie Soft CPC6128 toolkit - start-up + hardware library (sdasz80)
;; Loaded at &0100, linked FIRST so everything here stays below &4000
;; (needed for the routines that switch RAM banks at &4000-&7FFF).
	.module crt0
	.globl	_main
	.globl	_keymap, _frame, _kbd_on
	.globl	_bmode, _bpal, _bpens, _bsplit, _bdelay
	.globl	_vsync, _setcrtc_r7
	.globl	_blit, _blitm, _grab, _fillb, _tile, _tilemap8
	.globl	_putg1, _putg0, _ink, _paper
	.globl	_bank, _bankcopy, _unzx0, _unzx0bank
	.globl	_fw_on, _fw_off, _fload_, _fsave_, _chain_, _fio_name, _fio_len, _fio_addr, _fio_size
	.globl	_rnd, _seed, _font8, _mus_play, _mus_stop, _sfx_, _mus_on, _music_vol
	.globl	_wait300
	.globl  l__INITIALIZER, s__INITIALIZER, s__INITIALIZED, s__DATA, l__DATA, l__INITIALIZED

	.area	_HEADER (ABS)
	.area	_HOME
	.area	_CODE
	.area	_INITIALIZER
	.area	_GSINIT
	.area	_GSFINAL
	.area	_DATA
	.area	_INITIALIZED
	.area	_BSEG
	.area	_BSS
	.area	_HEAP

curbank	.equ	0xA100			; fixed: must stay visible when a bank is switched in
	.area	_CODE
start::
	jp	go
	.ascii	"STRONKIE SOFT 2026"
go:	di
	ld	sp,#0xA400
	ld	a,#0xC0
	ld	(curbank),a
	xor	a			; clear BSS / DATA
	ld	hl,#s__DATA
	ld	bc,#l__DATA
	ld	a,b
	or	c
	jr	z,1$
	ld	(hl),#0
	dec	bc
	ld	a,b
	or	c
	jr	z,1$
	ld	d,h
	ld	e,l
	inc	de
	ldir
1$:	ld	bc,#l__INITIALIZER
	ld	a,b
	or	c
	jr	z,2$
	ld	de,#s__INITIALIZED
	ld	hl,#s__INITIALIZER
	ldir
2$:	ei
	;; bring AMSDOS back after RUN"file (firmware reset the ROMs)
	ld	hl,(0xBE7D)
	ld	a,(hl)
	push	af
	ld	c,#7
	ld	de,#0x0040
	ld	hl,#0xB0FF
	call	0xBCCE
	pop	af
	ld	hl,(0xBE7D)
	ld	(hl),a
	ld	a,#0xFF
	ld	(0xBE78),a		; no "Retry, Ignore or Cancel?" texts
	;; copy the ROM font (chars 32-127)
	ld	hl,#fcopy		; (run from high RAM: the ROM covers &0000-&3FFF)
	ld	de,#0xA500
	ld	bc,#fcopy_e-fcopy
	ldir
	call	0xA500
	ld	hl,#0xA000		; mode 0 mask table: pen 0 = transparent
	ld	c,#0
3$:	ld	a,c
	ld	b,#0
	and	#0xAA
	jr	z,4$
	jr	5$
4$:	ld	b,#0xAA
5$:	ld	a,c
	and	#0x55
	jr	nz,6$
	ld	a,b
	or	#0x55
	ld	b,a
6$:	ld	(hl),b
	inc	hl
	inc	c
	jr	nz,3$
	call	_fw_off
	call	gsinit
	call	_main
	jp	0

fcopy:	call	0xB906			; lower ROM on
	push	af
	ld	hl,#0x3900
	ld	de,#_font8
	ld	bc,#768
	ldir
	pop	af
	jp	0xB90C			; ROM state back
fcopy_e:
	.area	_GSINIT
gsinit:
	.area	_GSFINAL
	ret

	.area	_CODE
;; ------------------------------------------------------------------
;; interrupts: ours in the game, the firmware's during disc access
;; ------------------------------------------------------------------
_fw_off::				; firmware off, our interrupt on
	di
	ld	a,#0xC3
	ld	(0x0038),a
	ld	hl,#isr
	ld	(0x0039),hl
	ld	bc,#0x7FC0
	out	(c),c
	ei
	ret
_fw_on::				; firmware interrupt back (disc)
	di
	ld	hl,#0xB941
	ld	(0x0039),hl
	exx
	ld	a,(_bmode+1)
	or	#0x8C
	ld	c,a
	ld	b,#0x7F
	exx
	xor	a
	ex	af,af'
	xor	a
	ex	af,af'
	call	ay_quiet
	ei
	ret

isr:	push	af
	push	bc
	push	de
	push	hl
	ld	a,(curbank)
	push	af
	ld	bc,#0x7FC0		; our variables may be under the bank window
	out	(c),c
	ld	b,#0xF5
	in	a,(c)
	rra
	jr	nc,isr_mid
	xor	a
	ld	(intn),a
	call	setband0
	ld	hl,(_frame)
	inc	hl
	ld	(_frame),hl
	jr	isr_x
isr_mid:
	ld	a,(intn)
	inc	a
	ld	(intn),a
	cp	#1
	jr	z,isr_work
	ld	b,a
	ld	a,(_bsplit)
	or	a
	jr	z,isr_x
	ld	a,b
	cp	#6
	jr	nc,isr_x
	dec	a			; int 2..5 -> band 1..4
	cp	#1
	jr	nz,1$
	ld	hl,#_bdelay
	ld	b,(hl)
	inc	b
2$:	djnz	2$
1$:	call	setband
	jr	isr_x
isr_work:				; music + keys once per frame, above the picture
	push	ix
	push	iy
	call	keyscan
	call	player
	pop	iy
	pop	ix
isr_x:	pop	af
	ld	b,#0x7F
	out	(c),a
	pop	hl
	pop	de
	pop	bc
	pop	af
	ei
	ret

setband0:
	xor	a
setband:				; A = band 0-4
	ld	e,a
	ld	d,#0
	ld	hl,#_bmode
	add	hl,de
	ld	a,(hl)
	or	#0x8C			; ROMs off + mode
	ld	b,#0x7F
	out	(c),a
	ld	hl,#_bpal
	ld	a,e
	add	a,a
	add	a,a
	add	a,a
	add	a,a
	add	a,e			; *17
	ld	e,a
	add	hl,de
	ld	a,(_bpens)
	ld	e,a
	ld	c,#0
1$:	out	(c),c
	ld	a,(hl)
	out	(c),a
	inc	hl
	inc	c
	dec	e
	jr	nz,1$
	ld	a,(_bpens)		; border colour = entry 16
	ld	c,a
	ld	a,#16
	sub	c
	ld	e,a
	add	hl,de
	ld	c,#16
	out	(c),c
	ld	a,(hl)
	out	(c),a
	ret

keyscan:
	ld	a,(_kbd_on)
	or	a
	ret	z
	ld	hl,#_keymap
	ld	bc,#0xF40E
	out	(c),c
	ld	b,#0xF6
	in	a,(c)
	and	#0x30
	ld	c,a
	or	#0xC0
	out	(c),a
	out	(c),c
	inc	b
	ld	a,#0x92
	out	(c),a
	push	bc
	set	6,c
	ld	e,#10
1$:	ld	b,#0xF6
	out	(c),c
	ld	b,#0xF4
	in	a,(c)
	cpl
	ld	(hl),a
	ld	d,a			; remember it for in(): a short tap is not lost when the game is busy
	push	hl
	ld	a,l
	add	a,#10
	ld	l,a
	jr	nc,2$
	inc	h
2$:	ld	a,(hl)
	or	d
	ld	(hl),a
	pop	hl
	inc	hl
	inc	c
	dec	e
	jr	nz,1$
	pop	bc
	ld	a,#0x82
	out	(c),a
	dec	b
	out	(c),c
	ret

_vsync::				; wait for the next frame
	ld	hl,(_frame)
1$:	halt
	ld	a,(_frame)
	cp	l
	jr	z,1$
	ret
_wait300::				; wait one 1/300 s interrupt
	halt
	ret
_setcrtc_r7::				; u8 r7: picture position (30 = normal, 29 = 8 lines lower)
	ld	hl,#2
	add	hl,sp
	ld	a,(hl)
	ld	bc,#0xBC07
	out	(c),c
	inc	b
	out	(c),a
	ret

;; ------------------------------------------------------------------
;; screen. x in bytes (0-79), y in lines (0-199)
;; ------------------------------------------------------------------
scraddr:				; E=x byte, D=line -> HL address  (uses A,BC)
	ld	a,d
	and	#0xF8
	ld	l,a			; row*8
	ld	h,#0
	ld	c,l
	ld	b,h
	add	hl,hl			; *16
	add	hl,hl			; *32
	add	hl,bc			; *40
	add	hl,hl			; *80
	ld	a,d
	and	#7
	add	a,a
	add	a,a
	add	a,a
	or	#0xC0
	add	a,h
	ld	h,a
	ld	d,#0
	add	hl,de
	ret
	.macro	NEXTLINE lbl		; HL = next line
	ld	a,h
	add	a,#8
	ld	h,a
	jr	nc,lbl
	ld	bc,#0xC050
	add	hl,bc
lbl:
	.endm

args5:					; (x,y,w,h,ptr) from the stack: HL=scr, DE=ptr, IXL=w, IXH=h
	ld	hl,#6
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	a,(hl)
	ld	(bw),a
	inc	hl
	ld	a,(hl)
	ld	(bh),a
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	push	bc
	call	scraddr
	pop	de
	ret

_blit::					; blit(x,y,w,h,ptr)
	push	ix
	call	args5
	ld	a,(bw)
	.db	0xDD,0x6F	; ld	ixl,a
	ld	a,(bh)
	.db	0xDD,0x67	; ld	ixh,a
1$:	push	hl
	ex	de,hl
	ld	b,#0
	.db	0xDD,0x4D	; ld	c,ixl
	ldir
	ex	de,hl
	pop	hl
	NEXTLINE 2$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	pop	ix
	ret

_grab::					; grab(x,y,w,h,buf): screen -> memory
	push	ix
	call	args5
	ld	a,(bw)
	.db	0xDD,0x6F	; ld	ixl,a
	ld	a,(bh)
	.db	0xDD,0x67	; ld	ixh,a
1$:	push	hl
	ld	b,#0
	.db	0xDD,0x4D	; ld	c,ixl
	ldir
	pop	hl
	NEXTLINE 2$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	pop	ix
	ret

_blitm::				; mode 0 sprite, pen 0 see-through
	push	ix
	call	args5
	ld	a,(bh)
	.db	0xDD,0x67	; ld	ixh,a
1$:	push	hl
	ld	a,(bw)
	.db	0xDD,0x6F	; ld	ixl,a
3$:	ld	a,(de)
	or	a
	jr	z,4$
	ld	c,a
	push	hl
	ld	h,#0xA0
	ld	l,a
	ld	b,(hl)
	pop	hl
	ld	a,(hl)
	and	b
	or	c
	ld	(hl),a
4$:	inc	hl
	inc	de
	.db	0xDD,0x2D	; dec	ixl
	jr	nz,3$
	pop	hl
	NEXTLINE 2$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	pop	ix
	ret

_fillb::				; fillb(x,y,w,h,byte)
	push	ix
	call	args5
	ld	a,(bw)			; nothing to fill: a bar of 0 wide
	or	a
	jr	nz,4$
	pop	ix
	ret
4$:	ld	a,(bh)
	.db	0xDD,0x67	; ld	ixh,a
1$:	push	hl
	ld	a,(bw)
	ld	b,a
	ld	a,e
3$:	ld	(hl),a
	inc	hl
	djnz	3$
	pop	hl
	NEXTLINE 2$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	pop	ix
	ret

;; ------------------------------------------------------------------
;; moving sprites without flicker: a clean copy of the whole screen waits in an extra bank (_bgbank, normally 4).
;; the sprite data may not be in &4000-&7FFF: give the file with the sprites first to cc.sh
;; ------------------------------------------------------------------
bgon:	ld	bc,(bw)			; our variables may lie under the window: sizes in fixed memory
	ld	(0xA102),bc
	ld	a,(_sprm)
	ld	(0xA104),a
	ld	a,(_bgbank)
	jp	setbank
_sprbg::				; sprbg(x,y,w,h,ptr): clean background + sprite (pen 0 see-through) in one pass
	push	ix
	call	args5
	push	hl
	call	bgon
	pop	hl
	ld	a,(0xA103)
	.db	0xDD,0x67	; ld	ixh,a
	ld	a,(0xA104)
	or	a
	jr	nz,11$
1$:	push	hl
	ld	a,(0xA102)
	.db	0xDD,0x6F	; ld	ixl,a
3$:	ld	a,(de)
	inc	de
	or	a
	jr	z,4$
	ld	c,a
	ld	b,#0xA0
	ld	a,(bc)
	res	7,h
	and	(hl)
	or	c
	set	7,h
	ld	(hl),a
	inc	hl
	.db	0xDD,0x2D	; dec	ixl
	jr	nz,3$
	jr	5$
4$:	res	7,h
	ld	a,(hl)
	set	7,h
	ld	(hl),a
	inc	hl
	.db	0xDD,0x2D	; dec	ixl
	jr	nz,3$
5$:	pop	hl
	NEXTLINE 2$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	jr	bgx
11$:	push	hl			; mask + byte
	ld	a,(0xA102)
	ld	b,a
13$:	ld	a,(de)
	inc	de
	res	7,h
	and	(hl)
	set	7,h
	ld	c,a
	ld	a,(de)
	inc	de
	or	c
	ld	(hl),a
	inc	hl
	djnz	13$
	pop	hl
	NEXTLINE 12$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,11$
bgx:	pop	ix
	xor	a
	jp	setbank
_clean::				; clean(x,y,w,h): background back on the screen
	push	ix
	call	args5
	push	hl
	call	bgon
	pop	hl
	ld	a,(0xA103)
	.db	0xDD,0x67	; ld	ixh,a
1$:	push	hl
	ld	d,h
	ld	e,l
	res	7,h
	ld	a,(0xA102)
	ld	c,a
	ld	b,#0
	ldir
	pop	hl
	NEXTLINE 2$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	jr	bgx
_tobg::					; tobg(x,y,w,h): this part of the screen becomes background
	push	ix
	call	args5
	push	hl
	call	bgon
	pop	hl
	ld	a,(0xA103)
	.db	0xDD,0x67	; ld	ixh,a
1$:	push	hl
	ld	d,h
	ld	e,l
	res	7,d
	ld	a,(0xA102)
	ld	c,a
	ld	b,#0
	ldir
	pop	hl
	NEXTLINE 2$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	jp	bgx
_blitbg::				; blitbg(x,y,w,h,ptr): draw in the background only (then clean() shows it)
	push	ix
	call	args5
	push	hl
	call	bgon
	pop	hl
	ld	a,(0xA103)
	.db	0xDD,0x67	; ld	ixh,a
1$:	push	hl
	res	7,h
	ex	de,hl
	ld	a,(0xA102)
	ld	c,a
	ld	b,#0
	ldir
	ex	de,hl
	pop	hl
	NEXTLINE 2$
	.db	0xDD,0x25	; dec	ixh
	jr	nz,1$
	jp	bgx

chaddr:					; E=col 0-39, D=row 0-24 -> HL
	ld	a,d
	add	a,a
	add	a,a
	add	a,d			; *5
	ld	l,a
	ld	h,#0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	add	hl,hl			; *80
	ld	d,#0xC0
	sla	e
	add	hl,de
	ret

_tile::					; tile(col,row,ptr16): one 2 byte x 8 line cell
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	push	bc
	call	chaddr
	pop	de
tile_de:
	ld	b,#8
1$:	ld	a,(de)
	ld	(hl),a
	inc	de
	inc	l
	ld	a,(de)
	ld	(hl),a
	inc	de
	dec	l
	ld	a,h
	add	a,#8
	ld	h,a
	djnz	1$
	ret

_tilemap8::				; tilemap8(map,tiles,col,row,w,h): draw a map of tile numbers
	push	ix
	ld	ix,#4
	add	ix,sp
	ld	e,4(ix)
	ld	d,5(ix)
	call	chaddr
	ld	e,0(ix)
	ld	d,1(ix)
	ld	b,7(ix)
1$:	push	bc
	push	hl
	ld	b,6(ix)
2$:	push	bc
	ld	a,(de)
	inc	de
	push	de
	push	hl
	ld	l,a
	ld	h,#0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	add	hl,hl
	ld	e,2(ix)
	ld	d,3(ix)
	add	hl,de
	ex	de,hl
	pop	hl
	push	hl
	call	tile_de
	pop	hl
	inc	hl
	inc	hl
	pop	de
	pop	bc
	djnz	2$
	pop	hl
	ld	bc,#80
	add	hl,bc
	pop	bc
	djnz	1$
	pop	ix
	ret

_putg1::				; mode 1 character: putg1(col,row,glyph8) colours _ink/_paper
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	push	bc
	call	chaddr
	pop	de
	push	ix
	ld	a,(_ink)
	call	pen1
	.db	0xDD,0x6F	; ld	ixl,a
	ld	a,(_paper)
	call	pen1
	.db	0xDD,0x67	; ld	ixh,a
	ld	b,#8
1$:	push	bc
	ld	a,(de)
	inc	de
	ld	c,a
	rrca
	rrca
	rrca
	rrca
	call	exp1
	ld	(hl),a
	inc	l
	ld	a,c
	call	exp1
	ld	(hl),a
	dec	l
	ld	a,h
	add	a,#8
	ld	h,a
	pop	bc
	djnz	1$
	pop	ix
	ret
exp1:	and	#15			; 4 bits -> mode 1 byte
	ld	b,a
	rlca
	rlca
	rlca
	rlca
	or	b
	ld	b,a			; mask
	.db	0xDD,0xA5	; and	ixl
	push	af
	ld	a,b
	cpl
	.db	0xDD,0xA4	; and	ixh
	ld	b,a
	pop	af
	or	b
	ret
pen1:	ld	b,#0			; pen 0-3 -> solid byte
	rra
	jr	nc,1$
	ld	b,#0xF0
1$:	rra
	ld	a,b
	ret	nc
	or	#0x0F
	ret

_putg0::				; mode 0 small char (4 pixels = 1 column): glyph rows are 4 bits
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	push	bc
	call	chaddr
	pop	de
	push	ix
	ld	a,(_ink)
	call	pen0
	.db	0xDD,0x6F	; ld	ixl,a
	ld	a,(_paper)
	call	pen0
	.db	0xDD,0x67	; ld	ixh,a
	ld	b,#8
1$:	push	bc
	ld	a,(de)
	inc	de
	ld	c,a
	rrca
	rrca
	call	exp0
	ld	(hl),a
	inc	l
	ld	a,c
	call	exp0
	ld	(hl),a
	dec	l
	ld	a,h
	add	a,#8
	ld	h,a
	pop	bc
	djnz	1$
	pop	ix
	ret
exp0:	ld	b,#0			; 2 bits -> mode 0 byte
	rra
	jr	nc,1$
	ld	b,#0x55
1$:	rra
	ld	a,b
	jr	nc,2$
	or	#0xAA
2$:	ld	b,a
	.db	0xDD,0xA5	; and	ixl
	push	af
	ld	a,b
	cpl
	.db	0xDD,0xA4	; and	ixh
	ld	b,a
	pop	af
	or	b
	ret
pen0:	push	hl			; pen 0-15 -> solid mode 0 byte
	ld	hl,#pen0tab
	add	a,l
	ld	l,a
	jr	nc,1$
	inc	h
1$:	ld	a,(hl)
	pop	hl
	ret
	.globl	_pen0tab
_pen0tab::
pen0tab: .db	0x00,0xC0,0x0C,0xCC,0x30,0xF0,0x3C,0xFC,0x03,0xC3,0x0F,0xCF,0x33,0xF3,0x3F,0xFF

;; ------------------------------------------------------------------
;; RAM banks (the extra 64K): bank 4-7 at &4000, 0 = normal
;; ------------------------------------------------------------------
_bank::
	ld	hl,#2
	add	hl,sp
	ld	a,(hl)
setbank: or	#0xC0
	ld	(curbank),a
	ld	b,#0x7F
	out	(c),a
	ret
_bankcopy::				; bankcopy(bank,src,dst,len)  dst must be outside &4000-&7FFF
	ld	hl,#2
	add	hl,sp
	ld	a,(hl)
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	push	de
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	pop	hl
	push	bc
	call	setbank
	pop	bc
	ldir
	xor	a
	jp	setbank
_unzx0bank::				; unzx0bank(bank,src,dst)
	ld	hl,#2
	add	hl,sp
	ld	a,(hl)
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	c,(hl)
	inc	hl
	ld	b,(hl)
	push	de
	push	bc
	call	setbank
	pop	de
	pop	hl
	push	ix
	call	dzx0
	pop	ix
	xor	a
	jp	setbank
_unzx0::				; unzx0(src,dst)
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	a,(hl)
	inc	hl
	ld	h,(hl)
	ld	l,a
	ex	de,hl
dzx0:					; ZX0 decoder by Einar Saukas (standard, forward)
	ld	bc,#0xFFFF
	push	bc
	inc	bc
	ld	a,#0x80
dz_lit:	call	dz_elias
	ldir
	add	a,a
	jr	c,dz_new
	call	dz_elias
dz_copy: ex	(sp),hl
	push	hl
	add	hl,de
	ldir
	pop	hl
	ex	(sp),hl
	add	a,a
	jr	nc,dz_lit
dz_new:	pop	bc
	ld	c,#0xFE
	call	dz_loop
	inc	c
	ret	z
	ld	b,c
	ld	c,(hl)
	inc	hl
	rr	b
	rr	c
	push	bc
	ld	bc,#1
	call	nc,dz_back
	inc	bc
	jr	dz_copy
dz_elias: inc	c
dz_loop: add	a,a
	jr	nz,dz_skip
	ld	a,(hl)
	inc	hl
	rla
dz_skip: ret	c
dz_back: add	a,a
	rl	c
	rl	b
	jr	dz_loop

;; ------------------------------------------------------------------
;; ------------------------------------------------------------------
_chain_::				; load fio_name as a new program at &0100 and start it (after fw_on). &A180-&A1FF and the extra banks stay as they are
	ld	hl,#_fio_name
	ld	de,#0xA160
	ld	bc,#16
	ldir
	ld	a,(_fio_len)
	ld	b,a
	push	bc
	ld	hl,#chn
	ld	de,#0xA110
	ld	bc,#chn_e-chn
	ldir
	pop	bc
	ld	sp,#0xA400
	jp	0xA110
chn:	ld	hl,#0xA160
	ld	de,#0xA400
	call	0xBC77
	jr	nc,1$
	ld	hl,#0x0100
	call	0xBC83
	jr	nc,1$
	call	0xBC7A
	jp	0x0100
1$:	ld	bc,#0x7F10		; red border = disc error
	out	(c),c
	ld	c,#0x4C
	out	(c),c
	jr	1$
chn_e:
;; disc files through AMSDOS (call between fw_on and fw_off)
;; ------------------------------------------------------------------
_fload_::
	push	ix
	push	iy
	ld	a,(_fio_len)
	ld	b,a
	ld	hl,#_fio_name
	ld	de,#0xA400
	call	0xBC77
	jr	nc,fl_bad
	ld	hl,(_fio_addr)
	call	0xBC83
	push	af
	call	0xBC7A
	pop	af
	jr	nc,fl_bad2
	ld	l,#1
	jr	fl_end
fl_bad:	call	0xBC7D
fl_bad2: ld	l,#0
fl_end:	ld	a,l
	push	af
	call	motoroff
	pop	af
	pop	iy
	pop	ix
	ld	l,a
	ret
_fsave_::
	push	ix
	push	iy
	ld	a,(_fio_len)
	ld	b,a
	ld	hl,#_fio_name
	ld	de,#0xA400
	call	0xBC8C
	jr	nc,fs_bad
	ld	hl,(_fio_addr)
	ld	de,(_fio_size)
	ld	bc,#0
	ld	a,#2
	call	0xBC98
	jr	nc,fs_bad
	call	0xBC8F
	jr	nc,fs_bad
	ld	l,#1
	jr	fl_end
fs_bad:	call	0xBC92
	ld	l,#0
	jr	fl_end
motoroff:				; shorten the motor time-out and wait until AMSDOS stops it
	ld	b,#0
1$:	ld	a,(0xBE5F)
	or	a
	ret	z
	ld	hl,(0xBE69)		; ticks left in the motor ticker block
	ld	a,h
	or	a
	jr	nz,2$
	ld	a,l
	cp	#4
	jr	c,3$
2$:	ld	hl,#2
	ld	(0xBE69),hl
3$:	push	bc
	call	0xBD19
	pop	bc
	djnz	1$
	ret

;; ------------------------------------------------------------------
_fwinks_::				; give the firmware our colours, so the disc access keeps them
	push	ix
	ld	hl,#_fwi
	xor	a
1$:	push	af
	push	hl
	ld	b,(hl)
	ld	c,b
	call	0xBC32
	pop	hl
	pop	af
	inc	hl
	inc	a
	ld	bc,(_fwi_n)
	cp	c
	jr	nz,1$
	ld	a,(_fwi+16)
	ld	b,a
	ld	c,a
	call	0xBC38
	pop	ix
	ret
_rnd::					; 0-255 (16 bit xorshift)
	ld	hl,(_seed)
	ld	a,h
	or	l
	jr	nz,1$
	ld	hl,#0xACE1
1$:	ld	a,h
	rra
	ld	a,l
	rra
	xor	h
	ld	h,a
	ld	a,l
	rra
	ld	a,h
	rra
	xor	l
	ld	l,a
	xor	h
	ld	h,a
	ld	(_seed),hl
	ld	a,l
	ret				; result in A (sdcccall 1) and L

;; ------------------------------------------------------------------
;; AY music + sound effects, once per frame from the interrupt
;; song: 3 voices x (dw stream, dw envelope) ; stream: note,frames ... 0xFF
;; note 0 = rest, 1.. = note number, bit 7 = noise drum
;; ------------------------------------------------------------------
aywr:					; A = value, C = register
	ld	b,#0xF4
	out	(c),c
	ld	bc,#0xF6C0
	out	(c),c
	.db	0xED,0x71
	ld	b,#0xF4
	out	(c),a
	ld	bc,#0xF680
	out	(c),c
	.db	0xED,0x71
	ret
ay_quiet:
	ld	e,#8
1$:	ld	c,e
	xor	a
	call	aywr
	inc	e
	ld	a,e
	cp	#11
	jr	nz,1$
	ret

_mus_play::				; mus_play(song)
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ex	de,hl
	di
	ld	(ix_save),ix
	ld	ix,#voices
	ld	b,#3
1$:	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	0(ix),e			; position
	ld	1(ix),d
	ld	2(ix),e			; loop start
	ld	3(ix),d
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	4(ix),e			; envelope start
	ld	5(ix),d
	ld	6(ix),e
	ld	7(ix),d
	ld	8(ix),#1		; frames left
	ld	9(ix),#0		; note
	ld	de,#10
	add	ix,de
	djnz	1$
	ld	a,(hl)			; 1 = loop
	ld	(mloop),a
	ld	ix,(ix_save)
	ld	a,#1
	ld	(mplay),a
	ei
	ret
_mus_stop::
	di
	xor	a
	ld	(mplay),a
	ld	(sfxn),a
	call	ay_quiet
	ei
	ret
_sfx_::					; sfx_(ptr): segments dur,per lo,hi,dlo,dhi,vol,voldec,noise ... 0
	ld	hl,#2
	add	hl,sp
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	di
	ld	(sfxp),de
	ld	a,#1
	ld	(sfxn),a
	xor	a
	ld	(sfxd),a
	ei
	ret

player:
	ld	a,#0x38			; tones on, noise off
	ld	(mixer),a
	xor	a
	ld	(regs+8),a
	ld	(regs+9),a
	ld	(regs+10),a
	ld	a,(mplay)
	or	a
	jp	z,pl_sfx
	ld	ix,#voices
	ld	iy,#regs
	ld	c,#0
pl_v:	push	bc
	dec	8(ix)
	jr	nz,pl_env
pl_next: ld	l,0(ix)
	ld	h,1(ix)
	ld	a,(hl)
	cp	#0xFF
	jr	nz,1$
	ld	a,(mloop)
	or	a
	jr	nz,2$
	ld	9(ix),#0		; song over: silent
	ld	8(ix),#200
	jr	pl_env
2$:	ld	a,2(ix)
	ld	0(ix),a
	ld	a,3(ix)
	ld	1(ix),a
	jr	pl_next
1$:	ld	9(ix),a
	inc	hl
	ld	a,(hl)
	ld	8(ix),a
	inc	hl
	ld	0(ix),l
	ld	1(ix),h
	ld	a,4(ix)			; restart the envelope
	ld	6(ix),a
	ld	a,5(ix)
	ld	7(ix),a
	ld	a,9(ix)
	or	a
	jr	z,pl_env
	bit	7,a
	jr	nz,3$
	ld	l,a			; note -> period
	ld	h,#0
	add	hl,hl
	ld	de,#periods-2
	add	hl,de
	ld	a,(hl)
	ld	0(iy),a
	inc	hl
	ld	a,(hl)
	ld	1(iy),a
	jr	pl_env
3$:	and	#31
	ld	(regs+6),a
pl_env:	ld	a,9(ix)
	or	a
	jr	z,pl_done
	ld	l,6(ix)
	ld	h,7(ix)
	ld	a,(hl)
	bit	7,a			; bit 7 = hold here
	jr	nz,1$
	inc	hl
	ld	6(ix),l
	ld	7(ix),h
1$:	and	#15
	ld	b,a
	ld	a,(_mus_on)
	or	a
	jr	z,pl_done
	ld	a,(_music_vol)
	ld	e,a
	ld	a,b
	sub	e
	jr	nc,2$
	xor	a
2$:	ld	b,a
	ld	a,8(ix)			; tiny gap at the end of a note
	cp	#2
	jr	nc,4$
	ld	b,#0
4$:	pop	de
	push	de
	ld	a,e			; voice number
	ld	hl,#regs+8
	add	a,l
	ld	l,a
	jr	nc,3$
	inc	h
3$:	ld	(hl),b
	bit	7,9(ix)
	jr	z,pl_done
	ld	hl,#noisemix		; drum: noise on, tone off
	ld	d,#0
	add	hl,de
	ld	a,(mixer)
	xor	(hl)
	ld	(mixer),a
pl_done:
	ld	de,#10
	add	ix,de
	inc	iy
	inc	iy
	pop	bc
	inc	c
	ld	a,c
	cp	#3
	jp	nz,pl_v

pl_sfx:	ld	a,(sfxn)		; effects take over channel C
	or	a
	jr	z,pl_out
	ld	a,(sfxd)
	or	a
	jr	nz,1$
	ld	hl,(sfxp)
	ld	a,(hl)
	or	a
	jr	nz,2$
	ld	(sfxn),a
	jr	pl_out
2$:	ld	de,#sfxd
	ld	bc,#8
	ldir
	ld	(sfxp),hl
1$:	ld	hl,#sfxd
	dec	(hl)
	ld	hl,(sfxper)
	ld	(regs+4),hl
	ld	de,(sfxdel)
	add	hl,de
	ld	(sfxper),hl
	ld	a,(sfxvol)
	ld	b,a
	rrca
	rrca
	rrca
	rrca
	and	#15
	ld	(regs+10),a
	ld	a,(sfxdec)
	ld	c,a
	ld	a,b
	sub	c
	jr	nc,3$
	xor	a
3$:	ld	(sfxvol),a
	ld	a,(mixer)
	and	#0x1B
	ld	b,a
	ld	a,(sfxnoi)
	or	a
	jr	z,4$
	ld	(regs+6),a
	ld	a,b
	and	#0xDF
	or	#4			; noise only
	ld	(mixer),a
	jr	pl_out
4$:	ld	a,b
	or	#0x20
	ld	(mixer),a

pl_out:	ld	a,(mixer)
	ld	(regs+7),a
	ld	hl,#regs
	ld	e,#0
1$:	ld	c,e
	ld	a,(hl)
	call	aywr
	inc	hl
	inc	e
	ld	a,e
	cp	#11
	jr	nz,1$
	ret
noisemix: .db	0x09,0x12,0x24
	.include "periods.inc"

	.area	_DATA
_frame::	.ds	2
_keymap::	.ds	10
_keyacc::	.ds	10		; must stay behind keymap
_intn::
intn:		.ds	1
_bpal::		.ds	85
_bsplit::	.ds	1
_bdelay::	.ds	1
bw:		.ds	1
bh:		.ds	1
_ink::		.ds	1
_paper::	.ds	1
_seed::		.ds	2
_bgbank::	.ds	1
_sprm::	.ds	1		; 1 = sprite data are pairs mask, byte (any screen mode)
_fwi::		.ds	17
_fwi_n::	.ds	2
_fio_name::	.ds	16
_fio_len::	.ds	1
_fio_addr::	.ds	2
_fio_size::	.ds	2
ix_save:	.ds	2
voices:		.ds	30
mloop:		.ds	1
mplay:		.ds	1
mixer:		.ds	1
regs:		.ds	14
sfxp:		.ds	2
sfxn:		.ds	1
sfxd:		.ds	1
sfxper:		.ds	2
sfxdel:		.ds	2
sfxvol:		.ds	1
sfxdec:		.ds	1
sfxnoi:		.ds	1
_font8::	.ds	768
	.area	_INITIALIZED
_bmode::	.ds	5
_bpens::	.ds	1
_kbd_on::	.ds	1
_mus_on::	.ds	1
_music_vol::	.ds	1
	.area	_INITIALIZER
	.db	1,1,1,1,1
	.db	4
	.db	1
	.db	1
	.db	2
