; LCD indexed pages. Save the OS palette and use only pixel shadows as scratch.
pxBack := ti.vRam+76800
pxKeep := $D03200
pxRamps := $D03400
pxPacked := $D03800
pxVars := $D07000
pxSlope := pxVars+0
pxX := pxVars+24
pxY := pxVars+54
pxDx := pxVars+30
pxDy := pxVars+33
pxPos := pxVars+36
pxRows := pxVars+39
pxIndex := pxVars+40
pxPage := pxVars+42
pxFrame := pxVars+45
pxWait := pxVars+46
pxPhase := pxVars+47
pxDst := pxVars+48
pxCnt := pxVars+51
pxMode := pxVars+52
pxActivation := pxVars+122
pxSolid := pxVars+123
pxInit:
    ld hl,ti.mpLcdPalette
    ld de,pxKeep
    ld bc,512
    ldir
    ld bc,pxShade
    ld de,pxRamps
    call pxUnpack
    xor a,a
    ld (pxPhase),a
    ld (pxWait),a
    ld (tyForce),a
    ld (pgCompactMode),a
    ld (orbSize),a
    ld (pxActivation),a
    ld (pxSolid),a
    ld hl,pxBack
    ld (pxPage),hl
    ; Keep the old framebuffer intact until indexed mode is latched.
    ld hl,ti.mpLcdPalette
    ld de,ti.mpLcdPalette+2
    ld (hl),$2c
    inc hl
    ld (hl),$10
    dec hl
    ld bc,510
    ldir
    call pxSync
    ld a,$27
    ld (ti.mpLcdCtrl),a
    jp pxSync
pxStart:
    call pxGrad
    ld hl,pxFront
    ld de,ti.mpLcdPalette+192
    ld bc,264
    ldir
    ld hl,pxUI
    ld bc,56
    ldir
    ret
pxRestore:
    ; A uniform indexed palette lets us clear both framebuffers
    ; for 565 mode without one scanout of misinterpreted pixel data.
    call pxSync
    ld a,(pxActivation)
    dec a
    ld hl,ti.mpLcdPalette
    ld de,ti.mpLcdPalette+1
    ld (hl),a
    ld bc,511
    ldir
    ld hl,ti.vRam
    ld de,ti.vRam+1
    ld (hl),a
    ld bc,153599
    ldir
    ld hl,ti.vRam
    ld (ti.mpLcdUpbase),hl
    ld a,$2d
    ld (ti.mpLcdCtrl),a
    call pxSync
    ld hl,pxKeep
    ld de,ti.mpLcdPalette
    ld bc,512
    ldir
    ret
; Acknowledge next-base update and wait with a bounded fallback.
pxSwap:
    ld hl,(pxPage)
    ld (ti.mpLcdUpbase),hl
    ld a,h
    or a,a
    ld hl,ti.vRam
    jr nz,.set
    ld hl,pxBack
.set:
    ld (pxPage),hl
pxSync:
    ld a,4
    ld (ti.mpLcdIcr),a
    ld bc,$D000
    ld hl,ti.mpLcdRis
.loop:
    bit 2,(hl)
    ret nz
    dec bc
    ld a,b
    or a,c
    jr nz,.loop
    ret
pxTick:
    ld a,(pxWait)
    inc a
    and a,3
    ld (pxWait),a
    ret nz
    ld a,(pxPhase)
    dec a
    cp a,255
    jr nz,.store
    ld a,95
.store:
    ld (pxPhase),a
pxGrad:
    ld a,(pxPhase)
    add a,a
    ld hl,pxFlow
    ld bc,0
    ld c,a
    add hl,bc
    ld de,ti.mpLcdPalette
    ld bc,192
    ldir
    ret
; Fill a rectangle with y-indexed rows. DE=start, BC=width-1, H=y, L=height.
pxClear:
    ld de,(pxPage)
    ld hl,240
    ld bc,319
pxFill:
    push hl
    push bc
    ld a,h
    ld hl,pxRamps
    ld l,a
    ld a,(hl)
    ex de,hl
    ld (hl),a
    push hl
    push hl
    pop de
    inc de
    ldir
    pop hl
    ld bc,320
    add hl,bc
    ex de,hl
    pop bc
    pop hl
    inc h
    dec l
    jr nz,pxFill
    ret
; Transparent literal spans. BC=packed stream, DE=target.
pxBlit:
    push de
    ld de,pxPacked
    call pxUnpack
    pop de
    ld hl,pxPacked
.next:
    ld bc,0
    ld c,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ex de,hl
    add hl,bc
    ex de,hl
    ld a,(hl)
    inc hl
    or a,a
    ret z
    ld b,0
    ld c,a
    ldir
    jr .next

pxEnableSplash:
    push ix
    push iy
    call pxInit
    ld a,1
    ld (pxActivation),a
    jr pxIntro
