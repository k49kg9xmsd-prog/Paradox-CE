;----------------------------------------
;
; Paradox / Adapted from AsmHook2 - ASMHOOK.asm
; By RoccoLox Programs and Jacobly
; Copyright 2025 - 2026
;
;----------------------------------------

programCleanup:
    assert ~ti.LoadHLInd_s xor ti.JErrorNo and not $FF
    ld hl, ti.mpTmrCtrl + 1
    ld a, (hl)
    and a, l
    ld (hl), a
    ex (sp), hl
    ld (hl), ti.JErrorNo and $FF
    jr .restore
; Only a normal ASM return waits for ENTER. Use the physical key matrix,
; not GetKey, so another key is never consumed. Some games leave the
; keypad in single-scan mode. Refresh it until the released row is seen.
.good:
    push af
    ld hl, ti.mpKeyMode
    ld a, (hl)
    push af
.scan:
    ld a, (hl)
    and a, KEY_MODE_MASK
    cp a, ti.keyModeScan
    jr z, .read
    ld a, (hl)
    and a, $ff xor KEY_MODE_MASK
    or a, ti.keyModeScanOnce
    ld (hl), a
.wait:
    ld a, (hl)
    and a, KEY_MODE_MASK
    cp a, ti.keyModeScanOnce
    jr z, .wait
.read:
    ld a, (ti.kbdG6)
    and a, ti.kbdEnter
    jr nz, .scan
; The return path already disables interrupts before restoring SP.
; Start that critical section here so the pending key cannot change.
    di
    pop af
    ld (hl), a
; A scan code may already have been queued while the key was down.
; Discard only that ENTER, never a pending different key.
    ld hl, ti.kbdScanCode
    ld a, (hl)
    cp a, ti.skEnter
    jr nz, .done
    ld (hl), 0
    ld hl, ti.flags + ti.kbdFlags
    res ti.kbdSCR, (hl)
    res ti.kbdKeyPress, (hl)
.done:
    pop af
.restore:
    pop hl, hl
    res ti.numOP1, (hl)
    pop bc, hl
    ld de, (hl)
    ld (hl), bc
    pop hl
    di
    ld sp, hl
    pop hl
    ret
	.count := ($ - . + long - 1) / long
    db $83

