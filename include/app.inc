; Copyright 2015-2026 Matt "MateoConLechuga" Waltz
;
; Redistribution and use in source and binary forms, with or without
; modification, are permitted provided that the following conditions are met:
;
; 1. Redistributions of source code must retain the above copyright notice,
;    this list of conditions and the following disclaimer.
;
; 2. Redistributions in binary form must reproduce the above copyright notice,
;    this list of conditions and the following disclaimer in the documentation
;    and/or other materials provided with the distribution.
;
; 3. Neither the name of the copyright holder nor the names of its contributors
;    may be used to endorse or promote products derived from this software
;    without specific prior written permission.
;
; THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
; AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
; IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
; ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
; LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
; CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
; SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
; INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
; CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
; ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
; POSSIBILITY OF SUCH DAMAGE.

; CE application image followed by its 24-bit length. The archive
; allocator accounts for whole 64 KiB sectors at the app boundary.
APP_AREA_END          := $3b0000
FLASH_SECTOR_BYTES    := $10000
APP_LENGTH_BYTES      := 3
APP_POINTER_BYTES     := 3   ; eZ80 ADL relocation width
INSTALL_EXISTS        := 1
INSTALL_NO_ROOM       := 2
INSTALL_VERIFY_FAILED := 3
INSTALL_RETRY_LENGTH  := 4
INSTALL_BAD_CHAIN     := 5
INSTALL_BAD_LENGTH    := 6
APP_RECORD_BYTES      := 2*APP_POINTER_BYTES
APP_HEADER_TAG        := $81
APP_HEADER_LENGTH_TAG := $0f

macro app_private
	local app
	element app.base

	min_version := '5.0.0.0000'

	postpone
		virtual
			irpv relocation, app.relocations
				dl relocation
			end irpv
			load app.relocation_table: $-$$ from $$
		end virtual
	end postpone

	postpone
		app.data_end := $% - app.header_start
		app.signature := $%
		db $02,$3e,$01,$00
		db 256 dup $ff
		app.size := $% - app.start_offset
		app.end := app.size + app.start
		dl app.size
	end postpone

	macro app_start? name,copyright,icon_length
		local value, freespace
		app.start := $
		app.start_offset := $%
		app.string := copyright
		value = app.signature - $%
		db APP_HEADER_TAG,APP_HEADER_LENGTH_TAG,$00
		dl (value - 6) bswap 3
		db $81,$12,$13,$0f
		db $81,$2d,lengthof min_version + 1,min_version,$00
		db $81,$32,$59,$00
		db $81,$40 or lengthof name,name
		db $81,$a1,$07
		db $03,$26,$09,$04
		db $21,$bb,$6e,$dc
		freespace := 247-$+app.start
		db $00,$0d,freespace
		db freespace dup $ff
		value = app.signature - $%
		db $81,$7f,$00
		dl (value - 6) bswap 3
		app.header_start := $%
		db 'eZ8'
		app.exe := $
		dq name
		db 0,3				; 00Bh,00Ch
		db 0,0				; 00Dh,00Eh
		dl 0				; 00Fh
		dl app.code			; 012h
		dl app.data			; 015h
		dl app.data_end-app.data	; 018h
		dl app.code+icon_length	; 01Bh
		dl 0				; 01Eh
		if defined app.library_table
			dl app.library_table	; 021h
		else
			dl 0			; 021h
		end if
		dl app.information_string	; 024h
		dl 0				; 027h
		; start of application relocation table
		app.table_offset := $% - app.start_offset
		db app.relocation_table

		app.code_offset := $% - app.start_offset
		app.code := $% - app.header_start
		app.prgm_start := $
		org app.base
	end macro

	macro app_data?
		irpv export, app.exports
			if % = 1
				dl 'LIB',%%
				app.library_table := $% - app.header_start
			end if
			@ez80.word export
		end irpv
		app.information_string := $% - app.header_start
		db app.string,$00
		app.data := $% - app.header_start
		org $D1787C
	end macro

	macro export? function
		app.exports equ function
	end macro

	; ArcChk must run before entry. Return Z on success, otherwise A
	; identifies an existing app, insufficient space or failed readback.
	macro app_create?
		di
		; os.FindAppStart reads the name from the stack. POP BC drops
		; the ADL argument without disturbing the returned flags.
		ld	hl,app.exe
		push	hl
		call	ti.os.FindAppStart
		pop	bc
		ld	a,INSTALL_EXISTS
		jp	nz,.continue
		ld	hl,APP_AREA_END
