; ChkFindSym returns DE at the RAM record or the archive entry.
; Keep the caller's HL in DE for the home-screen statement scan.
programFromSymbol:
    ex de, hl
    ld a, b
    cp a, RAM_FIRST_BANK
    jr nc, programReadRecord
    ld a, ARCHIVE_HEADER_BYTES
    add a, c
    ld bc, 0
    ld c, a
    add hl, bc

; Input HL at the length field. Do not read a truncated marker.
; Carry clear: A = marker subtype, HL = payload, BC = payload length.
; Z means an empty payload. Loading the subtype preserves Z and carry.
; The caller decides whether to accept an empty body. DE is preserved.
programReadRecord:
    ld bc, 0
    ld c, (hl)
    inc hl
    ld b, (hl)
    inc hl
    ld a, b
    or a, a
    jr nz, .marker
    ld a, c
    cp a, PROGRAM_MARKER_BYTES
    ret c
.marker:
    ld a, (hl)
    cp a, ti.tExtTok
    jr nz, .bad
    inc hl
    ld a, (hl)
    cp a, ti.tAsm84CeCmp
    jr z, .payload
    cp a, ti.tAsm84CePrgm
    jr nz, .bad
.payload:
    repeat PROGRAM_MARKER_BYTES
        dec bc
    end repeat
    ld a, b
    or a, c
    ld a, (hl)
    inc hl
    ret
.bad:
    scf
    ret
