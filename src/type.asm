; Page-relative text. Glyphs contain a bearing, dimensions, advance and
; four 2-bit coverage samples per byte. Transparent pixels keep the flow.
tyPos := pxVars+60
tyBase := pxVars+63
tyForce := pxVars+66
tyShade := pxVars+67
tyHeight := pxVars+68
tyWidth := pxVars+69
tyStride := pxVars+70
tyPen := pxVars+73
typePage:
    ld de,(pxPage)
typeAt:
    push ix
    ld (tyBase),de
    push bc
    pop ix
.line:
    ld a,(ix)
    or a,a
    jp z,.done
    ld b,a
    ld a,(tyForce)
    or a,a
    jr nz,.shade
    ld a,b
.shade:
    ld (tyShade),a
    ld hl,(ix+1)
    ld de,(tyBase)
    add hl,de
    ld (tyPos),hl
    lea ix,ix+4
.char:
    ld hl,0
    ld l,(ix)
    ld h,(ix+1)
    lea ix,ix+2
    ld a,h
    or a,l
    jr z,.line
    push ix
    ld de,pxAtlas-1
    add hl,de
    push hl
    pop ix
    ld hl,0
    ld l,(ix)
    ld h,(ix+1)
    ld de,(tyPos)
    add hl,de
    ld (tyPen),hl
    ld hl,0
    ld l,(ix+4)
    add hl,de
    ld (tyPos),hl
    ld a,(ix+2)
    ld (tyWidth),a
    add a,a
    add a,a
    ld de,0
    ld e,a
    ld hl,320
    or a,a
    sbc hl,de
    ld (tyStride),hl
    ld a,(ix+3)
    ld (tyHeight),a
    ld de,(tyPen)
    lea hl,ix+5
    ld a,(tyShade)
    ld c,a
.row:
    ld a,(tyWidth)
    ld b,a
.byte:
    ld a,(hl)
    inc hl
    or a,a
    jr z,.blank
    push hl
    repeat 4
        rlca
        rlca
        ld l,a
        and a,3
        jr z,$+4
        add a,c
        ld (de),a
        inc de
        ld a,l
    end repeat
    pop hl
    jr .step
.blank:
    inc de
    inc de
    inc de
    inc de
.step:
    djnz .byte
    push hl
    ld hl,(tyStride)
    add hl,de
    ex de,hl
    ld hl,tyHeight
    dec (hl)
    pop hl
    jr nz,.row
    pop ix
    jp .char
.done:
    pop ix
    ret
