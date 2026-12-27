; runs at &A000: shows LOADING.SCR, loads GAME.BIN (+ GAME.B4..B7 into the extra 64K) and starts it   (rasm)
	org #A000
start	di
	ld hl,#B941
	ld (#39),hl
	ld sp,#A3FE
	exx
	ld bc,#7F8D
	exx
	ei
	ld a,255
	call #BC6B		; no cassette/disc messages
	xor a
	call #BC0E		; mode 0 (clears)
	ld bc,0
	call #BC38
	xor a
blk	push af
	ld bc,0
	call #BC32
	pop af
	inc a
	cp 16
	jr nz,blk
	call #BD19
	call #BD19
	ld hl,scr
	ld b,11
	ld de,#C000
	call load
	ld hl,#C7D1		; colours are in the first gap of the picture
	xor a
pal	push af
	push hl
	ld b,(hl)
	ld c,b
	call #BC32
	pop hl
	inc hl
	pop af
	inc a
	cp 16
	jr nz,pal
	ld b,(hl)
	ld c,b
	push hl
	call #BC38
	pop hl
	inc hl
	ld a,(hl)
	ld (banks),a
	or a
	jr z,main
	ld a,#C4
bk	push af
	ld b,#7F
	ld c,a
	out (c),c
	ld hl,bn
	ld b,7
	ld de,#4000
	call load
	ld hl,bn+6
	inc (hl)
	pop af
	inc a
	ld hl,banks
	dec (hl)
	jr nz,bk
	ld bc,#7FC0
	out (c),c
main	ld hl,gm
	ld b,8
	ld de,#100
	call load
	jp #100
load	push de
	ld de,#A400
	call #BC77
	pop hl
	jr nc,bad
	call #BC83
	jr nc,bad
	jp #BC7A
bad	ld bc,#7F10		; red border = disc error
	out (c),c
	ld c,#4C
	out (c),c
	jr bad
scr	defb "LOADING.SCR"
bn	defb "GAME.B4"
gm	defb "GAME.BIN"
banks	defb 0
