pgCompactMode := pxVars+121
; Paradox 1.0 first-run guide. Preferences remain in the two archived
; settings slots. Replay changes neither the saved switches nor the hooks.
orbSize := pxVars+80
orbColor := pxVars+81
orbNext := pxVars+82
orbLeft := pxVars+85
orbDelay := pxVars+86
pgIndex := pxVars+87
pgReplay := pxVars+88
pgDir := pxVars+89
slSpan := pxVars+93
slStep := pxVars+96
slTotal := pxVars+99
slOffset := pxVars+102
orbSet:
    ld b,a
    ld a,(orbSize)
    cp a,b
    ret z
    ld a,b
    ld (orbSize),a
    ld a,1
    ld (orbColor),a
    ld (orbDelay),a
orbReset:
    ld a,(orbSize)
    cp a,1
    ld hl,orbitMini
    ld a,24
    jr z,.store
    ld hl,orbitBig
    ld a,48
.store:
    ld (orbNext),hl
    ld (orbLeft),a
    ret
orbDraw:
    ld a,(orbSize)
    or a,a
    ret z
    push ix
    ld ix,(orbNext)
    call drawTri
    ld (orbNext),ix
    pop ix
    ld hl,orbLeft
    dec (hl)
    ret nz
    ; After 120 degrees the faces exchange places.
    ld a,(orbColor)
    dec a
    jr nz,.set
    ld a,3
.set:
    ld (orbColor),a
    jp orbReset
orbShow:
    call orbDraw
orbPresent:
    call pxSwap
    call pxStart
    ld hl,(ti.mpLcdUpbase)
    ld de,(pxPage)
    ld bc,76800
    ldir
    ret
orbTick:
    ld a,(orbSize)
    or a,a
    ret z
    ld hl,orbDelay
    dec (hl)
    ret nz
    cp a,1
    jr z,.mini
    ld (hl),6
    ld a,(pgCompactMode)
    or a,a
    jr z,.large
    call pgStill
    jp pxSwap
.large:
    ld hl,(pxPage)
    ld de,320*3+117
    add hl,de
    ex de,hl
    ld hl,3*256+86
    ld bc,85
    jr .clear
.mini:
    ld (hl),12
    ld hl,(pxPage)
    ld de,320*2+11
    add hl,de
    ex de,hl
    ld hl,2*256+36
    ld bc,35
.clear:
    call pxFill
    call orbDraw
    jp pxSwap

pgBar:
    ld de,(pxPage)
    add hl,de
    ex de,hl
    ld bc,pxSelection
    jp pxBlit

pxFirst:
    ld a,(yzBits)
    bit 4,a
    jp nz,pxEnableSplash
    call pxInit
    ld a,1
    ld (pxActivation),a
    xor a,a
    ld (pgReplay),a
    call pgTour
    ld hl,yzBits
    set 4,(hl)
    call yzSave
    jp z,.done
    ld bc,yzAsk2
    call yzQuestion
.done:
    jp pxRestore

pgAboutShow:
    xor a,a
    ld (pgCompactMode),a
    ld a,2
    call orbSet
    call pxClear
    ld bc,pgAbout
    call typePage
    ld hl,320*215
    call pgBar
    ld bc,aboutNav
    call typePage
    call orbShow
.wait:
    call yzKey
    cp a,ti.skClear
    jp z,yzRefresh
    cp a,ti.skEnter
    jr nz,.wait
    ld a,1
    ld (pgReplay),a
    call pgTour
    jr pgAboutShow
pgTour:
    ld a,(pgReplay)
    ld (warnRead),a
    xor a,a
    ld (pgIndex),a
    ld (pgDir),a
.redraw:
    call pxClear
    ld hl,320*209
    call pgBar
    ld a,2
    call orbSet
    ld a,(pgIndex)
    cp a,1
    jr z,.desc
    cp a,2
    jr z,.warning
    or a,a
    jr nz,.last
    ld hl,320*100
    ld bc,pxWord
    call .art
    ld hl,320*144
    ld bc,pxTag
    call .art
    ld bc,pgFirst
    call typePage
    ld bc,pgDots0
    jr .dots
