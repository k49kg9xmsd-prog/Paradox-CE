; Two-pass AsmComp( compiler for CE hex.
; All compiler state lives on the stack. The App data area is only
; available while the App is open, never assume it in a parser callback.

; Push in reverse order so SP points to the first byte of the record.
macro pushProgramName
    repeat PROGRAM_NAME_RECORD / long
        ld hl, (ti.OP1 + PROGRAM_NAME_RECORD - % * long)
        push hl
    end repeat
end macro

; The OS has consumed AsmComp(. Use its program name parser for both
; operands and leave it at the end of the current BASIC statement.
asmCompCommand:
    ; TI-OS 5.3 leaves Goto at the parse position even on a
    ; semantic error. Never rewind to either program name.
    call ti.ParsePrgmName
    pushProgramName
    call ti.CkEndLin
    jp z, ti.ErrArgument
    cp a, ti.tComma
    jp nz, ti.ErrSyntax
    ld (ti.curPC), bc
    call ti.ParsePrgmName
    call ti.CkEndLin
    jr z, .arguments
    ld (ti.curPC), bc
    cp a, ti.tRParen
    jp nz, ti.ErrSyntax
    call ti.CkEndLin
    jp nz, ti.ErrSyntax
.arguments:
    pushProgramName
    ld hl, 0
    add hl, sp
    ex de, hl
    ld hl, PROGRAM_NAME_RECORD  ; source name follows destination on the stack
    add hl, sp
    call compileHexProgram
    ld hl, 2 * PROGRAM_NAME_RECORD
    add hl, sp
    ld sp, hl
    or a, a
    jr z, .done
    cp a, HEX_MISSING
    jp z, ti.ErrInvalid
    cp a, HEX_WRONG_HEADER
    jp z, ti.ErrInvalid
    cp a, HEX_EXISTS
    jp nz, ti.ErrSyntax
    ld a, ti.E_Duplicate
    jp ti.JError
.done:
    res ti.numOP1, (iy+ti.ParsFlag2)
    ld a, 1
    or a, a
    ret

HEX_MISSING        := 1
HEX_EXISTS         := 2
HEX_WRONG_HEADER   := 3
HEX_EMPTY          := 4
HEX_ODD_LENGTH     := 5
HEX_INVALID        := 6

; Input HL,DE point to separate 9-byte OP1 records outside variable RAM.
; A=0 on success. Never replace an existing program, including a protected
; program or the source itself. Allocation is deferred until validation.
compileHexProgram:
    push hl, de
    call compilerFindSource
    or a, a
    jr nz, .fail
    ; 5.3 accepts a header alone or followed only by line breaks
    ; for compilation. This exception never applies to execution.
    ld de, 0
.lines:
    ld a, b
    or a, c
    jr z, .measured
    ld a, (hl)
    cp a, ti.tEnter
    jr nz, .measure
    inc hl
    dec bc
    jr .lines
.measure:
    call hexMeasure
    or a, a
    jr nz, .fail
.measured:
    pop hl
    push hl, de
    call compilerCheckDestination
    pop de, hl
    jr c, .duplicate
    push hl, de
    ex de, hl
    ld de, COMPILE_OVERHEAD
    add hl, de
    call ti.ErrNotEnoughMem
    pop de, hl
    push de
    call ti.Mov9ToOP1
    pop hl
    inc hl
    inc hl
    call ti.CreateProtProg
    inc de
    inc de
    ld a, ti.tExtTok
    ld (de), a
    inc de
    ld a, ti.tAsm84CeCmp
    ld (de), a
    inc de
    pop hl
    push de
    ; Creating a variable can relocate the original in RAM.
    call compilerFindSource
    pop de
    or a, a
    ret nz
    jp hexEmit
.duplicate:
    pop hl
    ld a, HEX_EXISTS
    ret
.fail:
    pop de, hl
    ret

; Carry if a name is already used, archived or in RAM.
compilerCheckDestination:
    push hl
    call ti.Mov9ToOP1
    call ti.ChkFindSym
    pop hl
    jr nc, .used
    call ti.Mov9ToOP1
    ld a, ti.ProtProgObj
    ld (ti.OP1), a
    call ti.ChkFindSym
    ccf
    ret
.used:
    scf
    ret

; HL -> source name. Returns HL=first text byte and BC=exact text length.
compilerFindSource:
    call ti.Mov9ToOP1
    call ti.ChkFindSym
    ld a, HEX_MISSING
    ret c
    call programFromSymbol
    jr c, .wrong
    cp a, ti.tAsm84CePrgm
    jr nz, .wrong
    xor a, a
    ret
.wrong:
    ld a, HEX_WRONG_HEADER
    ret

; Return a nibble (carry clear), EOF (carry and Z), or invalid (carry
; and NZ). Ignore only TI space and newline. Do not interpret other tokens.
hexReadDigit:
    ld a, b
    or a, c
    scf
    ret z
    ld a, (hl)
    inc hl
    dec bc
    cp a, ti.tEnter
    jr z, hexReadDigit
    cp a, ti.tSpace
    jr z, hexReadDigit
    cp a, ti.t0
    jr c, .bad
    cp a, ti.t9+1
    jr c, .number
    cp a, ti.tA
    jr c, .bad
    cp a, ti.tF+1
    jr nc, .bad
    sub a, ti.tA-10
    ret
.number:
    sub a, ti.t0
    ret
.bad:
    ld a, HEX_INVALID
    or a, a
    scf
    ret

hexMeasure:
    ld de, 0
.next:
    call hexReadDigit
    jr c, .end
    inc de
    jr .next
.end:
    ret nz
    ld a, d
    or a, e
    ld a, HEX_EMPTY
    ret z
    srl d
    rr e
    ld a, HEX_ODD_LENGTH
    ret c
    xor a, a
    ret

; hexReadDigit preserves DE. Combine both nibbles before touching the target.
hexEmit:
    call hexReadDigit
    ret c
    repeat 4
        rlca
    end repeat
    push de
    ld d, a
    call hexReadDigit
    jr c, .incomplete
    or a, d
    pop de
    ld (de), a
    inc de
    jr hexEmit
.incomplete:
    pop de
    ld a, HEX_ODD_LENGTH
    ret
