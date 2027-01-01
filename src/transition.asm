; Warning and silent exit. All positions use the same indexed buffers.
warnRead := pxVars+124
warnSec := pxVars+125
warnCount := pxVars+126
warnPhase := pxVars+127
warnStep := pxVars+128
alignRemaining := pxVars+129
alignColor := pxVars+130
dreamStep := pxVars+131
warnRelease := pxVars+138
warnLit := pxVars+132
; Advance the current face to the upright orientation as the page slides.
warnAlign:
    ld hl,(slTotal)
    ld a,h
    or a,a
    jr nz,.upright
    ld a,l
    cpl
    ld h,a
    ld a,(alignRemaining)
    ld l,a
    mlt hl
    ld a,h
    inc a
    ld (orbLeft),a
    ld a,48
    sub a,h
    dec a
    add a,a
    ld hl,angleIndex
    ld de,0
    ld e,a
    add hl,de
    ld de,0
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld hl,orbitBig
    add hl,de
    ld (orbNext),hl
    ld a,(alignColor)
    jr .color
.upright:
    call orbReset
    ld a,(alignColor)
    dec a
    jr nz,.color
    ld a,3
.color:
    ld (orbColor),a
    xor a,a
    ld (flySlide),a
    ret

warnReverse:
    ld a,12
.loop:
    call warnRender
    ld a,(warnStep)
    dec a
    cp a,255
    jr nz,.loop
    xor a,a
    ld (pxSolid),a
    call pxStart
    jp orbReset

warnShow:
    ld a,1
    ld (pxSolid),a
    ld (orbColor),a
    xor a,a
.loop:
    call warnRender
    ld a,(warnStep)
    inc a
    cp a,13
    jr nz,.loop
    xor a,a
    ld (warnPhase),a
    ld (warnRelease),a
    ld (warnLit),a
    ld a,(warnRead)
    or a,a
    ld a,0
    jr nz,.start
    ld a,3
.start:
    ld (warnSec),a
    call warnBar
    call ti.GetCSC
.wait:
    ei
    call pxSync
    call pxTick
    call warnPulse
    ld a,(ti.kbdG6)
    and a,ti.kbdEnter
    jr nz,.keys
    ld (warnRelease),a
.keys:
    call ti.GetCSC
    cp a,ti.skLeft
    ret z
    cp a,ti.skClear
    jr z,.clear
    cp a,ti.skEnter
    jr nz,.tick
    ld a,(warnSec)
    ld b,a
    ld a,(warnRelease)
    or a,b
    ld a,ti.skEnter
    ret z
.tick:
    ld a,(warnSec)
    or a,a
    jr z,.wait
    ld hl,warnCount
    dec (hl)
    jr nz,.wait
    ld hl,warnSec
    dec (hl)
    jr nz,.update
    ld a,1
    ld (warnRead),a
    ld (warnRelease),a
.update:
    call warnBar
    jr .wait
.clear:
    ld a,(pgReplay)
    or a,a
    ld a,ti.skClear
    ret z
    push af
    call warnReverse
    pop af
    ret

warnBar:
    ld hl,320*209
    call pgBar
    ld hl,warnNames
    ld a,(warnSec)
    ld e,a
    add a,a
    add a,e
    ld de,0
    ld e,a
    add hl,de
    ld bc,(hl)
    call typePage
    ld hl,warnMuted
    ld de,ti.mpLcdPalette+480
    ld bc,8
    ldir
    call warnPulse
    call pxSwap
    ld hl,(ti.mpLcdUpbase)
    ld de,(pxPage)
    ld bc,76800
    ldir
    ld a,63
    ld (warnCount),a
    ret
warnNames: dl warnNav0,warnNav1,warnNav2,warnNav3
warnPulse:
    ld a,(warnPhase)
    inc a
    and a,63
    ld (warnPhase),a
    srl a
    cp a,17
    jr c,.pos
    ld b,a
    ld a,32
    sub a,b
.pos:
    add a,a
    ld c,a
    ld a,(warnSec)
    ld b,a
    ld a,3
    sub a,b
    ld b,3
    ld de,ti.mpLcdPalette+504
.edge:
    push bc
    ld hl,warnPulse0
    or a,a
    jr z,.unlit
    dec a
    ld hl,warnPulse1
.unlit:
    ld b,0
    push af
    ld a,c
    ld bc,0
    ld c,a
    add hl,bc
    ldi
    ldi
    pop af
    pop bc
    djnz .edge
    ld a,(warnSec)
    or a,a
    ret nz
    ld a,(warnLit)
    cp a,9
    ret nc
    inc a
    ld (warnLit),a
    dec a
    ld h,a
    ld l,8
    mlt hl
    ld de,warnReady
    add hl,de
    ld de,ti.mpLcdPalette+480
    ld bc,8
    ldir
    ret
warnRender:
    ld (warnStep),a
    push ix
    call pgWipe
    ld a,(warnStep)
    add a,a
    ld de,0
    ld e,a
    ld hl,warnIndex
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld ix,warnFrames
    add ix,de
    call drawTri
    pop ix
    ld a,(warnStep)
    cp a,4
    jr c,.blank
    ld hl,(pxPage)
    ld de,320*35+157
    add hl,de
    ld b,12
.bar:
    ld (hl),255
    inc hl
    ld (hl),255
    inc hl
    ld (hl),255
    inc hl
    ld (hl),255
    inc hl
    ld (hl),255
    inc hl
    ld (hl),255
    ld de,315
    add hl,de
    djnz .bar
    ld de,320*3
    add hl,de
    ld b,5
.dot:
    ld (hl),255
    inc hl
    ld (hl),255
    inc hl
    ld (hl),255
    inc hl
    ld (hl),255
    inc hl
    ld (hl),255
    inc hl
    ld (hl),255
    ld de,315
    add hl,de
    djnz .dot
.blank:
    call pxSync
    call pxTick
    ld a,(warnStep)
    ld h,a
    ld l,8
    mlt hl
    ld de,warnColors
    add hl,de
    ld de,ti.mpLcdPalette+504
    ld bc,8
    ldir
    ld hl,(pxPage)
    ld de,(ti.mpLcdUpbase)
    ld bc,89*320
    ldir
    jp pxSync

; Leave the options panel, without a caption, title or completion message.
dreamOff:
    push ix
    xor a,a
    ld (dreamStep),a
    ld (pxSolid),a
    ld a,1
    ld (pxActivation),a
    ld (orbColor),a
    ld ix,dreamFrames
.frame:
    call pxClear
    call drawTri
    call pxSwap
    ld a,(dreamStep)
    cp a,36
    jr nc,.fade
    call pxTick
    jr .next
.fade:
    sub a,36
    ld h,a
    ld l,198
    mlt hl
    ld de,dreamFade0
    add hl,de
    push hl
    ld a,(pxPhase)
    add a,a
    ld bc,0
    ld c,a
    add hl,bc
    ld de,ti.mpLcdPalette
    push bc
    ld a,192
    sub a,c
    ld c,a
    ldir
    pop bc
    ex (sp),hl
    ld a,c
    or a,a
    jr z,.logo
    ldir
.logo:
    pop hl
    ld de,ti.mpLcdPalette+504
    ld bc,6
    ldir
    ld a,1
    ld (pxSolid),a
.next:
    call pxSync
    ld a,(dreamStep)
    inc a
    ld (dreamStep),a
    cp a,49
    jp c,.frame
    pop ix
    call pxRestore
    jp pxBlackWait
