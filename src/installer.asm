;----------------------------------------
;
; Paradox / Adapted from AsmHook2 - installer.asm
; By RoccoLox Programs and Jacobly
; Copyright 2025 - 2026
;
;----------------------------------------

installApp:
    call .clearScreen
    call ti.RunIndicOff
    ld hl, installingStr
    call ti.PutS

    installerPorts.copy

    ; portSetup returns NZ on every unsupported configuration.
    call installer.portSetup
    ld hl, osInvalidStr
    jp nz, .printMessage
    call ti.PushOP1
    call ti.ArcChk
    app_create

    jr z, appInstalled
    push af
    call ti.PopOP1
    pop af
    ld hl, archiveSpaceMessage
    cp a, INSTALL_NO_ROOM
    jr z, .printMessage
    ld hl, invalidChainMessage
    cp a, INSTALL_BAD_CHAIN
    jr z, .printMessage
    ld hl, retryLengthMessage
    cp a, INSTALL_RETRY_LENGTH
    jr z, .printMessage
    ld hl, badLengthMessage
    cp a, INSTALL_BAD_LENGTH
    jr z, .printMessage
    ld hl, verifyFailedMessage
    cp a, INSTALL_VERIFY_FAILED
    jr z, .printMessage
    call .clearScreen
    ld hl, alreadyInstalledMessage
    call ti.PutS
    call ti.NewLine
    call ti.PutS
    call ti.GetKey
    jr .clearScreen

.printMessage:
    push hl
    call .clearScreen
    pop hl
    call ti.PutS
    call ti.GetKey

.clearScreen:
    call ti.ClrScrn
    jp ti.HomeUp

appInstalled:
    call ti.ClrScrn
    call ti.HomeUp
    ld hl, installedMessage
    call ti.PutS
    call ti.NewLine
    call ti.NewLine
    call ti.GetKey
    ld hl, deleteInstallerStr
    call ti.PutS
    ld a, 5
    ld (ti.curRow), a
    res ti.textInverse, (iy + ti.textFlags)
    call ti.PopOP1

.updateDisplay:
    ld hl, 72
    ld de, 241
    ld b, 137
    ld c, 154
    call ti.ClearRect
    ld hl, 6
    ld.sis (ti.curCol and $FFFF), hl
    ld hl, optionYes
    call ti.PutS
    ld hl, 16
    ld.sis (ti.curCol and $FFFF), hl
    ld a, (iy + ti.textFlags)
    ; The highlighted option is the selection. No starts highlighted.
    xor a, 1 shl ti.textInverse
    ld (iy + ti.textFlags), a
    ld hl, optionNo
    call ti.PutS

.getKey:
    call ti.GetCSC
    cp a, ti.skRight
    jr z, .updateDisplay
    cp a, ti.skLeft
    jr z, .updateDisplay
    cp a, ti.skClear
    jr z, .exit
    cp a, ti.skEnter
    jr nz, .getKey
    bit ti.textInverse, (iy + ti.textFlags)
    jr nz, .exit
    call ti.ChkFindSym
    call nc, ti.DelVarArc

.exit:
    res ti.textInverse, (iy + ti.textFlags)
    xor a, a
    call ti.ClrScrn
    jp ti.HomeUp

archiveSpaceMessage:
    db "No clear app space.       Check Archive and run     Garbage Collect.", 0
verifyFailedMessage:
    db "App verification failed.  Install stopped before    writing app length.", 0
invalidChainMessage:
    db "Invalid app list.         Installation stopped.", 0
badLengthMessage:
    db "App length invalid.       Stop. Restore a backup.", 0
retryLengthMessage:
    db "App length check failed.  Retry with this installer.", 0

installingStr:
    db "Installing app...", 0

osInvalidStr:
    db "Cannot use this boot code.", 0

installedMessage:
    db "Paradox app installed.    Open app to enable it.", 0

deleteInstallerStr:
    db "Delete PARADOX installer?", 0

alreadyInstalledMessage:
    db "Paradox already listed.", 0
    db "See the upgrade steps in  README before removal.", 0

optionYes:
    db " Yes ", 0

optionNo:
    db " No ", 0

relocate installerPorts, ti.saveSScreen
define installer
namespace installer
    include 'ports.asm'
end namespace
end relocate
