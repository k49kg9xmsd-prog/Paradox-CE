; Horizontal trapezoids with subpixel x coordinates. Edges use 16.8 fixed point.
polygonDraw:
    ld a,(ix)
    cp a,255
    jr nz,.band
    inc ix
    ret
.band:
    ld hl,0
    ld de,(displayBackBuffer)
    ld (polygonCount),a
    ld h,a
    ld l,0
    push hl
    ld h,0
    ld l,a
    repeat 6
        add hl,hl
    end repeat
    pop bc
    add hl,bc
    add hl,de
    ld (polygonPos),hl
    ld a,(ix+1)
    ld (polygonRows),a
    ld hl,(ix+2)
    ld (polygonX),hl
    ld hl,(ix+4)
    ld (polygonY),hl
    ld a,(ix+6)
    rlca
    and a,1
    ld (polygonX+2),a
    ld a,(ix+6)
    rlca
    rlca
    and a,1
    ld (polygonY+2),a
    ld a,(ix+6)
    rrca
    rrca
    rrca
    call polygonStep
    ld (polygonDx),hl
    ld a,(ix+6)
    call polygonStep
    ld (polygonDy),hl
    lea ix,ix+7
.line:
    xor a,a
    ld (polygonX+3),a
    ld (polygonY+3),a
    ld hl,(polygonX+1)
    ld de,(polygonPos)
    add hl,de
    ex de,hl
    ld hl,(polygonY+1)
    ld bc,(polygonPos)
    add hl,bc
    or a,a
    sbc hl,de
    ld a,h
    cp a,2
    jr nc,.advance
    ld a,h
    or a,l
    jr z,.advance
    dec hl
    ld bc,0
    ld c,l
    ld b,h
    ld a,(triangleSolid)
    or a,a
    jr z,.gradient
    ld a,(polygonIndex)
    add a,251
    jr .emit
.gradient:
    ld hl,ROW_COLORS
    ld a,(polygonCount)
    ld l,a
    ld a,(polygonIndex)
    add a,h
    ld h,a
    ld a,(hl)
.emit:
    ld (de),a
    ld a,b
    or a,c
    jr z,.advance
    push de
    pop hl
    inc de
    ldir
.advance:
    ld a,(polygonRows)
    dec a
    jp z,polygonDraw
    ld (polygonRows),a
    ld hl,polygonCount
    inc (hl)
    ld hl,(polygonPos)
    ld de,ti.lcdWidth
    add hl,de
    ld (polygonPos),hl
    ld hl,(polygonX)
    ld de,(polygonDx)
    add hl,de
    ld (polygonX),hl
    ld hl,(polygonY)
    ld de,(polygonDy)
    add hl,de
    ld (polygonY),hl
    jp .line

polygonStep:
    and a,7
    ld b,a
    add a,a
    add a,b
    ld hl,polygonSlope
    ld l,a
    ld hl,(hl)
    ret

triangleDraw:
    ld a,(ix)
    ld (polygonMode),a
    lea hl,ix+1
    ld de,polygonSlope
    ld bc,SLOPE_BYTES
    ldir
    lea ix,ix+1+SLOPE_BYTES
    ld b,3
    ld a,(logoColor)
.face:
    push bc
    ld (polygonIndex),a
    call polygonDraw
    call polygonDraw
    ld a,(polygonIndex)
    inc a
    cp a,4
    jr nz,.more
    ld a,1
.more:
    pop bc
    djnz .face
    ld a,(polygonMode)
    or a,a
    ret z
    ld b,a
    xor a,a
    ld (polygonIndex),a
.notch:
    push bc
    call polygonDraw
    pop bc
    djnz .notch
    ret
