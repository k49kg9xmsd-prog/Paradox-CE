; Keep the notice visible until a new key or the frame limit.
; A queued key belongs to the command screen.
noticeWait:
    push bc
    ei
    call ti.GetCSC
    pop bc
.wait:
    push bc
    call displayWaitFrame
    pop bc
    bit ti.kbdSCR,(iy+ti.kbdFlags)
    jr z,.next
    ; TI-OS also queues a zero scan code when ENTER is released.
    ld a,(ti.kbdScanCode)
    or a,a
    jr nz,.key
    push bc
    call ti.GetCSC
    pop bc
.next:
    djnz .wait
    jp control.exit
.key:
    call ti.RunIndicOn
    jp ti.JForceCmdNoChar

displayWaitFrame:
    ld a,4
    ld (ti.mpLcdIcr),a
    ld bc,$D000
    ld hl,ti.mpLcdRis
.loop:
    bit 2,(hl)
    ret nz
    dec bc
    ld a,b
    or a,c
    jr nz,.loop
    ret
