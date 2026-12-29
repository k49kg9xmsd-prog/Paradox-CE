; Control panel for the CE Python (ADL). Nothing here runs on boot.
yzPanel:
    call yzLoad
    call lightApply
    xor a,a
    ld (yzChoice),a
    call pxInit
yzRefresh:
    xor a,a
    ld (pgCompactMode),a
    ld a,1
    call orbSet
    call pxClear
    ld bc,pxHead
    call typePage
    ld bc,pxFoot
    call typePage
    xor a,a
.rows:
    call yzDraw
    ld a,(yzLine)
    inc a
    cp a,8
    jr nz,.rows
    call orbShow
yzInput:
    call yzKey
yzDispatch:
    cp a,ti.skClear
    jp z,yzExit
    cp a,ti.skDown
    jr z,.down
    cp a,ti.skUp
    jr z,.up
    cp a,ti.skEnter
    jr z,.select
    ld b,a
    ld a,(yzChoice)
    cp a,4
    jp z,lightKeys
    jr nc,yzInput
    ld a,b
    cp a,ti.skLeft
    jr z,.select
    cp a,ti.skRight
    jr nz,yzInput
.select:
    ld a,(yzChoice)
    cp a,4
    jr z,yzInput
    cp a,5
    jp z,yzReset
    cp a,6
    jp z,pgAboutShow
    cp a,7
    jp z,yzAskOff
    call yzMask
    ld a,(yzBits)
    xor a,b
    ld (yzBits),a
    ld a,(yzChoice)
    or a,a
    jr nz,.redraw
    ld a,(yzBits)
    call yzColor
    jr nc,.redraw
    ld a,(yzBits)
    xor a,1
    ld (yzBits),a
    call yzBusy
    jp yzRefresh
.down:
    ld a,(yzChoice)
    inc a
    cp a,8
    jr c,.go
    xor a,a
    jr .go
.up:
    ld a,(yzChoice)
    dec a
    jp p,.go
    ld a,7
.go:
    ld (yzChoice),a
.redraw:
    jp yzRefresh

yzMask:
    ld b,1
    or a,a
    ret z
.loop:
    sla b
    dec a
    jr nz,.loop
    ret

yzKey:
    ei
    call pxSync
    call pxTick
    call orbTick
    call ti.GetCSC
    or a,a
    jr z,yzKey
    ret
yzAskOff:
    ld bc,yzAsk1
    call yzQuestion
    jp nz,yzRefresh
    call yzSave
    jr nz,yzError
    ld a,28
    ld (yzBits),a
    call yzApply
    call dreamOff
    jp control.release
yzDisable:
    ld a,28
    ld (yzBits),a
    call yzApply
    call pxInit
    call pxStart
    call dreamOff
    jp control.release
yzReset:
    ld bc,yzAsk0
    call yzQuestion
    jp nz,yzRefresh
    ld a,28
    ld (yzBits),a
    call yzApply
    call c,yzBusy
    jp yzRefresh
yzExit:
    call yzSave
    jr nz,yzError
    call pxRestore
    call yzApply
    jp control.exit
yzError:
    ld bc,yzAsk2
    call yzQuestion
    call yzLoad
    call lightApply
    call yzApply
    jp yzRefresh
yzBusy:
    ld bc,yzAsk3
yzQuestion:
    push bc
    xor a,a
    ld (pgCompactMode),a
    ld a,1
    call orbSet
    call pxClear
    ld de,(pxPage)
    ld bc,pxHead
    call typePage
    pop bc
    push bc
    call typePage
    pop hl
    ld de,yzAsk2
    or a,a
    sbc hl,de
    ld bc,pxConfirm0
    jr c,.confirm
    ld bc,pxConfirm1
.confirm:
    push bc
    ld hl,320*178
    call pgBar
    pop bc
    call typePage
    call orbShow
.wait:
    call yzKey
    cp a,ti.skEnter
    ret z
    cp a,ti.skClear
    jr nz,.wait
    or a,a
    ret

yzApply:
    ld a,(yzBits)
    bit 2,a
    jr z,.noAPD
    call ti.EnableAPD
    jr .next
.noAPD:
    call ti.DisableAPD
.next:
    ld a,(yzBits)
    res ti.lwrCaseActive,(iy+ti.appLwrCaseFlag)
    bit 1,a
    jr z,.direct
    set ti.lwrCaseActive,(iy+ti.appLwrCaseFlag)
.direct:
    push af
    call control.parserFree
    jr nz,.skip
    bit ti.parserHookActive,(iy+ti.hookflags4)
    jr z,.skip
    ld a,(yzBits)
    bit 3,a
    ld hl,parser-1
    jr nz,.set
    ld hl,yzExplicit-1
.set:
    call ti.SetParserHook
.skip:
    pop af
yzColor:
    and a,1
    or a,$20
    ld e,a
    ; One 9-bit LCD command. Leave the Python coprocessor and a
    ; non-idle SPI controller alone. Restore the original framing.
    di
    in0 a,($09)
    bit 4,a
    jr nz,.busy
    ld a,(ti.mpSpiCtrl2)
    or a,a
    jr nz,.busy
    ld a,(ti.mpSpiStatus)
    and a,$f4
    jr nz,.busy
    ld a,(ti.mpSpiStatus+1)
    and a,$f1
    jr nz,.busy
    ld hl,ti.mpSpiDataWidth
    ld b,(hl)
    ld (hl),8
    ld hl,ti.mpSpiCtrl2+1
    ld c,(hl)
    ld (hl),1
    ld hl,ti.mpSpiData+1
    ld (hl),0
    dec hl
    ld (hl),e
    ld a,1
    ld (ti.mpSpiCtrl2),a
    xor a,a
.wait:
    dec a
    jr nz,.wait
    xor a,a
    ld (ti.mpSpiCtrl2),a
    ld a,c
    ld (ti.mpSpiCtrl2+1),a
    ld a,b
    ld (ti.mpSpiDataWidth),a
    or a,a
    ei
    ret
.busy:
    scf
    ei
    ret

yzDraw:
    ld (yzLine),a
    ld h,a
    ld l,22
    mlt hl
    ld a,l
    add a,38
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
    ld de,(pxPage)
    add hl,de
    ld (pxDst),hl
    ld a,(yzLine)
    ld b,a
    ld a,(yzChoice)
    cp a,b
    jr nz,.plain
    ld de,(pxDst)
    ld bc,pxHighlight
    call pxBlit
    ld a,236
    ld (tyForce),a
.plain:
    ld a,(yzLine)
    ld b,a
    add a,a
    add a,b
    ld hl,pxRowOffsets
    ld de,0
    ld e,a
    add hl,de
    ld bc,(hl)
    ld hl,pxHead
    add hl,bc
    push hl
    pop bc
    ld de,(pxDst)
    call typeAt
    ld a,(yzLine)
    cp a,4
    call z,lightDraw
    xor a,a
    ld (tyForce),a
    ld a,(yzLine)
    cp a,4
    ret nc
    call yzMask
    ld a,(yzBits)
    and a,b
    ld bc,pxSwitch0
    jr z,.draw
    ld bc,pxSwitch1
.draw:
    ld hl,(pxDst)
    ld de,320*2+244
    add hl,de
    ex de,hl
    jp pxBlit
include 'brightness.asm'
; Only when Direct ASM is off, decline implicit program launches.
; Forward other requests to the unmodified handler with its own IX.
    db $83
yzExplicit:
    or a,a
    ret z
    ld ix,parser
    jp parser
