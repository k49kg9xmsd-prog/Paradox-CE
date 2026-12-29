;----------------------------------------
;
; Paradox 1.0 / Adapted from AsmHook2 - ASMHOOK.asm
; By RoccoLox Programs and Jacobly
; Copyright 2025 - 2026
;
;----------------------------------------

name := 'PARADOX'

clean:	assert	~ti.LoadHLInd_s xor ti.JErrorNo and not $FF
	ld	hl, ti.mpTmrCtrl + 1
	ld	a, (hl)
	and	a, l
	ld	(hl), a
	ex	(sp), hl
	ld	(hl), ti.JErrorNo and $FF
	jr	.restore
; Only a normal ASM return waits for ENTER. Use the physical key matrix,
; not GetKey, so another key is never consumed. Some games leave the
; keypad in single-scan mode. Refresh it until the released row is seen.
.good:	push	af
	ld	hl, ti.mpKeyMode
	ld	a, (hl)
	push	af
.scan:	ld	a, (hl)
	and	a, 3
	cp	a, ti.keyModeScan
	jr	z, .read
	ld	a, (hl)
	and	a, $FC
	or	a, ti.keyModeScanOnce
	ld	(hl), a
.wait:	ld	a, (hl)
	and	a, 3
	cp	a, ti.keyModeScanOnce
	jr	z, .wait
.read:	ld	a, (ti.kbdG6)
	and	a, ti.kbdEnter
	jr	nz, .scan
; The return path already disables interrupts before restoring SP.
; Start that critical section here so the pending key cannot change.
	di
	pop	af
	ld	(hl), a
; A scan code may already have been queued while the key was down.
; Discard only that ENTER, never a pending different key.
	ld	hl, ti.kbdScanCode
	ld	a, (hl)
	cp	a, ti.skEnter
	jr	nz, .done
	ld	(hl), 0
	ld	hl, ti.flags + ti.kbdFlags
	res	ti.kbdSCR, (hl)
	res	ti.kbdKeyPress, (hl)
.done:	pop	af
.restore:
	pop	hl, hl
	res	ti.numOP1, (hl)
	pop	bc, hl
	ld	de, (hl)
	ld	(hl), bc
	pop	hl
	di
	ld	sp, hl
	pop	hl
	ret
	.count := ($ - . + long - 1) / long
	db	$83
