; BC compressed data, DE output, terminated by zero.
unpackStream:
    push bc
    pop hl
.next:
    ld a,(hl)
    inc hl
    or a,a
    ret z
    jp m,.copy
    ld bc,0
    ld c,a
    ldir
    jr .next
.copy:
    sub a,125
    ld bc,0
    ld c,(hl)
    inc hl
    ld b,(hl)
    inc hl
    push hl
    push de
    pop hl
    or a,a
    sbc hl,bc
    ld b,0
    ld c,a
    ldir
    pop hl
    jr .next