.find:
		; An erased high byte cannot describe a CE app length. A
		; partial trailer is checked below, never followed as a link.
		dec	hl
		ld	a,(hl)
		inc	hl
		cp	a,$ff
		jr	nz,.previous
		ex	de,hl
		jr	.space
.previous:
		push	hl
		call	ti.LoadDEIndFlash
		pop	de
		jp	z,.badChain
		; A torn length from a prior installation can move the OS
		; cursor into unrelated space. Require a descending CE chain.
		or	a,a
		sbc	hl,de
		jp	nc,.badChain
		add	hl,de
		ld	a,(hl)
		cp	a,APP_HEADER_TAG
		jp	nz,.badChain
		inc	hl
		ld	a,(hl)
		dec	hl
		cp	a,APP_HEADER_LENGTH_TAG
		jp	nz,.badChain
		jr	.find
.space:
		; DE is the first byte above the proposed image. Check the
		; entire new sector reservation, including its unused prefix.
		ex	de,hl
		ld	de,app.size+APP_LENGTH_BYTES
		or	a,a
		sbc	hl,de
		jp	c,.noRoom
		push	hl
		ld	bc,app.size+APP_LENGTH_BYTES
		; Add the distance back to the start of the destination sector.
		ld	de,0
		ld	d,h
		ld	e,l
		or	a,a
		sbc	hl,de
		ex	de,hl
		add	hl,bc
		push	hl
		pop	bc
		ld	hl,(ti.tempFreeArc)
		or	a,a
		sbc	hl,bc
		jp	c,.occupied
		ex	de,hl
		; Free byte counts include reclaimable space. Check the Flash
		; itself so fragmentation cannot make a live variable look free.
		assert app.size+APP_LENGTH_BYTES < FLASH_SECTOR_BYTES
		; CPI decrements the full ADL counter and sets P/V if bytes remain.
		ld	a,$ff
.blank:
		cpi
		jp	nz,.inspect
		jp	pe,.blank
		; The OS walks the app list backwards using the trailing length.
		; Leave that field erased until the image and all fixups verify.
		pop	de
		push	de
		ld	hl,app.start
		ld	bc,app.size
		call	.writeChecked
		pop	hl
		jp	nz,.failed

		; Read offsets from the original table, never from the destination.
		; DE is the installed code base. HL walks the source records.
		ld	de,app.code_offset
		add	hl,de
		ex	de,hl
		ld	hl,app.start+app.table_offset
.relocate:
		ld	bc,app.start+app.code_offset
		or	a,a
		sbc	hl,bc
		jr	z,.commit
		add	hl,bc
		push	de
		ld	ix,(hl)
		add	ix,de
		inc	hl
		inc	hl
		inc	hl
		push	hl
		ld	hl,(hl)
		add	hl,de
		ld	(ti.OP6),hl
		lea	de,ix
		ld	hl,ti.OP6
		ld	bc,APP_POINTER_BYTES
		call	.writeChecked
		pop	hl
		pop	de
		jp	nz,.failed
		inc	hl
		inc	hl
		inc	hl
		jr	.relocate
.commit:
		ld	hl,app.size-app.code_offset
		add	hl,de
		ex	de,hl
		jr	.finishLength
.inspect:
		; CPI advanced past the first nonblank byte. A staged image
		; must start exactly here, with an entirely blank sector prefix.
		dec	hl
		pop	de
		or	a,a
		sbc	hl,de
		jp	nz,.noRoom
		call	.matchImage
		jp	nz,.noRoom
.finishLength:
		; A low byte alone leaves an FF FF suffix. On the English
		; 5.8.1 guest this can disturb app enumeration across reset.
		; Program middle, low, then high. The erased high byte keeps
		; the list uncommitted until both lower bytes verify.
		assert APP_LENGTH_BYTES = 3
		assert app.size < $ff00
		push	de
		call	.pendingLength
		pop	de
		jp	nz,.badChain
		push	de
		ld	hl,app.end
		inc	hl
		inc	de
		call	.lengthByte
		jr	nz,.readbackError
		pop	de
		push	de
		ld	hl,app.end
		call	.lengthByte
		jr	nz,.readbackError
		inc	hl
		inc	de
		call	.lengthByte
		jr	nz,.readbackError
		pop	de
		xor	a,a
		jp	.continue
