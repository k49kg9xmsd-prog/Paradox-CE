splashStart:
    push ix
    push iy
    call displayInit
    call displayClear
    ld bc,assetWordmark
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*149
    add hl,de
    ex de,hl
    call displayBlit
    ld bc,assetTagline
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*188
    add hl,de
    ex de,hl
    call displayBlit
    call displaySwap
    call displaySetPalette
    ld hl,(ti.mpLcdUpbase)
    ld de,(displayBackBuffer)
    ld bc,DISPLAY_PAGE_BYTES
    ldir
    ; No more sprite blits until the splash ends.
    ld bc,assetSplashLighten
    ld de,SPRITE_BUFFER
    call unpackStream
    ld ix,assetSplashFrames
    xor a,a
    ld (splashFrame),a
.next:
    ld a,(splashFrame)
    cp a,89
    jr nc,.wide
    cp a,76
    jr c,.small
    cp a,78
    jr c,.letters
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*62+94
    add hl,de
    ex de,hl
    ld hl,62*256+116
    ld bc,131
    call displayFillRect
    jr .draw
.letters:
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*149+22
    add hl,de
    ex de,hl
    ld hl,149*256+60
    ld bc,275
    call displayFillRect
.small:
    ld hl,(displayBackBuffer)
    ld de,ti.lcdWidth*14+90
    add hl,de
    ex de,hl
    ld hl,14*256+135
    ld bc,139
    call displayFillRect
    jr .draw
.wide:
    call displayClear
.draw:
    ld a,1
    ld (logoColor),a
    call triangleDraw
.flip:
    call displaySwap
    call gradientTick
    call splashTint
    ld a,(splashFrame)
    cp a,62
    jr nc,.single
    call displayWaitFrame
    call gradientTick
    ld a,(splashFrame)
    inc a
.single:
    inc a
    ld (splashFrame),a
    cp a,97
    jp nz,.next
    call displayWaitFrame
    call displayRestore
    pop iy
    pop ix
    ret

splashTint:
    ld a,(splashFrame)
    cp a,94
    jr nc,.final
    sub a,65
    ret c
    cp a,11
    ret nc
    ld h,a
    ld l,16
    mlt hl
    ld bc,assetSplashFade
    add hl,bc
    ld de,PANEL_PALETTE
    ld bc,16
    ldir
    ret
.final:
    sub a,94
    ld hl,SPRITE_BUFFER
    ld bc,GRADIENT_BYTES+FOREGROUND_BYTES
    jr z,.apply
    add hl,bc
    dec a
    jr z,.apply
    add hl,bc
.apply:
    ld de,ti.mpLcdPalette
    ldir
    ret