parser:
    or a, a
    jp z, programStart
    cp a, PARSER_COMMAND_EVENT
    jr nz, .returnHandled
    ld a, b
    cp a, PARSER_ASM
    jr z, .asm
    cp a, PARSER_ASM_COMP  ; AsmComp(
    jp z, asmCompCommand
.returnHandled:
    cp a, a
    ret
.asm:
    call ti.ParsePrgmName
    call ti.CkEndLin
    jr z, .legal
    ld (ti.curPC), bc
    cp a, ti.tRParen
    call z, ti.CkEndLin
    jp nz, ti.ErrSyntax
.legal:
    call ti.ChkFindSym
; Keep the parsed position for 2:Goto, including an optional ')'.
    jp c, ti.ErrInvalid
    call programFromSymbol
    jp c, ti.ErrInvalid
.valid:
    ; An empty source may be compiled, but there is no entry point to run.
    jp z, ti.ErrInvalid
    push bc
    pop de
    ld bc, 0
    cp a, ti.tAsm84CePrgm
    jr nz, .prepare
; BC = original text length, DE = required execution space. Validate
; before allocating anything. No program variable is created or changed.
    push hl, de
    push de
    pop bc
    call hexMeasure
    pop bc, hl
    or a, a
    jr z, .prepare
; An implicit BASIC prgm call opens the source itself on 2:Goto.
; Stock stops on the second byte of its CE header. The editor then
; advances over the complete token. Explicit Asm( stays in the caller.
    ld hl, (ti.curPC)
    ld de, (ti.begPC)
    or a, a
    sbc hl, de
    jp nz, ti.ErrSyntax
    inc de
    ld (ti.curPC), de
    jp ti.ErrSyntax
.prepare:
    push bc
; InsertMem moves the RAM source up by the payload length. A source
; below userMem (e.g. in Archive) stays at its original address.
    push hl
    ld bc, ti.userMem
    or a, a
    sbc hl, bc
    pop hl
    jr c, .arc
    add hl, de
.arc:
    pop bc
; Preserve the upstream cleanup frame for both input formats.
    push hl
    ld hl, ti.LoadHLInd_s
    ex (sp), hl
    push hl
    ld hl, ti.DelMem
    ex (sp), hl
    push hl, bc, de
    ex de, hl
    call ti.ErrNotEnoughMem
    ex de, hl
    ld de, ti.userMem
    call ti.InsertMem
    pop bc
    ld (ti.asm_prgm_size), bc
    pop bc, hl
    push de
    ld a, b
    or a, c
    jr nz, .decode
    ld bc, (ti.asm_prgm_size)
    ldir
    jr .loaded
.decode:
; hexEmit consumes the exact bytes just checked by hexMeasure. As with
; LDIR it leaves BC=0 and DE at the end of the execution space.
    call hexEmit
.loaded:
    ld hl, -programCleanup.count * long
    add hl, sp
    ld sp, hl
    push hl
    ex de, hl
    lea hl, programCleanup + ix - parser
    ld c, programCleanup.count * long
    ldir
    ex de, hl
    ex (sp), hl
    ld de, ti.asm_prgm_size
    push de, bc, iy + ti.ParsFlag2
    ex de, hl
    ld hl, (programCleanup.count + 2) * long
    add hl, de
    push hl
    ex de, hl
    call ti.PushErrorHandler
    ld hl, CLEANUP_FRAME_WORDS * long + programCleanup.good - programCleanup
    add hl, sp
    push hl
    ld hl, ti.PopErrorHandler
    push hl
    jp ti.userMem

programStart:
    call ti.CurFetch
    ld e, a
    ld a, (ti.basic_prog + 1)
    cp a, '#'
    ld a, e
    jr z, .eol
    cp a, ti.tExtTok
    jr nz, .returnHandled
    repeat PROGRAM_SIZE_BYTES
        dec hl
    end repeat
    call programReadRecord
    jp nc, parser.valid
.returnHandled:
    cp a, a
    ret
.rewind:
    ld hl, (ti.begPC)
    ld (ti.curPC), hl
    cp a, a
    ret
.scan:
    call ti.Isa2ByteTok
    call z, ti.IncFetch
.next:
    call ti.IncFetch
.cont:
    cp a, ti.tString
    call z, ti.BufToNextBASICSeparator
    call ti.CkEndExp
    jr nz, .scan
    call ti.IncFetch
    jr c, .rewind
.eol:
    cp a, ti.tProg
    jr nz, .cont
    push hl
    dec hl
    ld (ti.curPC), hl
    call ti.ParsePrgmName
    call ti.ChkFindSym
    pop hl
.checkNext:
    jr c, .next
    call programFromSymbol
    jr c, .next
    jr z, .next
    cp a, ti.tAsm84CeCmp
    jr z, .ceProgram
; For direct hex input on the home screen, diagnose formatting
; before the implicit Asm( token is added. Keep the original command
; for Goto. Do not diagnose a later statement before earlier ones run.
    push hl
    ld hl, (ti.begPC)
    or a, a
    sbc hl, de
    pop hl
    jr nz, .ceProgram
    push de
    call hexMeasure
    pop de
    or a, a
    jp nz, ti.ErrSyntax
.ceProgram:
    push de
    ld hl, PROGRAM_MARKER_BYTES
    call ti.ErrNotEnoughMem
    ld hl, (ti.begPC)
    dec hl
    dec hl
    ld bc, (hl)
    inc bc
    inc bc
    ld a, c
    rra
    or a, b
    jp z, ti.ErrMemory
    ex (sp), hl
    push bc
    inc hl
    ex de, hl
    call ti.InsertMem
    pop bc, hl
    ld (hl), bc
    ex de, hl
    ld bc, ti.t2ByteTok or ti.tasm shl 8 or ti.tProg shl 16
    dec hl
    ld (hl), bc
    ld hl, (ti.endPC)
    inc hl
    inc hl
    ld (ti.endPC), hl
    scf
    jp .checkNext
