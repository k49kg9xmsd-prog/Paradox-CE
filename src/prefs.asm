; Paradox 1.0 reads legacy four-switch records. Bit 4 marks the completed introduction.
; An archived AppVar with 8 or 9 bytes: YZCF, version, serial, preferences, [brightness],
; 0xA5 xor serial xor preferences xor optional brightness. 1 invert, 2 lowercase, 4 APD, 8 direct.
yzA: db ti.AppVarObj,'YUZUCFGA'
yzB: db ti.AppVarObj,'YUZUCFGB'

; A=0 or 1. Return A=0 absent, 1 other, 2 valid RAM, 3 valid archive.
; For valid entries HL points to the generation. Read only after checking size.
yzRead:
    or a,a
    ld hl,yzA
    jr z,.name
    ld hl,yzB
.name:
    call ti.Mov9ToOP1
    call ti.ChkFindSym
    jr nc,.found
    xor a,a
    ret
.found:
    ex de,hl
    ld a,b
    cp a,$D0
    ld d,2
    jr nc,.size
    ld bc,18
    add hl,bc
    inc d
.size:
    ld a,(hl)
    cp a,8
    jr z,.sizeOK
    cp a,9
    jr nz,.bad
.sizeOK:
    sub a,7
    ld (lightVersion),a
    inc hl
    ld a,(hl)
    or a,a
    jr nz,.bad
    inc hl
    ld bc,yzMagic
    ld e,4
.loop:
    ld a,(bc)
    cp a,(hl)
    jr nz,.bad
    inc hl
    inc bc
    dec e
    jr nz,.loop
    ld a,(lightVersion)
    cp a,(hl)
    jr nz,.bad
    inc hl
    ld a,(hl)
    inc hl
    ld e,(hl)
    xor a,e
    xor a,$a5
    inc hl
    ld b,a
    ld a,(lightVersion)
    cp a,2
    ld a,b
    jr nz,.legacy
    xor a,(hl)
    inc hl
    cp a,(hl)
    jr nz,.bad
    dec hl
    jr .valid
.legacy:
    cp a,(hl)
    jr nz,.bad
.valid:
    dec hl
    dec hl
    ld a,e
    cp a,32
    jr nc,.bad
    ld a,d
    ret
.bad:
    ld a,1
    ret
yzMagic: db 'YZCF'
lightVersion := pxVars+133

yzLoad:
    ld a,(ti.mpBlLevel)
    cpl
    ld (yzLight),a
    xor a,a
    ld (yzSeq),a
    ld a,12
    ld (yzBits),a
    ld a,2
    ld (yzSlot),a
    xor a,a
    call yzRead
    cp a,3
    jr nz,.b
    xor a,a
    call .take
.b:
    ld a,1
    call yzRead
    cp a,3
    jr nz,.done
    ld a,(yzSlot)
    cp a,2
    jr z,.selectB
    ld a,(yzSeq)
    ld b,a
    ld a,(hl)
    sub a,b
    jr z,.done
    bit 7,a
    jr nz,.done
.selectB:
    ld a,1
    call .take
.done:
    ld a,(yzLight)
    ld (yzOldLight),a
    ld a,(yzBits)
    ld (yzSaved),a
    ret
.take:
    ld (yzSlot),a
    ld a,(hl)
    ld (yzSeq),a
    inc hl
    ld a,(hl)
    ld (yzBits),a
    ld a,(lightVersion)
    cp a,2
    jr nz,.old
    inc hl
    ld a,(hl)
    ld (yzLight),a
    ret
.old:
    ld a,(ti.mpBlLevel)
    cpl
    ld (yzLight),a
    ret

; Write the inactive generation on exit only. Do not touch the live
; record, or any file that does not match our version and checksum.
yzSave:
    ld a,(yzSaved)
    ld b,a
    ld a,(yzBits)
    cp a,b
    jr nz,.write
    ld a,(yzLight)
    ld b,a
    ld a,(yzOldLight)
    cp a,b
    ret z
.write:
    ld hl,.error
    call ti.PushErrorHandler
    ld a,(yzSlot)
    and a,1
    xor a,1
    ld (yzNext),a
    call yzReadNext
    cp a,1
    jr nz,.safe
    ld a,(yzSlot)
    cp a,2
    jp nz,.fail
    xor a,a
    ld (yzNext),a
    call yzReadNext
    cp a,1
    jp z,.fail
.safe:
    or a,a
    jr z,.create
    ld a,(yzNext)
    call yzOp
    call ti.ChkFindSym
    jp c,.fail
    call ti.DelVarArc
.create:
    ld a,(yzNext)
    call yzOp
    ld hl,9
    call ti.CreateAppVar
    inc de
    inc de
    ld a,(yzSeq)
    inc a
    ld (yzRecord+5),a
    ld b,a
    ld a,(yzBits)
    ld (yzRecord+6),a
    xor a,b
    ld b,a
    ld a,(yzLight)
    ld (yzRecord+7),a
    xor a,b
    xor a,$a5
    ld (yzRecord+8),a
    ld hl,yzRecord
    ld bc,9
    ldir
    ld a,(yzNext)
    call yzOp
    call ti.Arc_Unarc
    call yzReadNext
    cp a,3
    jp nz,.fail
    ld a,(yzRecord+5)
    cp a,(hl)
    jp nz,.fail
    inc hl
    ld a,(yzBits)
    cp a,(hl)
    jp nz,.fail
    inc hl
    ld a,(yzLight)
    cp a,(hl)
    jp nz,.fail
    call ti.PopErrorHandler
    xor a,a
    ret
.fail:
    call ti.PopErrorHandler
.error:
    ld a,1
    or a,a
    ret
yzReadNext:
    ld a,(yzNext)
    jp yzRead
yzOp:
    or a,a
    ld hl,yzA
    jr z,.set
    ld hl,yzB
.set:
    jp ti.Mov9ToOP1