.desc:
    ld bc,pgDesc
    call typePage
    ld bc,pgNav
    call typePage
    ld bc,pgDots1
    jr .dots
.warning:
    ld bc,pgWarn
    call typePage
    ld a,(warnRead)
    or a,a
    ld bc,warnNav0
    jr nz,.ready
    ld bc,warnNav3
.ready:
    push bc
    ld hl,warnMuted
    ld de,ti.mpLcdPalette+480
    ld bc,8
    ldir
    pop bc
    call typePage
    ld bc,pgDots2
    jr .dots
.last:
    ld bc,pgEnd
    call typePage
    ld bc,pgFinish
    call typePage
    ld bc,pgDots3
.dots:
    ld hl,320*185
    call .art
    ld a,(pgIndex)
    cp a,1
    jr z,.compact
    cp a,2
    jr z,.compact
    xor a,a
    jr .mode
.compact:
    ld a,1
.mode:
    ld (pgCompactMode),a
    ld a,(pgDir)
    or a,a
    call nz,pgSlide
    ld a,(pgIndex)
    cp a,2
    jr nz,.normal
    call warnShow
    jr .input
.normal:
    call pgWipe
    call pgStill
    call orbPresent
.wait:
    call yzKey
.input:
    cp a,ti.skEnter
    jr z,.forward
    cp a,ti.skClear
    jr nz,.arrow
    ld a,(pgReplay)
    or a,a
    ret nz
    jr .back
.arrow:
    cp a,ti.skLeft
    jr nz,.wait
.back:
    ld a,(pgIndex)
    or a,a
    jr z,.wait
    dec a
    ld (pgIndex),a
    ld a,2
    ld (pgDir),a
    jp .redraw
.forward:
    ld a,(pgIndex)
    cp a,3
    jp z,pgDepart
    inc a
    ld (pgIndex),a
    ld a,1
    ld (pgDir),a
    jp .redraw
.art:
    ld de,(pxPage)
    add hl,de
    ex de,hl
    jp pxBlit

; Shift the visible page by eased horizontal steps, bringing in each
; newly uncovered strip from the fully rendered hidden page.
pgSlide:
    push ix
    ; The transition from the warning runs in reverse before the slide.
    ld a,(pxSolid)
    or a,a
    call nz,warnReverse
    ld a,(orbLeft)
    ld (alignRemaining),a
    ld a,(orbColor)
    ld (alignColor),a
    ld a,(pgCompactMode)
    or a,a
    ld hl,pgGrow
    jr z,.grow
    ld hl,pgShrink
.grow:
    ld (flyCoord),hl
    xor a,a
    ld (flySlide),a
    ld ix,slideSteps
    ld hl,0
    ld (slTotal),hl
.frame:
    ld a,(ix)
    or a,a
    jp z,.done
    inc ix
    ld bc,0
    ld c,a
    ld (slStep),bc
    ld hl,320
    or a,a
    sbc hl,bc
    ld (slSpan),hl
    ld de,(ti.mpLcdUpbase)
    ld hl,(pxPage)
    or a,a
    sbc hl,de
    push hl
    ld hl,(slTotal)
    add hl,bc
    ld (slTotal),hl
    ex de,hl
    ld hl,320
    or a,a
    sbc hl,de
    push hl
    pop bc
    pop hl
    ld a,(pgDir)
    cp a,1
    jr nz,.back
    or a,a
    sbc hl,bc
    ld (slOffset),hl
    call pxSync
    ld hl,(ti.mpLcdUpbase)
    ld de,320*89
    add hl,de
    ex de,hl
    ld a,151
.next:
    ld hl,(slStep)
    add hl,de
    ld bc,(slSpan)
    ldir
    ld hl,(slOffset)
    add hl,de
    ld bc,(slStep)
    ldir
    dec a
    jr nz,.next
    jr .tick
