;----------------------------------------
;
; Paradox 1.0 / Adapted from AsmHook2 - main.asm
; By RoccoLox Programs and Jacobly
; Copyright 2025 - 2026
;
;----------------------------------------

include 'include/ez80.inc'
include 'include/tiformat.inc'
format ti archived executable protected program 'PARADOX'
include 'include/app.inc'
include 'include/ti84pceg.inc'

macro relocate? name, address* ; macro by MateoConLechuga
    name.source? := $
    name.destination? := address
    org name.destination?
    macro name.copy?
        ld hl, name.source?
        ld de, name.destination?
        ld bc, name.length?
        ldir
    end macro
    macro name.run
        name.copy
        jp name.destination?
    end macro
    macro name.call
        name.copy
        call name.destination?
    end macro
    macro end?.relocate?
        name.length? := $ - name.destination?
        org name.source? + name.length?
        purge end?.relocate?
    end macro
end macro

include 'installer.asm'

app_start 'Paradox', '(C)  2025-2026 RoccoLox and jacobly', 0

; Launch normally to enable. Optional DEL chord releases only our own
; callbacks before an upgrade. Re-opening shows Settings.
control:
    call ti.RunIndicOff
    ; While ENTER remains down, allow a deliberate DEL chord. A
    ; normal tap finishes as soon as ENTER is released.
    ld b,90
.held:
    ld a,(ti.kbdG6)
    and a,ti.kbdEnter
    jr z,.enable
    ld a,(ti.kbdG1)
    and a,ti.kbdDel
    jp nz,yzDisable
    push bc
    call ti.Delay10ms
    pop bc
    djnz .held
.enable:
    ; On a conflict, remove only our remaining callback, if any.
    bit ti.catalog1HookActive,(iy+ti.hookflags4)
    jr nz,.release
    call .parserFree
    jr nz,.release
    call .catalogFree
    jr nz,.release
    bit ti.parserHookActive,(iy+ti.hookflags4)
    jr z,.activate
    bit ti.catalog2HookActive,(iy+ti.hookflags2)
    jp nz,yzPanel
.activate:
    ; Complete the guide (or later, the splash) before enabling ASM.
    call yzLoad
    call pxFirst
    ld hl,parser-1
    call ti.SetParserHook
    ld hl,catalogHook
    call ti.SetCatalog2Hook
    ; Keep the LCD powered. Only the activation transition is black.
    call pxBlackWait
    call lightApply
    call yzApply
    jp pxRestored
.exit:
    call ti.RunIndicOn
    ld a,ti.kClear
    jp ti.JForceCmd
.release:
    call helpDetach
    bit ti.catalog2HookActive,(iy+ti.hookflags2)
    jr z,.parser
    call .catalogFree
    call z,ti.ClrCatalog2Hook
.parser:
    bit ti.parserHookActive,(iy+ti.hookflags4)
    jr z,.exit
    call .parserFree
    call z,ti.ClrParserHook
    jr .exit
.parserFree:
    bit ti.parserHookActive,(iy+ti.hookflags4)
    ret z
    ld hl,(ti.parserHookPtr)
    ld de,parser-1
    call .compare
    ret z
    ld hl,(ti.parserHookPtr)
    ld de,yzExplicit-1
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

pxBlackWait:
    ld b,100
.loop:
    push bc
    call ti.Delay10ms
    pop bc
    djnz .loop
    ret
pxRestored:
    ; Match TI's cleared-RAM layout without changing RAM or history.
    call ti.ClrScrnFull
    call ti.DrawStatusBar
    xor a,a
    ld (ti.curRow),a
    ld a,7
    ld (ti.curCol),a
    ld hl,.model
    call ti.PutS
    ld a,1
    ld (ti.curRow),a
    ld a,8
    ld (ti.curCol),a
    ld hl,.version
    call ti.PutS
    ld a,7
    ld (ti.curRow),a
    ld a,7
    ld (ti.curCol),a
    ld hl,.message
    call ti.PutS
    ; Go home automatically or forward a new key immediately.
    ei
    call ti.GetCSC
    ld b,95
.wait:
    push bc
    call pxSync
    pop bc
    bit ti.kbdSCR,(iy+ti.kbdFlags)
    jr nz,.key
    djnz .wait
    jp control.exit
.key:
    call ti.RunIndicOn
    jp ti.JForceCmdNoChar
.model:
    db "TI-84 Plus CE",0
.version:
    db "Paradox 1.0",0
.message:
    db "ASM Restored",0

include 'catalog.asm'
include 'help.asm'
include 'ASMHOOK.asm'
include 'legacy.asm'
include 'asmcomp.asm'

include 'unpack.asm'
include 'display.asm'
include 'type.asm'
include 'pages.asm'
include 'transition.asm'
include 'settings.asm'
include 'prefs.asm'
include 'sprites.asm'
app_data
yzChoice: db 0
yzBits: db 12
yzSaved: db 12
yzSlot: db 0
yzSeq: db 0
yzRecord: db 'YZCF',2,0,4,0,0
yzLight: db 0
yzOldLight: db 0
yzLine: db 0
yzNext: db 0
