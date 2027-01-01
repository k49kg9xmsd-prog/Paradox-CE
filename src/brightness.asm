; The interface increases from 0 to 255. The panel register runs in reverse.
lightApply:
    ld a,(yzLight)
    cpl
    ld (ti.mpBlLevel),a
    ret
lightKeys:
    ld a,b
    cp a,ti.skLeft
    jr z,.start
    cp a,ti.skRight
    jp nz,yzInput
.start:
    ld (lightDir),a
    ld a,1
    ld (lightStep),a
    ld a,10
    ld (lightRemaining),a
    call lightChange
    ld a,20
.pause:
    ld (lightDelay),a
.loop:
    call pxSync
    call pxTick
    call orbTick
    call ti.GetCSC
    or a,a
    jr z,.check
    ld b,a
    ld a,(lightDir)
    cp a,b
    ld a,b
    jp nz,yzDispatch
.check:
    ld a,(lightDir)
    cp a,ti.skLeft
    ld a,(ti.kbdG7)
    jr nz,.right
    and a,ti.kbdLeft
    jr .held
.right:
    and a,ti.kbdRight
.held:
    or a,a
    jp z,yzInput
    ld hl,lightDelay
    dec (hl)
    jr nz,.loop
    ld hl,lightRemaining
    ld a,(hl)
    or a,a
    jr z,.fast
    dec (hl)
    jr nz,.step
.fast:
    ld a,10
    ld (lightStep),a
.step:
    call lightChange
    ld a,3
    jr .pause
lightDir := pxVars+134
lightDelay := pxVars+135
lightRemaining := pxVars+136
lightStep := pxVars+137
lightChange:
    ld a,(lightStep)
    ld b,a
    ld a,(lightDir)
    cp a,ti.skLeft
    ld a,(yzLight)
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
    ld (yzLight),a
    call lightApply
    ld a,4
    call yzDraw
    jp orbPresent

lightDraw:
    ld a,(yzLight)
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
    ld de,256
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
    ld de,265
    call .digit
    pop af
    ld de,274
.digit:
    ld hl,(pxDst)
    add hl,de
    push hl
    ld b,a
    add a,a
    add a,b
    ld de,0
    ld e,a
    ld hl,brightOffset
    add hl,de
    ld de,(hl)
    ld hl,pxHead
    add hl,de
    push hl
    pop bc
    pop de
    jp typeAt