.readbackError:
		pop	de
		call	.pendingLength
		ld	a,INSTALL_RETRY_LENGTH
		jp	z,.error
		ld	a,INSTALL_BAD_LENGTH
		jp	.error

		; Advance both pointers on success. Never program a byte twice.
.lengthByte:
		ld	a,(de)
		cp	a,(hl)
		jr	nz,.programByte
		inc	hl
		inc	de
		ret
.programByte:
		ld	bc,1
		jp	.writeChecked

		; DE points at the trailer. Accept only a prefix of the write
		; order above. Every unprogrammed position must still be FF.
.pendingLength:
		inc	de
		inc	de
		ld	a,(de)
		cp	a,$ff
		ret	nz
		dec	de
		ld	hl,app.end+1
		ld	a,(de)
		cp	a,(hl)
		jr	z,.middleReady
		cp	a,$ff
		ret	nz
		dec	de
		ld	a,(de)
		cp	a,$ff
		ret
.middleReady:
		dec	de
		dec	hl
		ld	a,(de)
		cp	a,(hl)
		ret	z
		cp	a,$ff
		ret

		; Read-only proof of a completed image at DE. Compare the
		; literal runs and all relocated pointers against this build.
		; IX walks ordered (site, target) pairs. Return Z with DE at
		; the first length byte. A mismatch never permits a write.
.matchImage:
		ld	ix,app.start+app.table_offset
		ld	hl,app.start
.record:
		push	hl
		lea	hl,ix
		ld	bc,app.start+app.code_offset
		or	a,a
		sbc	hl,bc
		pop	hl
		jr	z,.tail
		push	hl
		ld	hl,(ix)
		add	hl,bc
		pop	bc
		call	.compareRun
		ret	nz
		; Installed target = address of this site - site + target.
		push	hl
		push	de
		ld	hl,(ix+APP_POINTER_BYTES)
		add	hl,de
		ld	bc,(ix)
		or	a,a
		sbc	hl,bc
		ex	de,hl
		ld	hl,(hl)
		or	a,a
		sbc	hl,de
		pop	de
		pop	hl
		ret	nz
		ld	bc,APP_POINTER_BYTES
		add	hl,bc
		ex	de,hl
		add	hl,bc
		ex	de,hl
		lea	ix,ix+APP_RECORD_BYTES
		jr	.record
.tail:
		push	hl
		pop	bc
		ld	hl,app.end
.compareRun:
		; BC = start, HL = exclusive end. Adjacent sites have no gap.
		or	a,a
		sbc	hl,bc
		ret	c		; refuse an out-of-order relocation table
		push	bc
		push	hl
		pop	bc
		pop	hl
		ret	z
		jr	.verify

		; HL source, DE destination, BC nonzero and below 64 KiB.
		; Return Z only on an exact readback. Never erase on failure.
.writeChecked:
		push	hl
		push	de
		push	bc
		call	installer.portUnlock
		call	ti.WriteFlash
		call	installer.portLock
		pop	bc
		pop	de
		pop	hl
.verify:
		ld	a,(de)
		cp	a,(hl)
		ret	nz
		inc	de
		inc	hl
		dec	bc
		ld	a,b
		or	a,c
		jr	nz,.verify
		ret
.occupied:
		pop	hl
.noRoom:
		ld	a,INSTALL_NO_ROOM
		jr	.error
.badChain:
		ld	a,INSTALL_BAD_CHAIN
		jr	.error
.failed:
		ld	a,INSTALL_VERIFY_FAILED
.error:
		or	a,a
.continue:

	end macro

	macro @ez80.word @value*
		local value, offset
		value := @value
		if value relativeto app.base
			offset := $%
			app.relocations equ offset - app.code_offset - app.start_offset, value - app.base
			@ez80.word $ffffff
		else
			@ez80.word value
		end if
	end macro

end macro

; ----------------------

app_private
purge app_private
