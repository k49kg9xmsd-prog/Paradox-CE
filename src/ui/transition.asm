; Warning and silent exit. All positions use the same indexed buffers.
; Advance the current face to the upright orientation as the page slides.
warningAlign:
    ld hl,(slideTotal)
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
    ld (logoFramesLeft),a
    ld a,ASSET_BIG_FRAMES
    sub a,h
    dec a
    add a,a
    ld hl,assetAngleOffsets
    ld de,0
    ld e,a
    add hl,de
    ld de,0
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld hl,assetLogoBig
    add hl,de
    ld (logoNextFrame),hl
    ld a,(alignColor)
    jr .color
.upright:
    call logoReset
    ld a,(alignColor)
    dec a
    jr nz,.color
    ld a,3
.color:
    ld (logoColor),a
    xor a,a
    ld (scaleRefreshCounter),a
    ret

warningReverse:
    ld a,12
.loop:
    call warningRender
    ld a,(warningStep)
    dec a
    cp a,255
    jr nz,.loop
    xor a,a
    ld (triangleSolid),a
    call displaySetPalette
    jp logoReset

warningShow:
    ld a,1
    ld (triangleSolid),a
    ld (logoColor),a
    xor a,a
.loop:
    call warningRender
    ld a,(warningStep)
    inc a
    cp a,13
    jr nz,.loop
    xor a,a
    ld (warningPhase),a
    ld (warningRelease),a
    ld (warningLit),a
    ld a,(warningRead)
    or a,a
    ld a,0
    jr nz,.start
    ld a,3
.start:
    ld (warningSeconds),a
    call warningBar
    call uiReadKey
.wait:
    ei
    call displayWaitFrame
    call gradientTick
    call warningPulse
    ld a,(ti.kbdG6)
    and a,ti.kbdEnter
    jr nz,.keys
    ld (warningRelease),a
.keys:
    call uiReadKey
    cp a,ti.skLeft
    ret z
    cp a,ti.skClear
    jr z,.clear
    cp a,ti.skEnter
    jr nz,.tick
    ld a,(warningSeconds)
    ld b,a
    ld a,(warningRelease)
    or a,b
    ld a,ti.skEnter
    ret z
.tick:
    ld a,(warningSeconds)
    or a,a
    jr z,.wait
    ld hl,warningCount
    dec (hl)
    jr nz,.wait
    ld hl,warningSeconds
    dec (hl)
    jr nz,.update
    ld a,1
    ld (warningRead),a
    ld (warningRelease),a
.update:
    call warningBar
    jr .wait
.clear:
    ld a,(guideReplay)
    or a,a
    ld a,ti.skClear
    ret z
    push af
    call warningReverse
    pop af
    ret

warningBar:
    ld hl,ti.lcdWidth*209
    call guideDrawBar
    ld hl,warningNames
    ld a,(warningSeconds)
    ld e,a
    add a,a
    add a,e
    ld de,0
    ld e,a
    add hl,de
    ld bc,(hl)
    call textDrawPage
    ld hl,assetWarningMuted
    ld de,NAV_PALETTE
    ld bc,8
    ldir
    call warningPulse
    call displaySwap
    ld hl,(ti.mpLcdUpbase)
    ld de,(displayBackBuffer)
    ld bc,DISPLAY_PAGE_BYTES
    ldir
    ld a,63
    ld (warningCount),a
    ret
warningNames: dl assetWarningNav0,assetWarningNav1,assetWarningNav2,assetWarningNav3
warningPulse:
    ld a,(warningPhase)
    inc a
    and a,63
    ld (warningPhase),a
    srl a
    cp a,17
    jr c,.pos
    ld b,a
    ld a,32
    sub a,b
.pos:
    add a,a
    ld c,a
    ld a,(warningSeconds)
    ld b,a
    ld a,3
    sub a,b
    ld b,3
    ld de,LOGO_PALETTE
.edge:
    push bc
    ld hl,assetWarningPulse0
    or a,a
    jr z,.unlit
    dec a
    ld hl,assetWarningPulse1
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
    ld a,(warningSeconds)
    or a,a
    ret nz
    ld a,(warningLit)
    cp a,9
    ret nc
    inc a
    ld (warningLit),a
    dec a
    ld h,a
    ld l,8
    mlt hl
    ld de,assetWarningReady
    add hl,de
    ld de,NAV_PALETTE
    ld bc,8
    ldir
    ret

warningRender:
    ld (warningStep),a
    push ix
    call logoClearTile
    ld a,(warningStep)
    add a,a
    ld de,0
    ld e,a
    ld hl,assetWarningIndex
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld ix,assetWarningFrames
    add ix,de
    call triangleDraw
    pop ix
    ld a,(warningStep)
    cp a,4
    jr c,.blank
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*35+(ti.lcdWidth-MARK_WIDTH)/2
    add hl,de
    ld b,12
    call warningStroke
    ld de,ti.lcdWidth*3
    add hl,de
    ld b,5
    call warningStroke
.blank:
    call displayWaitFrame
    call gradientTick
    ld a,(warningStep)
    ld h,a
    ld l,8
    mlt hl
    ld de,assetWarningColors
    add hl,de
    ld de,LOGO_PALETTE
    ld bc,8
    ldir
    ld hl,(displayBackBuffer)
    ld de,(ti.mpLcdUpbase)
    ld bc,SLIDE_TOP*ti.lcdWidth
    ldir
    jp displayWaitFrame

; Both parts of the exclamation mark have the same width.
MARK_WIDTH := 6
warningStroke:
    ld de,ti.lcdWidth-MARK_WIDTH
.row:
    repeat MARK_WIDTH
        ld (hl),255
        inc hl
    end repeat
    add hl,de
    djnz .row
    ret

; Leave the options panel, without a caption, title or completion message.
DISABLE_FADE_START := ASSET_DISABLE_FRAMES - ASSET_DISABLE_FADES
DISABLE_LOGO_BYTES := 3 * word
DISABLE_FADE_BYTES := GRADIENT_BYTES + DISABLE_LOGO_BYTES
assert DISABLE_FADE_START >= 0 & ASSET_DISABLE_FRAMES <= 255
assert DISABLE_FADE_BYTES <= 255 & GRADIENT_BYTES < 256
disableAnimate:
    push ix
    ld bc,assetDisableFades
    ld de,SPRITE_BUFFER
    call unpackStream
    xor a,a
    ld (disableFrame),a
    ld (triangleSolid),a
    ld a,1
    ld (logoColor),a
    ld ix,assetDisableFrames
.frame:
    call displayClear
    call triangleDraw
    call displaySwap
    ld a,(disableFrame)
    cp a,DISABLE_FADE_START
    jr nc,.fade
    call gradientTick
    jr .next
.fade:
    sub a,DISABLE_FADE_START
    ld h,a
    ld l,DISABLE_FADE_BYTES
    mlt hl
    ld de,SPRITE_BUFFER
    add hl,de
    push hl
    ld a,(gradientPhase)
    add a,a
    ld bc,0
    ld c,a
    add hl,bc
    ld de,ti.mpLcdPalette
    push bc
    ld a,GRADIENT_BYTES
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
    ld de,LOGO_PALETTE
    ld bc,DISABLE_LOGO_BYTES
    ldir
    ld a,1
    ld (triangleSolid),a
.next:
    call displayWaitFrame
    ld a,(disableFrame)
    inc a
    ld (disableFrame),a
    cp a,ASSET_DISABLE_FRAMES
    jp c,.frame
    pop ix
    jp displayRestoreDark
