; Resolve the two native row addresses from their keys, then find their
; consecutive ADL references. HL starts on the checked virtual first row.
; Return Z and HL at the first reference, or NZ to keep the OS key behavior.
; This never dereferences a value read from the supplemental list.
catalogFindReferencePair:
    ld a, h
    or a, a
    jr z, .unknown
    cp a, 256 - (CAT_SEARCH_BYTES + CAT_ADDED_BYTES + 255) / 256
    jr nc, .unknown
    push hl
    ld de, CAT_ADDED_BYTES
    add hl, de
    ld b, 0
    ld c, CAT_SEARCH_PAGES
    ld e, ti.kRecvMBL
    call .row
    jr nz, .missing
    push hl
    ld e, ti.kSendMBL
    call .row
    ex de, hl
    pop bc, ix
    ret nz
    ld a, CAT_REFERENCE_LIMIT and $ff
.reference:
    dec ix
    ld hl, (ix)
    or a, a
    sbc hl, bc
    jr nz, .next
    ld hl, (ix+long)
    or a, a
    sbc hl, de
    jr z, .found
.next:
    dec a
    jr nz, .reference
.unknown:
    ld a, 1
    or a, a
    ret
.found:
    push ix
    pop hl
    ret
.missing:
    pop hl
    ret
; Share one row budget across both searches. Return on the matching row.
.row:
    ld a, (hl)
    inc hl
    cp a, CAT_MBL_GROUP
    jr nz, .advance
    ld a, (hl)
    cp a, e
    jr z, .hit
.advance:
    inc hl
    djnz .row
    dec c
    jr nz, .row
    jr .unknown
.hit:
    dec hl
    ret

; HL points to the question-mark row. Require pi immediately before it,
; then find the checked English prefix in the same bank on a row boundary.
catalogAtEnd:
    ld a, h
    cp a, 255
    jr z, .unknown
    cp a, CAT_SEARCH_BYTES / 256
    jr c, .unknown
    dec hl
    ld a, (hl)
    cp a, ti.kPi
    ret nz
    dec hl
    push bc
    ld b, 0
    ld c, CAT_SEARCH_PAGES
.loop:
    ld a, (hl)
    cp a, ti.kExtendEcho
    jr nz, .next
    call catalogCheckPrefix
    jr z, .done
.next:
    repeat CAT_ENTRY_BYTES
        dec hl
    end repeat
    djnz .loop
    dec c
    jr nz, .loop
    pop bc
.unknown:
    ld a, 1
    or a, a
    ret
.done:
    pop bc
    ret
