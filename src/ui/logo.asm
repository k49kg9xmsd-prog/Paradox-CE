; Rotating logo and page presentation.
logoSetSize:
    ld b,a
    ld a,(logoSize)
    cp a,b
    ret z
    ld a,b
    ld (logoSize),a
    ld a,1
    ld (logoColor),a
    ld (logoDelay),a

logoReset:
    ld a,(logoSize)
    cp a,1
    ld hl,assetLogoMini
    ld a,ASSET_MINI_FRAMES
    jr z,.store
    ld hl,assetLogoBig
    ld a,ASSET_BIG_FRAMES
.store:
    ld (logoNextFrame),hl
    ld (logoFramesLeft),a
    ret

logoDraw:
    ld a,(logoSize)
    or a,a
    ret z
    push ix
    ld ix,(logoNextFrame)
    call triangleDraw
    ld (logoNextFrame),ix
    pop ix
    ld hl,logoFramesLeft
    dec (hl)
    ret nz
    ; After 120 degrees the faces exchange places.
    ld a,(logoColor)
    dec a
    jr nz,.set
    ld a,3
.set:
    ld (logoColor),a
    jp logoReset

logoPresent:
    call logoDraw

displayPresentFull:
    call displaySwap
    call displaySetPalette
    ld hl,(ti.mpLcdUpbase)
    ld de,(displayBackBuffer)
    ld bc,DISPLAY_PAGE_BYTES
    ldir
    ret

logoTick:
    ld a,(logoSize)
    or a,a
    ret z
    ld hl,logoDelay
    dec (hl)
    ret nz
    cp a,1
    jr z,.mini
    ld (hl),6
    ld a,(guideCompactMode)
    or a,a
    jr z,.large
    call guideDrawLogo
    jp displaySwap
.large:
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*3+117
    add hl,de
    ex de,hl
    ld hl,3*256+86
    ld bc,85
    call displayFillRect
    call logoDraw
    jp displaySwap
.mini:
    ld (hl),12
    call logoDrawSmall
    jp displaySwap

logoDrawSmall:
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*2+11
    add hl,de
    ex de,hl
    ld hl,2*256+36
    ld bc,35
    call displayFillRect
    jp logoDraw
