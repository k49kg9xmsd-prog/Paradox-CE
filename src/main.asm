;----------------------------------------
;
; Paradox / Adapted from AsmHook2 - main.asm
; By RoccoLox Programs and Jacobly
; Copyright 2025 - 2026
;
;----------------------------------------

include 'include/ez80.inc'
include 'include/tiformat.inc'
format ti archived executable protected program 'PARADOX'
include 'include/app.inc'
include 'include/ti84pceg.inc'
include 'version.inc'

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

include 'control.asm'
include 'notice.asm'

include 'program.inc'
include 'catalog/layout.inc'
include 'catalog/english_ce.inc'
include 'catalog/geometry.inc'
if defined PARADOX_UI
    include 'ui/status.asm'
end if
include 'catalog.asm'
include 'help.asm'
include 'program.asm'
include 'asmhook.asm'
include 'asmcomp.asm'

if defined PARADOX_UI
    include 'panel.asm'
end if

app_data
if defined PARADOX_UI
    panelSelectedRow:      db 0
    settingsFlags:         db 0
    settingsBrightness:    db 0
    panelDrawingRow:       db 0
    inversionKnown:        db 0
    prefsTargetSlot:       db 0
    prefsRecordVersion:    db 0
end if
