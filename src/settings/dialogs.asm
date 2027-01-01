; Confirmation, cancellation, save and error paths.
dialogConfirmDisable:
    ld bc,assetDisablePrompt
    call dialogConfirm
    jp nz,panelRedrawAll
    ; The settings panel already owns the indexed display.
    jr settingsDisable

; The DEL shortcut must not change system options on an inactive app.
disableIfOwned:
    bit ti.parserHookActive,(iy+ti.hookflags4)
    jr z,.catalog
    call control.parserFree
    jr z,.start
.catalog:
    bit ti.catalog2HookActive,(iy+ti.hookflags2)
    jp z,control.exit
    call control.catalogFree
    jp nz,control.exit
.start:
    call displayInit
    call displaySetPalette
settingsDisable:
    ; Keep the historical disable defaults without touching brightness.
    ld a,FLAGS_DEFAULT
    ld (settingsFlags),a
    call displaySetInversion
    ; A busy display must never prevent hook removal. Report it after
    ; returning to native display mode, even on the DEL shortcut.
    push af
    call settingsLowercase
    call settingsAPD
    call disableAnimate
    call control.detach
    pop af
    jp nc,control.exit
    call ti.ClrScrn
    call ti.HomeUp
    ld hl,.disabled
    call ti.PutS
    call ti.NewLine
    ld hl,.busy
    call ti.PutS
    call ti.GetKey
    jp control.exit
.disabled:
    db "Paradox disabled.",0
.busy:
    db "LCD busy. Inversion may   still be on.",0

dialogConfirmReset:
    ld bc,assetResetPrompt
    call dialogConfirm
    jp nz,panelRedrawAll
    ; Leave all four switches alone if the LCD cannot accept a command.
    ld a,FLAGS_DEFAULT
    call displaySetInversion
    jr c,.busy
    ld a,1
    ld (inversionKnown),a
    ld a,FLAGS_DEFAULT
    ld (settingsFlags),a
    call settingsLowercase
    call settingsAPD
    call settingsDirect
    jp panelRedrawAll
.busy:
    call dialogDisplayBusy
    jp panelRedrawAll

panelExit:
    call displayRestore
    jp control.exit

dialogSaveError:
    push af
    call displayInit
    pop af
    cp a,PREFS_SAVE_CONFLICT
    ld bc,assetSaveError
    jr nz,dialogNotice
    ld bc,assetSaveConflict
    jr dialogNotice

dialogDisplayBusy:
    ld bc,assetDisplayBusy

; Callers choose the footer independently of sprite emission order.
dialogNotice:
    ld hl,assetBack
    jr dialogShow
dialogConfirm:
    ld hl,assetConfirmOrCancel
dialogShow:
    push hl,bc
    xor a,a
    ld (guideCompactMode),a
    ld a,1
    call logoSetSize
    call displayClear
    ld de,(displayBackBuffer)
    ld bc,assetPanelHeader
    call textDrawPage
    pop bc
    call textDrawPage
    ld hl,ti.lcdWidth*178
    call guideDrawBar
    pop bc
    call textDrawPage
    call logoPresent
.wait:
    call dialogWaitKey
    cp a,ti.skEnter
    ret z
    cp a,ti.skClear
    jr nz,.wait
    or a,a
    ret
