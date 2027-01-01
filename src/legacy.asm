; Limited OnBlock (2015) adapter. Nothing is installed when it returns.
; HL = binary payload, DE = payload size, BC = 0. Carry = handled.
legacyInput:
    ld a,e
    cp a,57
    jr nz,.skip
    ld a,d
    or a,a
    ret nz
    bit ti.progExecuting,(iy+ti.newDispF)
    ret z
    push hl,de,bc
    call legacyMatch
    jr nz,.miss
    call legacyWaitForm
    jr nz,.miss
    call ti.RclAns
    ld a,(ti.OP1)
    or a,a
    jr nz,.miss
    ld a,(ti.OP1+2)
    or a,a
    jr nz,.miss
    call legacyWindow
    pop bc,de,hl
    scf
    ret
.miss:
    pop bc,de,hl
.skip:
    or a,a
    ret

; Three independent 19-byte windows. No matching by VAT name.
legacyMatch:
    ex de,hl
    call .sum
    ld bc,$d83b92
    or a,a
    sbc hl,bc
    ret nz
    call .sum
    ld bc,$f652f9
    or a,a
    sbc hl,bc
    ret nz
    call .sum
    ld bc,$7d9e3c
    or a,a
    sbc hl,bc
    ret
.sum:
    ld hl,0
    ld b,19
.next:
    push bc
    push hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    pop bc
    add hl,bc
    ld a,(de)
    inc de
    ld bc,0
    ld c,a
    add hl,bc
    pop bc
    djnz .next
    ret

; Match only an immediately following, side-effect-free polling loop
; Repeat V / getKey->V / End. Leave the interpreter's PC untouched.
legacyWaitForm:
    ld de,(ti.curPC)
    ld hl,(ti.endPC)
    or a,a
    sbc hl,de
    jr c,.no
    ld bc,10
    or a,a
    sbc hl,bc
    jr c,.no
    ex de,hl
    inc hl ; curPC is the closing paren or final name token
    call .sep
    ret nz
    inc hl
    ld a,(hl)
    cp a,ti.tRepeat
    ret nz
    inc hl
    ld a,(hl)
    cp a,ti.tA
    jr c,.no
    cp a,ti.tZ+1
    jr nc,.no
    ld b,a
    inc hl
    call .sep
    ret nz
    inc hl
    ld a,(hl)
    cp a,ti.tGetKey
    ret nz
    inc hl
    ld a,(hl)
    cp a,ti.tStore
    ret nz
    inc hl
    ld a,(hl)
    cp a,b
    ret nz
    inc hl
    call .sep
    ret nz
    inc hl
    ld a,(hl)
    cp a,ti.tEnd
    ret nz
    inc hl
.sep:
    ld a,(hl)
    cp a,ti.tEnter
    ret z
    cp a,ti.tColon
    ret
.no:
    ld a,1
    or a,a
    ret

; Bound a foreground wait to 4 s. No keypad remapping, interrupt mask,
; latch changes, persistent state or writes to the user's program.
; Preserve an already pending break. Regular key delivery stays with
; TI-BASIC getKey, including CLEAR and ENTER.
legacyWindow:
    bit ti.onInterrupt,(iy+ti.onFlags)
    ret nz
    ld c,2
.outer:
    ld b,200
.poll:
    ld hl,ti.kbdG1
    ld a,(hl)
    inc hl
    inc hl
    or a,(hl)
    inc hl
    inc hl
    or a,(hl)
    inc hl
    inc hl
    or a,(hl)
    inc hl
    inc hl
    or a,(hl)
    inc hl
    inc hl
    or a,(hl)
    inc hl
    inc hl
    or a,(hl)
    ret nz
    push bc
    call ti.Delay10ms
    pop bc
    res ti.onInterrupt,(iy+ti.onFlags)
    djnz .poll
    dec c
    jr nz,.outer
    ret
