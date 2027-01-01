; The OS may treat quick re-presses as a held direction. Use physical
; edges for up/down only. After a sustained press let GetCSC determine
; the repeat rate. All actions and modal dialogs still use OS events.
assert ti.kbdDown = ti.skDown  ; Down is already an OS key code.
panelReadKey:
    call uiReadKey
    ld b,a
    cp a,ti.skDown
    jr z,.scan
    cp a,ti.skUp
    jr z,.scan
    or a,a
    ret nz
.scan:
    ; During the OS any-key scan all groups can mirror ENTER as Down.
    ; Reject mixed samples on either side of the group-7 read.
    ld a,(ti.kbdG6)
    or a,a
    jr nz,.none
    ld a,(ti.kbdG7)
    ld c,a
    ld a,(ti.kbdG6)
    or a,a
    jr nz,.none
    ld a,c
    and a,ti.kbdDown+ti.kbdUp
    jr z,.release
    cp a,ti.kbdDown+ti.kbdUp
    jr z,.none
    cp a,ti.kbdUp
    jr nz,.check
    ld a,ti.skUp
.check:
    ld hl,panelHeldDirection
    cp a,(hl)
    jr z,.held
    ld (hl),a
    ld hl,panelRepeatDelay
    ld (hl),PANEL_REPEAT_GUARD
    ret
.held:
    ld hl,panelRepeatDelay
    dec (hl)
    jr nz,.none
    inc (hl)
    cp a,b
    ret z
.none:
    xor a,a
    ret
.release:
    ld (panelHeldDirection),a
    ret

dialogWaitKey:
    ei
    call displayWaitFrame
    call gradientTick
    call logoTick
    call uiReadKey
    or a,a
    jr z,dialogWaitKey
    ret

; Let TI-OS count down at its normal rate. A key stops the clock
; before the UI starts another action, especially a Flash operation.
APD_STOP_TICKS := 1  ; leave the last OS tick for display teardown
uiReadKey:
    call ti.GetCSC
    or a,a
    jr nz,.key
    bit ti.onInterrupt,(iy+ti.onFlags)
    jr z,.idle
    ld a,(secondPending)
    or a,a
    jr nz,.timeout
.idle:
    bit ti.apdAble,(iy+ti.apdFlags)
    jr z,.none
    ld a,(idlePeriod)
    cp a,APD_STOP_TICKS+1
    jr c,.none
    ld a,(ti.apdTimer)
    cp a,APD_STOP_TICKS+1
    jr c,.timeout
    ld a,1
    ld (idleArmed),a
    set ti.apdRunning,(iy+ti.apdFlags)
.none:
    xor a,a
    ret
.key:
    push af
    xor a,ti.sk2nd
    jr nz,.clear
    res ti.onInterrupt,(iy+ti.onFlags)
    inc a
    jr .remember
.clear:
    xor a,a
.remember:
    ld (secondPending),a
    call idleStop
    pop af
    ret
.timeout:
    ; An interrupted guide must never mark itself complete.
    res ti.onInterrupt,(iy+ti.onFlags)
    call displayRestore
    call ti.PowerOff
    jp control.exit

idleStop:
    ; Only restore the timer and backlight after our own idle interval.
    ; Animation-only paths can inherit a running OS timer.
    ld hl,idleArmed
    bit 0,(hl)
    ret z
    res 0,(hl)
    res ti.apdRunning,(iy+ti.apdFlags)
    ld a,(idlePeriod)
    ld (ti.apdTimer),a
    jp brightnessApply
