displayInit:
    ; GetCSC does not run the OS idle timer. Keep the interval TI-OS
    ; supplied on entry and arm it only while waiting for input.
    ld a,(ti.apdTimer)
    ld (idlePeriod),a
    ld hl,ti.mpLcdPalette
    ld de,SAVED_PALETTE
    ld bc,PALETTE_BYTES
    ldir
    ld bc,assetGlyphs
    ld de,GLYPH_BUFFER
    call unpackStream
    ld bc,assetRowColors
    ld de,ROW_COLORS
    call unpackStream
    xor a,a
    ld (idleArmed),a
    ld (secondPending),a
    ld (gradientPhase),a
    ld (gradientDelay),a
    ld (textOverride),a
    ld (guideCompactMode),a
    ld (logoSize),a
    ld (triangleSolid),a
    ld hl,DISPLAY_PAGE_B
    ld (displayBackBuffer),hl
    ; Keep the old framebuffer intact until indexed mode is latched.
    ld hl,ti.mpLcdPalette
    ld de,ti.mpLcdPalette+2
    ld (hl),$2c
    inc hl
    ld (hl),$10
    dec hl
    ld bc,PALETTE_BYTES-word
    ldir
    call displayWaitFrame
    ld a,$27
    ld (ti.mpLcdCtrl),a
    jp displayWaitFrame

displaySetPalette:
    call gradientApply
    ld hl,assetForeground
    ld de,ti.mpLcdPalette+GRADIENT_BYTES
    ld bc,FOREGROUND_BYTES
    ldir
    ld hl,assetPalette
    ld bc,PANEL_COLOR_BYTES
    ldir
    ret

; Use a consistent fill across the palette and framebuffer handoff.
displayRestore:
    call idleStop
    ld a,$ff
    jr displayRestoreFill

displayRestoreDark:
    call idleStop
    xor a,a
displayRestoreFill:
    push af
    set ti.graphDraw,(iy+ti.graphFlags)
    ; A uniform indexed palette lets us clear both framebuffers
    ; for 565 mode without one scanout of misinterpreted pixel data.
    call displayWaitFrame
    pop af
    ld hl,ti.mpLcdPalette
    ld de,ti.mpLcdPalette+1
    ld (hl),a
    ld bc,PALETTE_BYTES-1
    ldir
    ld hl,ti.vRam
    ld de,ti.vRam+1
    ld (hl),a
    ld bc,2*DISPLAY_PAGE_BYTES-1
    ldir
    ld hl,ti.vRam
    ld (ti.mpLcdUpbase),hl
    ld a,$2d
    ld (ti.mpLcdCtrl),a
    call displayWaitFrame
    ld hl,SAVED_PALETTE
    ld de,ti.mpLcdPalette
    ld bc,PALETTE_BYTES
    ldir
    ret
; Acknowledge next-base update and wait with a bounded fallback.
displaySwap:
    ld hl,(displayBackBuffer)
    ld (ti.mpLcdUpbase),hl
    ld a,h
    or a,a
    ld hl,ti.vRam
    jr nz,.set
    ld hl,DISPLAY_PAGE_B
.set:
    ld (displayBackBuffer),hl
    jp displayWaitFrame

gradientTick:
    ld a,(gradientDelay)
    inc a
    and a,3
    ld (gradientDelay),a
    ret nz
    ld a,(gradientPhase)
    dec a
    cp a,255
    jr nz,.store
    ld a,GRADIENT_COLORS-1
.store:
    ld (gradientPhase),a

gradientApply:
    ld a,(gradientPhase)
    add a,a
    ld hl,assetGradient
    ld bc,0
    ld c,a
    add hl,bc
    ld de,ti.mpLcdPalette
    ld bc,GRADIENT_BYTES
    ldir
    ret
; Fill a rectangle with y-indexed rows. DE=start, BC=width-1, H=y, L=height.
displayClear:
    ld de,(displayBackBuffer)
    ld hl,ti.lcdHeight
    ld bc,ti.lcdWidth-1

displayFillRect:
    push hl
    push bc
    ld a,h
    ld hl,ROW_COLORS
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
    ld bc,ti.lcdWidth
    add hl,bc
    ex de,hl
    pop bc
    pop hl
    inc h
    dec l
    jr nz,displayFillRect
    ret
; Transparent literal spans. BC=packed stream, DE=target.
displayBlit:
    push de
    ld de,SPRITE_BUFFER
    call unpackStream
    pop de
    ld hl,SPRITE_BUFFER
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
