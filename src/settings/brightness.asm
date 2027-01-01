; The interface increases from 0 to 255. The panel register runs in reverse.
brightnessRead:
    ld a,(ti.mpBlLevel)
    cpl
    ld (settingsBrightness),a
    ret

brightnessApply:
    ld a,(settingsBrightness)
    cpl
    ld (ti.mpBlLevel),a
    ret

brightnessHandleKey:
    ld a,b
    cp a,ti.skLeft
    jr z,.start
    cp a,ti.skRight
    jp nz,panelWaitFrame
.start:
    ld (brightnessDirection),a
    ld a,1
    ld (brightnessStep),a
    ld a,BRIGHTNESS_SLOW_STEPS
    ld (brightnessStepsLeft),a
    call brightnessAdjust
    ld a,BRIGHTNESS_FIRST_DELAY
.pause:
    ld (brightnessDelay),a
.loop:
    call displayWaitFrame
    call gradientTick
    call logoTick
    call panelReadKey
    or a,a
    jr z,.check
    ld b,a
    ld a,(brightnessDirection)
    cp a,b
    ld a,b
    jp nz,panelDispatch
.check:
    ld a,(brightnessDirection)
    cp a,ti.skLeft
    ld a,(ti.kbdG7)
    jr nz,.right
    and a,ti.kbdLeft
    jr .held
.right:
    and a,ti.kbdRight
.held:
    or a,a
    jp z,panelWaitFrame
    ld hl,brightnessDelay
    dec (hl)
    jr nz,.loop
    ld hl,brightnessStepsLeft
    ld a,(hl)
    or a,a
    jr z,.fast
    dec (hl)
    jr nz,.step
.fast:
    ld a,BRIGHTNESS_FAST_STEP
    ld (brightnessStep),a
.step:
    call brightnessAdjust
    ld a,BRIGHTNESS_NEXT_DELAY
    jr .pause

brightnessAdjust:
    ld a,(brightnessStep)
    ld b,a
    ld a,(brightnessDirection)
    cp a,ti.skLeft
    ld a,(settingsBrightness)
    jr nz,.up
    sub a,b
    jr nc,.store
    xor a,a
    jr .store
.up:
    add a,b
    jr nc,.store
    ld a,255
.store:
    ld hl,settingsBrightness
    cp a,(hl)
    ret z
    ld (hl),a
    call brightnessApply
    ld a,ROW_BRIGHTNESS
    jp panelUpdateRows

brightnessDraw:
    ld a,(settingsBrightness)
    ld b,0
.hundreds:
    cp a,100
    jr c,.hundred
    sub a,100
    inc b
    jr .hundreds
.hundred:
    push af
    ld a,b
    ld de,BRIGHTNESS_X
    call .digit
    pop af
    ld b,0
.tens:
    cp a,10
    jr c,.ten
    sub a,10
    inc b
    jr .tens
.ten:
    push af
    ld a,b
    ld de,BRIGHTNESS_X+DIGIT_ADVANCE
    call .digit
    pop af
    ld de,BRIGHTNESS_X+2*DIGIT_ADVANCE
.digit:
    ld hl,(panelRowAddress)
    add hl,de
    push hl
    ld b,a
    add a,a
    add a,b
    ld de,0
    ld e,a
    ld hl,assetDigitOffsets
    add hl,de
    ld de,(hl)
    ld hl,assetPanelHeader
    add hl,de
    push hl
    pop bc
    pop de
    jp textDrawAt
