; Shift the visible page by eased horizontal steps, bringing in each
; newly uncovered strip from the fully rendered hidden page.
SLIDE_TOP := 89
SLIDE_ROWS := ti.lcdHeight - SLIDE_TOP
assert SLIDE_ROWS > 0 & SLIDE_ROWS <= 255

slideAnimate:
    push ix
    ; The transition from the warning runs in reverse before the slide.
    ld a,(triangleSolid)
    or a,a
    call nz,warningReverse
    ld a,(logoFramesLeft)
    ld (alignRemaining),a
    ld a,(logoColor)
    ld (alignColor),a
    ld a,(guideCompactMode)
    or a,a
    ld hl,SCALE_GROW
    jr z,.grow
    ld hl,SCALE_SHRINK
.grow:
    ld (scaleMapCursor),hl
    xor a,a
    ld (scaleRefreshCounter),a
    ld ix,slideSteps
    ld hl,0
    ld (slideTotal),hl
.frame:
    ld a,(ix)
    or a,a
    jp z,.done
    inc ix
    ld bc,0
    ld c,a
    ld (slideStep),bc
    ld hl,ti.lcdWidth
    or a,a
    sbc hl,bc
    ld (slideSpan),hl
    ld de,(ti.mpLcdUpbase)
    ld hl,(displayBackBuffer)
    or a,a
    sbc hl,de
    push hl
    ld hl,(slideTotal)
    add hl,bc
    ld (slideTotal),hl
    ex de,hl
    ld hl,ti.lcdWidth
    or a,a
    sbc hl,de
    push hl
    pop bc
    pop hl
    ld a,(slideDirection)
    cp a,1
    jr nz,.back
    or a,a
    sbc hl,bc
    ld (slideOffset),hl
    call displayWaitFrame
    ld hl,(ti.mpLcdUpbase)
    ld de,ti.lcdWidth*SLIDE_TOP
    add hl,de
    ex de,hl
    ld a,SLIDE_ROWS
.next:
    ld hl,(slideStep)
    add hl,de
    ld bc,(slideSpan)
    ldir
    ld hl,(slideOffset)
    add hl,de
    ld bc,(slideStep)
    ldir
    dec a
    jr nz,.next
    jr .tick
.back:
    add hl,bc
    ld (slideOffset),hl
    call displayWaitFrame
    ld hl,(ti.mpLcdUpbase)
    ld de,DISPLAY_PAGE_BYTES-1
    add hl,de
    ex de,hl
    ld a,SLIDE_ROWS
.prev:
    push de
    pop hl
    ld bc,(slideStep)
    or a,a
    sbc hl,bc
    ld bc,(slideSpan)
    lddr
    ld hl,(slideOffset)
    add hl,de
    ld bc,(slideStep)
    lddr
    dec a
    jr nz,.prev
.tick:
    call gradientTick
    ld a,(guidePage)
    cp a,2
    call z,warningAlign
    ld a,(scaleRefreshCounter)
    or a,a
    jr nz,.cached
    call logoCacheTile
    ld a,3
.cached:
    dec a
    ld (scaleRefreshCounter),a
    push ix
    ld ix,(scaleMapCursor)
    ld a,(guidePage)
    ld b,a
    ld a,(slideDirection)
    add a,b
    cp a,3
    jr nz,.scaled
    ld ix,SCALE_COMPACT
.scaled:
    call logoScaleTile
    ld (scaleMapCursor),ix
    pop ix
    ld hl,(displayBackBuffer)
    ld de,(ti.mpLcdUpbase)
    ld bc,SLIDE_TOP*ti.lcdWidth
    ldir
    jp .frame
.done:
    pop ix
    ret
slideSteps: db 6,16,33,47,58,58,47,33,16,6,0

; Draw the current unscaled angle into a hidden buffer, cache a compact
; 86x86 tile, then resample it with the current easing map.
logoClearTile:
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*3+117
    add hl,de
    ex de,hl
    ld hl,3*256+86
    ld bc,85
    jp displayFillRect

logoCacheTile:
    call logoClearTile
    call logoDraw
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*3+117
    add hl,de
    ld de,SPRITE_BUFFER
    ld a,86
.loop:
    ld bc,86
    ldir
    ld bc,ti.lcdWidth-86
    add hl,bc
    dec a
    jr nz,.loop
    ret

logoScaleTile:
    ld de,(displayBackBuffer)
    ld hl,SLIDE_TOP
    ld bc,202
    call displayFillRect
    ld hl,0
    ld l,(ix)
    ld h,(ix+1)
    ld de,(displayBackBuffer)
    add hl,de
    ld (scaleTargetRow),hl
    ld a,(ix+2)
    ld (scaleWidth),a
    ld (scaleRowsLeft),a
    lea ix,ix+3
    ld (scaleMap),ix
.row:
    ld h,86
    ld l,(ix)
    inc ix
    mlt hl
    ld de,SPRITE_BUFFER
    add hl,de
    ld (scaleSourceRow),hl
    ld hl,(scaleMap)
    ld de,(scaleTargetRow)
    ld a,(scaleWidth)
    ld b,a
    ld a,(scaleSourceRow)
    ld c,a
.pixel:
    push hl
    ld a,(hl)
    ld hl,(scaleSourceRow)
    add a,c
    ld l,a
    jr nc,.nocarry
    inc h
.nocarry:
    ld a,(hl)
    cp a,96
    jr c,.transparent
    ld (de),a
.transparent:
    inc de
    pop hl
    inc hl
    djnz .pixel
    ld hl,(scaleTargetRow)
    ld de,ti.lcdWidth
    add hl,de
    ld (scaleTargetRow),hl
    ld hl,scaleRowsLeft
    dec (hl)
    jr nz,.row
    ret

guideAnimateExit:
    push ix
    ld bc,assetExitScale
    ld de,SCALE_BUFFER
    call unpackStream
    ld ix,SCALE_BUFFER
    xor a,a
    ld (scaleRefreshCounter),a
.loop:
    ld a,(ix+2)
    or a,a
    jr z,.finish
    ld a,(scaleRefreshCounter)
    or a,a
    jr nz,.cached
    call logoCacheTile
    ld a,4
.cached:
    dec a
    ld (scaleRefreshCounter),a
    call logoScaleTile
    call displaySwap
    call gradientTick
    jr .loop
.finish:
    pop ix
    ld b,10
.hold:
    push bc
    call displayWaitFrame
    call gradientTick
    pop bc
    djnz .hold
    ret

guideDrawLogo:
    ld a,(guidePage)
    cp a,1
    jp nz,logoDraw
    push ix
    call logoCacheTile
    ld ix,SCALE_COMPACT
    call logoScaleTile
    pop ix
    ret
