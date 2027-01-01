; Rebuild the switch display from the OS and our active parser.
; The LCD command has no reliable readback on the supported emulator.
settingsRead:
    ld a,(settingsFlags)
    and a,1 shl BIT_INVERT
    bit ti.lwrCaseActive,(iy+ti.appLwrCaseFlag)
    jr z,.apd
    set BIT_LOWERCASE,a
.apd:
    bit ti.apdAble,(iy+ti.apdFlags)
    jr z,.parser
    set BIT_AUTO_POWER_OFF,a
.parser:
    ld (settingsFlags),a
    bit ti.parserHookActive,(iy+ti.hookflags4)
    ret z
    ld hl,(ti.parserHookPtr)
    ld de,parser-1
    call control.compare
    ret nz
    ld hl,settingsFlags
    set BIT_DIRECT_LAUNCH,(hl)
    ret

; Apply just the selected row. Return carry only for a busy LCD.
settingsApplyRow:
    or a,a
    jr z,settingsInvert
    cp a,BIT_LOWERCASE
    jr z,settingsLowercase
    cp a,BIT_AUTO_POWER_OFF
    jr z,settingsAPD
    call settingsDirect
    or a,a
    ret
settingsAPD:
    ld a,(settingsFlags)
    bit BIT_AUTO_POWER_OFF,a
    jr z,.off
    call ti.EnableAPD
    or a,a
    ret
.off:
    call ti.DisableAPD
    or a,a
    ret
settingsLowercase:
    ld a,(settingsFlags)
    or a,a
    res ti.lwrCaseActive,(iy+ti.appLwrCaseFlag)
    bit BIT_LOWERCASE,a
    ret z
    set ti.lwrCaseActive,(iy+ti.appLwrCaseFlag)
    ret

settingsDirect:
    call control.parserFree
    ret nz
    bit ti.parserHookActive,(iy+ti.hookflags4)
    ret z
    ld a,(settingsFlags)
    bit BIT_DIRECT_LAUNCH,a
    ld hl,parser-1
    jr nz,.set
    ld hl,explicitLaunchOnly-1
.set:
    jp ti.SetParserHook

settingsInvert:
    ld a,(settingsFlags)
    call displaySetInversion
    ret c
    ld a,1
    ld (inversionKnown),a
    ret

displaySetInversion:
    and a,1 shl BIT_INVERT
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