pxIntro:
    call pxClear
    ld bc,pxWord
    ld hl,(pxPage)
    ld de,320*149
    add hl,de
    ex de,hl
    call pxBlit
    ld bc,pxTag
    ld hl,(pxPage)
    ld de,320*188
    add hl,de
    ex de,hl
    call pxBlit
    call pxSwap
    call pxStart
    ld hl,(ti.mpLcdUpbase)
    ld de,(pxPage)
    ld bc,76800
    ldir
    ld ix,pxFrames
    xor a,a
    ld (pxFrame),a
.next:
    ld a,(pxFrame)
    cp a,89
    jr nc,.wide
    cp a,76
    jr c,.small
    cp a,78
    jr c,.letters
    ld hl,(pxPage)
    ld de,320*62+94
    add hl,de
    ex de,hl
    ld hl,62*256+116
    ld bc,131
    call pxFill
    jr .draw
.letters:
    ld hl,(pxPage)
    ld de,320*149+22
    add hl,de
    ex de,hl
    ld hl,149*256+60
    ld bc,275
    call pxFill
.small:
    ld hl,(pxPage)
    ld de,320*14+90
    add hl,de
    ex de,hl
    ld hl,14*256+135
    ld bc,139
    call pxFill
    jr .draw
.wide:
    call pxClear
.draw:
    ld a,1
    ld (orbColor),a
    call drawTri
.flip:
    call pxSwap
    call pxTick
    call pxTint
    ld a,(pxFrame)
    cp a,62
    jr nc,.single
    call pxSync
    call pxTick
    ld a,(pxFrame)
    inc a
.single:
    inc a
    ld (pxFrame),a
    cp a,97
    jp nz,.next
    call pxSync
    call pxRestore
    pop iy
    pop ix
    ret
pxTint:
    ld a,(pxFrame)
    cp a,94
    jr nc,.final
    sub a,65
    ret c
    cp a,11
    ret nc
    ld h,a
    ld l,16
    mlt hl
    ld bc,pxFade
    add hl,bc
    ld de,ti.mpLcdPalette+456
    ld bc,16
    ldir
    ret
.final:
    sub a,94
    ld hl,pxDarkOut
    ld bc,456
    jr z,.apply
    add hl,bc
    dec a
    jr z,.apply
    add hl,bc
.apply:
    ld de,ti.mpLcdPalette
    ldir
    ret
; Horizontal trapezoids with subpixel x coordinates. Edges use 16.8 fixed point.
pxPolygon:
    ld a,(ix)
    cp a,255
    jr nz,.band
    inc ix
    ret
.band:
    ld hl,0
    ld de,(pxPage)
    ld (pxCnt),a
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
    ld (pxPos),hl
    ld a,(ix+1)
    ld (pxRows),a
    ld hl,(ix+2)
    ld (pxX),hl
    ld hl,(ix+4)
    ld (pxY),hl
    ld a,(ix+6)
    rlca
    and a,1
    ld (pxX+2),a
    ld a,(ix+6)
    rlca
    rlca
    and a,1
    ld (pxY+2),a
    ld a,(ix+6)
    rrca
    rrca
    rrca
    call pxStep
    ld (pxDx),hl
    ld a,(ix+6)
    call pxStep
    ld (pxDy),hl
    lea ix,ix+7
.line:
    xor a,a
    ld (pxX+3),a
    ld (pxY+3),a
    ld hl,(pxX+1)
    ld de,(pxPos)
    add hl,de
    ex de,hl
    ld hl,(pxY+1)
    ld bc,(pxPos)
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
    ld a,(pxSolid)
    or a,a
    jr z,.gradient
    ld a,(pxIndex)
    add a,251
    jr .emit
.gradient:
    ld hl,pxRamps
    ld a,(pxCnt)
    ld l,a
    ld a,(pxIndex)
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
    ld a,(pxRows)
    dec a
    jp z,pxPolygon
    ld (pxRows),a
    ld hl,pxCnt
    inc (hl)
    ld hl,(pxPos)
    ld de,320
    add hl,de
    ld (pxPos),hl
    ld hl,(pxX)
    ld de,(pxDx)
    add hl,de
    ld (pxX),hl
    ld hl,(pxY)
    ld de,(pxDy)
    add hl,de
    ld (pxY),hl
    jp .line
pxStep:
    and a,7
    ld b,a
    add a,a
    add a,b
    ld hl,pxSlope
    ld l,a
    ld hl,(hl)
    ret

drawTri:
    ld a,(ix)
    ld (pxMode),a
    lea hl,ix+1
    ld de,pxSlope
    ld bc,24
    ldir
    lea ix,ix+25
    ld b,3
    ld a,(orbColor)
.face:
    push bc
    ld (pxIndex),a
    call pxPolygon
    call pxPolygon
    ld a,(pxIndex)
    inc a
    cp a,4
    jr nz,.more
    ld a,1
.more:
    pop bc
    djnz .face
    ld a,(pxMode)
    or a,a
    ret z
    ld b,a
    xor a,a
    ld (pxIndex),a
.notch:
    push bc
    call pxPolygon
    pop bc
    djnz .notch
    ret
