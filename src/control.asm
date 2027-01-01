; Shared activation, conflict handling and hook ownership checks.
control:
    call ti.RunIndicOff
if defined PARADOX_UI
    ; While ENTER remains down, allow a deliberate DEL chord. A
    ; normal tap finishes as soon as ENTER is released.
    ld b,90
.held:
    ld a,(ti.kbdG6)
    and a,ti.kbdEnter
    jr z,.enable
    ld a,(ti.kbdG1)
    and a,ti.kbdDel
    jp nz,disableIfOwned
    push bc
    call ti.Delay10ms
    pop bc
    djnz .held
.enable:
end if
    ; On a conflict, remove only our remaining callback, if any.
    bit ti.catalog1HookActive,(iy+ti.hookflags4)
    ld hl,.catalog1Busy
    jr nz,.conflict
    call .parserFree
    ld hl,.parserBusy
    jr nz,.conflict
    call .catalogFree
    ld hl,.catalog2Busy
    jr nz,.conflict
    ; Ownership is known here. The panel needs both hooks. The
    ; toggle also detaches a surviving hook after a partial removal.
    bit ti.parserHookActive,(iy+ti.hookflags4)
if defined PARADOX_UI
    jr z,.activate
    bit ti.catalog2HookActive,(iy+ti.hookflags2)
    jp nz,panelOpen
else
    jr nz,.disable
    bit ti.catalog2HookActive,(iy+ti.hookflags2)
    jr z,.activate
.disable:
    call .detach
    ld hl,.disabled
    jr .notice
end if
.activate:
if defined PARADOX_UI
    call brightnessRead
    call guideFirstRun
end if
    ld hl,parser-1
    call ti.SetParserHook
    ld hl,catalogHook
    call ti.SetCatalog2Hook
if defined PARADOX_UI
    jp splashShowStatus
else
    ld hl,.enabled
    jr .notice
end if
.exit:
    call ti.RunIndicOn
    ld a,ti.kClear
    jp ti.JForceCmd
.conflict:
    push hl
    call .detach
    call ti.ClrScrn
    call ti.HomeUp
    pop hl
    call ti.PutS
    call ti.NewLine
    ld hl,.inactive
    call ti.PutS
    call ti.GetKey
    jr .exit
if ~ defined PARADOX_UI
.notice:
    push hl
    call ti.ClrScrn
    call ti.HomeUp
    ld hl,.title
    call ti.PutS
    call ti.NewLine
    pop hl
    call ti.PutS
    ld b,48
    jp noticeWait
.title:    db "Paradox ",PARADOX_VERSION,0
.enabled:  db "ASM Enabled",0
.disabled: db "ASM Disabled",0
end if
.catalog1Busy: db "Catalog 1 hook in use",0
.catalog2Busy: db "Catalog 2 hook in use",0
.parserBusy:   db "Parser hook in use",0
.inactive:     db "Paradox is inactive.",0

.detach:
    call helpDetach
    bit ti.catalog2HookActive,(iy+ti.hookflags2)
    jr z,.parser
    call .catalogFree
    call z,ti.ClrCatalog2Hook
.parser:
    bit ti.parserHookActive,(iy+ti.hookflags4)
    ret z
    call .parserFree
    jp z,ti.ClrParserHook
    ret
.parserFree:
    bit ti.parserHookActive,(iy+ti.hookflags4)
    ret z
    ld hl,(ti.parserHookPtr)
    ld de,parser-1
if defined PARADOX_UI
    call .compare
    ret z
    ld hl,(ti.parserHookPtr)
    ld de,explicitLaunchOnly-1
end if
    jr .compare
.catalogFree:
    bit ti.catalog2HookActive,(iy+ti.hookflags2)
    ret z
    ld hl,(ti.catalog2HookPtr)
    ld de,catalogHook
.compare:
    or a,a
    sbc hl,de
    ret
