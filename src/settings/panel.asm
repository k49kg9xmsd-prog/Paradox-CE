; First entry and dialog returns repaint the entire page. In-place edits
; jump back to panelPoll after swapping, avoiding another frame wait.
panelOpen:
    call brightnessRead
    xor a,a
    ld (panelSelectedRow),a
    call displayInit

panelRedrawAll:
    call settingsRead
    xor a,a
    ld (guideCompactMode),a
    ld a,1
    call logoSetSize
    call displayClear
    ld bc,assetPanelHeader
    call textDrawPage
    ld bc,assetPanelFooter
    call textDrawPage
    xor a,a
.rows:
    call panelDrawRow
    ld a,(panelDrawingRow)
    inc a
    cp a,PANEL_ROW_COUNT
    jr nz,.rows
    call logoPresent
    xor a,a
    ld (panelHeldDirection),a

panelWaitFrame:
    ei
    call displayWaitFrame
    call gradientTick
    call logoTick

panelPoll:
    call panelReadKey
    or a,a
    jr z,panelWaitFrame

panelDispatch:
    cp a,ti.skClear
    jp z,panelExit
    cp a,ti.skDown
    jp z,.down
    cp a,ti.skUp
    jp z,.up
    cp a,ti.skEnter
    jr z,.select
    ld b,a
    ld a,(panelSelectedRow)
    cp a,ROW_BRIGHTNESS
    jp z,brightnessHandleKey
    jr nc,panelWaitFrame
    ld a,b
    cp a,ti.skLeft
    jr z,.direction
    cp a,ti.skRight
    jr nz,panelWaitFrame
.direction:
    push af
    ld a,(panelSelectedRow)
    call panelSwitchMask
    pop af
    cp a,ti.skLeft
    ld a,(settingsFlags)
    jr z,.off
    or a,b
    jr .apply
.off:
    ld c,a
    ld a,b
    cpl
    and a,c
    jr .apply
.select:
    ld a,(panelSelectedRow)
    cp a,ROW_BRIGHTNESS
    jr z,panelWaitFrame
    cp a,ROW_RESET
    jp z,dialogConfirmReset
    cp a,ROW_ABOUT
    jp z,aboutShow
    cp a,ROW_DISABLE
    jp z,dialogConfirmDisable
    call panelSwitchMask
    ld a,(settingsFlags)
    xor a,b
.apply:
    ld (settingsFlags),a
    ld a,(panelSelectedRow)
    call settingsApplyRow
    jr c,.busy
    call settingsRead
    jr .redraw
.busy:
    ; A rejected command cannot establish a new panel state.
    xor a,a
    ld (inversionKnown),a
    ld hl,settingsFlags
    res BIT_INVERT,(hl)
    call dialogDisplayBusy
    jp panelRedrawAll
.down:
    ld a,(panelSelectedRow)
    inc a
    cp a,PANEL_ROW_COUNT
    jr c,.go
    xor a,a
    jr .go
.up:
    ld a,(panelSelectedRow)
    dec a
    jp p,.go
    ld a,PANEL_ROW_COUNT-1
.go:
    ld hl,panelSelectedRow
    ld b,(hl)
    ld (hl),a
    ld a,b
    jr .update
.redraw:
    ld a,(panelSelectedRow)
.update:
    call panelUpdateRows
    jp panelPoll

; A = previous selection (unchanged for an in-place edit).
; Draw into the hidden page, present once, then bring the same rows
; up to date on the other page. Keep navigation wraparound disjoint.
panelUpdateRows:
    ld (panelPreviousRow),a
    call panelRepaintRow
    call panelCompareRows
    call nz,panelRepaintRow
    call logoDrawSmall
    call displaySwap
    ld a,(panelPreviousRow)
    call panelCopyRow
    call panelCompareRows
    ret z

panelCopyRow:
    call panelRowOffset
    push hl
    ld de,(displayBackBuffer)
    add hl,de
    ex de,hl
    pop hl
    ld bc,(ti.mpLcdUpbase)
    add hl,bc
    ld bc,PANEL_ROW_BYTES
    ldir
    ret
; A = selected row. Z when only one row needs updating.
panelCompareRows:
    ld hl,panelPreviousRow
    ld a,(panelSelectedRow)
    cp a,(hl)
    ret

panelRepaintRow:
    ld (panelDrawingRow),a
    call panelRowOffset
    ld de,(displayBackBuffer)
    add hl,de
    ex de,hl
    ld h,a
    ld l,PANEL_ROW_HEIGHT
    ld bc,PANEL_WIDTH-1
    call displayFillRect
    ld a,(panelDrawingRow)
    jp panelDrawRow

; A = switch row (0..3). B = corresponding preference mask.
panelSwitchMask:
    ld b,1
    or a,a
    ret z
.loop:
    sla b
    dec a
    jr nz,.loop
    ret