parser:	or	a, a
	jp	z, begin
	cp	a, 2
	jr	nz, .retz
	ld	a, b
	cp	a, $5D
	jr	z, .asm
	cp	a, $5E ; AsmComp(
	jp	z, asmCompCommand
.retz:	cp	a, a
	ret
.asm:	call	ti.ParsePrgmName
	call	ti.CkEndLin
	jr	z, .legal
	ld	(ti.curPC), bc
	cp	a, ti.tRParen
	call	z, ti.CkEndLin
	jp	nz, ti.ErrSyntax
.legal:	call	ti.ChkFindSym
; Keep the parsed position for 2:Goto, including an optional ')'.
	jp	c, ti.ErrInvalid
	ex	de, hl
	ld	a, b
	cp	a, $D0
	jr	nc, .ram
	ld	a, 10
	add	a, c
	ld	bc, 0
	ld	c, a
	add	hl, bc
.ram:	call	ti.LoadDEInd_s
; Check size before inspecting either byte of the CE header.
	ld	a,d
	or	a,a
	jr	nz, .header
	ld	a,e
	cp	a,3
	jp	c,ti.ErrInvalid
.header:
	ld	a, (hl)
	cp	a, ti.tExtTok
.invld:	jp	nz, ti.ErrInvalid
	inc	hl
	ld	a, (hl)
	cp	a, ti.tAsm84CePrgm
	jr	z, .valid
	cp	a, ti.tAsm84CeCmp
	jr	nz, .invld
; Both Asm( and nested prgm calls enter here. B is not a location
; flag on the latter path. Use the source address, not the caller's BC.
.valid:	ld	a, d
	or	a, a
	jr	nz, .lengthOK
	ld	a, e
	cp	a, 3
	jp	c, ti.ErrInvalid
.lengthOK:
	dec	de
	dec	de
	ld	a, (hl)
	inc	hl
	ld	bc, 0
	cp	a, ti.tAsm84CePrgm
	jr      z, .hex
; Only the binary format is eligible. The helper preserves the loader
; registers and leaves all other payloads on their original path.
    call    legacyInput
    jr      nc, .prepare
    res     ti.numOP1, (iy + ti.ParsFlag2)
    ld      a, 1
    or      a, a
    ret
.hex:
; BC = original text length, DE = required execution space. Validate
; before allocating anything. No program variable is created or changed.
	push	hl, de
	push	de
	pop	bc
	call	hexMeasure
	pop	bc, hl
	or	a, a
	jr	z, .prepare
; An implicit BASIC prgm call opens the source itself on 2:Goto.
; Stock stops on the second byte of its CE header. The editor then
; advances over the complete token. Explicit Asm( stays in the caller.
	ld	hl, (ti.curPC)
	ld	de, (ti.begPC)
	or	a, a
	sbc	hl, de
	jp	nz, ti.ErrSyntax
	inc	de
	ld	(ti.curPC), de
	jp	ti.ErrSyntax
.prepare:
	push	bc
; InsertMem moves the RAM source up by the payload length. A source
; below userMem (e.g. in Archive) stays at its original address.
	push	hl
	ld	bc, ti.userMem
	or	a, a
	sbc	hl, bc
	pop	hl
	jr	c, .arc
	add	hl, de
.arc:	pop	bc
; Preserve the upstream cleanup frame for both input formats.
	push	hl
	ld	hl, ti.LoadHLInd_s
	ex	(sp), hl
	push	hl
	ld	hl, ti.DelMem
	ex	(sp), hl
	push	hl, bc, de
	ex	de, hl
	call	ti.ErrNotEnoughMem
	ex	de, hl
	ld	de, ti.userMem
	call	ti.InsertMem
	pop	bc
	ld	(ti.asm_prgm_size), bc
	pop	bc, hl
	push	de
	ld	a, b
	or	a, c
	jr	nz, .decode
	ld	bc, (ti.asm_prgm_size)
	ldir
	jr	.loaded
.decode:
; hexEmit consumes the exact bytes just checked by hexMeasure. As with
; LDIR it leaves BC=0 and DE at the end of the execution space.
	call	hexEmit
.loaded:
	ld	hl, -clean.count * long
	add	hl, sp
	ld	sp, hl
	push	hl
	ex	de, hl
	lea	hl, clean + ix - parser
	ld	c, clean.count * long
	ldir
	ex	de, hl
	ex	(sp), hl
	ld	de, ti.asm_prgm_size
	push	de, bc, iy + ti.ParsFlag2
	ex	de, hl
	ld	hl, (clean.count + 2) * long
	add	hl, de
	push	hl
	ex	de, hl
	call	ti.PushErrorHandler
	ld	hl, 11 * long + clean.good - clean
	add	hl, sp
	push	hl
	ld	hl, ti.PopErrorHandler
	push	hl
	jp	ti.userMem
begin:	call	ti.CurFetch
	ld	e, a
	ld	a, (ti.basic_prog + 1)
	cp	a, '#'
	ld	a, e
	jr	z, .eol
	cp	a, ti.tExtTok
	jr	nz, .retz
	dec	hl
	dec	hl
	call	ti.LoadDEInd_s
	inc	hl
	ld	a, (hl)
	cp	a, ti.tAsm84CeCmp
	jp	z, parser.valid
	cp	a, ti.tAsm84CePrgm
	jp	z, parser.valid
.retz:	cp	a, a
	ret
.rew:	ld	hl, (ti.begPC)
	ld	(ti.curPC), hl
	cp	a, a
	ret
.scan:	call	ti.Isa2ByteTok
	call	z, ti.IncFetch
.next:	call	ti.IncFetch
.cont:	cp	a, ti.tString
	call	z, ti.BufToNextBASICSeparator
	call	ti.CkEndExp
	jr	nz, .scan
	call	ti.IncFetch
	jr	c, .rew
.eol:	cp	a, ti.tProg
	jr	nz, .cont
	push	hl
	dec	hl
	ld	(ti.curPC), hl
	call	ti.ParsePrgmName
	call	ti.ChkFindSym
	pop	hl
.cnext:	jr	c, .next
	ex	de, hl
	ld	a, b
	cp	a, $D0
	jr	nc, .ram
	ld	a, 10
	add	a, c
	ld	c, a
	ld	b, 0
	add	hl, bc
.ram:	ld	a, (hl)
	inc	hl
	add	a, -3
	sbc	a, a
	or	a, (hl)
	jr	z, .next
	inc	hl
; The home-screen prgm scan also needs to recognize CE hex sources.
	ld	a, (hl)
	cp	a, ti.tExtTok
	jr	nz, .next
	inc	hl
	ld	a, (hl)
	cp	a, ti.tAsm84CeCmp
	jr	z, .ceProgram
	cp	a, ti.tAsm84CePrgm
	jr	nz, .next
; For direct hex input on the home screen, diagnose formatting
; before the implicit Asm( token is added. Keep the original command
; for Goto. Do not diagnose a later statement before earlier ones run.
	push	hl
	ld	hl, (ti.begPC)
	or	a, a
	sbc	hl, de
	pop	hl
	jr	nz, .ceProgram
	push	de
	dec	hl
	dec	hl
	dec	hl
	ld	bc, 0
	ld	c, (hl)
	inc	hl
	ld	b, (hl)
	dec	bc
	dec	bc
	inc	hl
	inc	hl
	inc	hl
	call	hexMeasure
	pop	de
	or	a, a
	jp	nz, ti.ErrSyntax
.ceProgram:
	push	de
	ld	hl, 2
	call	ti.ErrNotEnoughMem
	ld	hl, (ti.begPC)
	dec	hl
	dec	hl
	ld	bc, (hl)
	inc	bc
	inc	bc
	ld	a, c
	rra
	or	a, b
	jp	z, ti.ErrMemory
	ex	(sp), hl
	push	bc
	inc	hl
	ex	de, hl
	call	ti.InsertMem
	pop	bc, hl
	ld	(hl), bc
	ex	de, hl
	ld	bc, ti.t2ByteTok or ti.tasm shl 8 or ti.tProg shl 16
	dec	hl
	ld	(hl), bc
	ld	hl, (ti.endPC)
	inc	hl
	inc	hl
	ld	(ti.endPC), hl
	scf
	jp	.cnext
