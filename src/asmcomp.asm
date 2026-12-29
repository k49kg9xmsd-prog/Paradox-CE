; Two-pass AsmComp( compiler for CE hex.
; All compiler state lives on the stack. The App data area is only
; available while the App is open, never assume it in a parser callback.

macro stackName
    ld hl, (ti.OP1+6)
    push hl
    ld hl, (ti.OP1+3)
    push hl
    ld hl, (ti.OP1)
    push hl
end macro

; The OS has consumed AsmComp(. Use its program name parser for both
; operands and leave it at the end of the current BASIC statement.
asmCompCommand:
    ; TI-OS 5.3 leaves Goto at the parse position even on a
    ; semantic error. Never rewind to either program name.
    call ti.ParsePrgmName
    stackName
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
    stackName
    ld hl, 0
    add hl, sp
    ex de, hl
    ld hl,9 ; source name follows destination on the stack
    add hl,sp
    call compilePair
    ld hl,18
    add hl,sp
    ld sp,hl
    or a,a
    jr z,.done
    cp a,hexMissing
    jp z,ti.ErrInvalid
    cp a,hexHeader
    jp z,ti.ErrInvalid
    cp a,hexExists
    jp nz,ti.ErrSyntax
    ld a,ti.E_Duplicate
    jp ti.JError
.done:
    res ti.numOP1, (iy+ti.ParsFlag2)
    ld a, 1
    or a, a
    ret

hexMissing := 1
hexExists  := 2
hexHeader  := 3
hexEmpty   := 4
hexOdd     := 5
hexInvalid := 6

; Input HL,DE point to separate 9-byte OP1 records outside variable RAM.
; A=0 on success. Never replace an existing program, including a protected
; program or the source itself. Allocation is deferred until validation.
compilePair:
    push hl, de
    call hexSource
    or a, a
    jr nz, .fail
    ; 5.3 accepts a header alone or followed only by line breaks
    ; for compilation. This exception never applies to execution.
    ld de,0
.lines:
    ld a,b
    or a,c
    jr z,.measured
    ld a,(hl)
    cp a,ti.tEnter
    jr nz,.measure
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
    call nameAvailable
    pop de, hl
    jr c, .duplicate
    push hl, de
    ex de, hl
    ld de, 19  ; 2 marker + 2 length + at most 15 VAT bytes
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
    call hexSource
    pop de
    or a, a
    ret nz
    jp hexEmit
.duplicate:
    pop hl
    ld a, hexExists
    ret
.fail:
    pop de, hl
    ret

; Carry if a name is already used, archived or in RAM.
nameAvailable:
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
hexSource:
    call ti.Mov9ToOP1
    call ti.ChkFindSym
    ld a, hexMissing
    ret c
    ex de, hl
    ld a, b
    cp a, $d0
    jr nc, .ram
    ld a, 10
    add a, c
    ld bc, 0
    ld c, a
    add hl, bc
.ram:
    ld bc, 0
    ld c, (hl)
    inc hl
    ld b, (hl)
    inc hl
    ld a, b
    or a, a
    jr nz, .marker
    ld a, c
    cp a, 2
    jr c, .wrong
.marker:
    ld a, (hl)
    cp a, ti.tExtTok
    jr nz, .wrong
    inc hl
    ld a, (hl)
    cp a, ti.tAsm84CePrgm
    jr nz, .wrong
    inc hl
    dec bc
    dec bc
    xor a, a
    ret
.wrong:
    ld a, hexHeader
    ret

; Return a nibble (carry clear), EOF (carry and Z), or invalid (carry
; and NZ). Ignore only TI space and newline. Do not interpret other tokens.
hexDigit:
    ld a, b
    or a, c
    scf
    ret z
    ld a, (hl)
    inc hl
    dec bc
    cp a, ti.tEnter
    jr z, hexDigit
    cp a, ti.tSpace
    jr z, hexDigit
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
    ld a, hexInvalid
    or a, a
    scf
    ret

hexMeasure:
    ld de, 0
.next:
    call hexDigit
    jr c, .end
    inc de
    jr .next
.end:
    ret nz
    ld a, d
    or a, e
    ld a, hexEmpty
    ret z
    srl d
    rr e
    ld a, hexOdd
    ret c
    xor a, a
    ret

hexEmit:
    call hexDigit
    ret c
    rlca
    rlca
    rlca
    rlca
    push af
    call hexDigit
    jr c, .incomplete
    ld (de), a
    pop af
    ex de, hl
    or a, (hl)
    ld (hl), a
    inc hl
    ex de, hl
    jr hexEmit
.incomplete:
    pop af
    ld a, hexOdd
    ret