.back:
    add hl,bc
    ld (slOffset),hl
    call pxSync
    ld hl,(ti.mpLcdUpbase)
    ld de,76799
    add hl,de
    ex de,hl
    ld a,151
.prev:
    push de
    pop hl
    ld bc,(slStep)
    or a,a
    sbc hl,bc
    ld bc,(slSpan)
    lddr
    ld hl,(slOffset)
    add hl,de
    ld bc,(slStep)
    lddr
    dec a
    jr nz,.prev
.tick:
    call pxTick
    ld a,(pgIndex)
    cp a,2
    call z,warnAlign
    ld a,(flySlide)
    or a,a
    jr nz,.cached
    call pgCache
    ld a,3
.cached:
    dec a
    ld (flySlide),a
    push ix
    ld ix,(flyCoord)
    ld a,(pgIndex)
    ld b,a
    ld a,(pgDir)
    add a,b
    cp a,3
    jr nz,.scaled
    ld ix,pgCompact
.scaled:
    call pgScale
    ld (flyCoord),ix
    pop ix
    ld hl,(pxPage)
    ld de,(ti.mpLcdUpbase)
    ld bc,89*320
    ldir
    jp .frame
.done:
    pop ix
    ret
slideSteps: db 6,16,33,47,58,58,47,33,16,6,0

; Draw the current unscaled angle into a hidden buffer, cache a compact
; 86x86 tile, then resample it with the current easing map.
flyW := pxVars+106
flyCoord := pxVars+107
flyRows := pxVars+110
flyDst := pxVars+113
flyMap := pxVars+116
flyCount := pxVars+119
flySlide := pxVars+120
pgWipe:
    ld hl,(pxPage)
    ld de,320*3+117
    add hl,de
    ex de,hl
    ld hl,3*256+86
    ld bc,85
    jp pxFill
pgCache:
    call pgWipe
    call orbDraw
    ld hl,(pxPage)
    ld de,320*3+117
    add hl,de
    ld de,pxPacked
    ld a,86
.loop:
    ld bc,86
    ldir
    ld bc,320-86
    add hl,bc
    dec a
    jr nz,.loop
    ret
pgScale:
    ld hl,(pxPage)
    ld de,0
    add hl,de
    ex de,hl
    ld hl,89
    ld bc,202
    call pxFill
    ld hl,0
    ld l,(ix)
    ld h,(ix+1)
    ld de,(pxPage)
    add hl,de
    ld (flyDst),hl
    ld a,(ix+2)
    ld (flyW),a
    ld (flyCount),a
    lea ix,ix+3
    ld (flyMap),ix
.row:
    ld h,86
    ld l,(ix)
    inc ix
    mlt hl
    ld de,pxPacked
    add hl,de
    ld (flyRows),hl
    ld hl,(flyMap)
    ld de,(flyDst)
    ld a,(flyW)
    ld b,a
    ld a,(flyRows)
    ld c,a
.pixel:
    push hl
    ld a,(hl)
    ld hl,(flyRows)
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
    ld hl,(flyDst)
    ld de,320
    add hl,de
    ld (flyDst),hl
    ld hl,flyCount
    dec (hl)
    jr nz,.row
    ret
pgDepart:
    push ix
    ld ix,pgFlight
    xor a,a
    ld (flySlide),a
.loop:
    ld a,(ix+2)
    or a,a
    jr z,.finish
    ld a,(flySlide)
    or a,a
    jr nz,.cached
    call pgCache
    ld a,4
.cached:
    dec a
    ld (flySlide),a
    call pgScale
    call pxSwap
    call pxTick
    jr .loop
.finish:
    pop ix
    ld b,10
.hold:
    push bc
    call pxSync
    call pxTick
    pop bc
    djnz .hold
    ret
pgStill:
    ld a,(pgIndex)
    cp a,1
    jp nz,orbDraw
    push ix
    call pgCache
    ld ix,pgCompact
    call pgScale
    pop ix
    ret
