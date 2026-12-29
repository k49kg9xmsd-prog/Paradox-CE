; TI-84 Plus CE Catalog 2 events. No permanent RAM table. The cursor
; uses two bytes per entry, and can start three positions before abs(.
; We translate only the first nine rows. All positions at augment( and
; beyond stay unchanged, including the letter index for B through Z.
catalogHook:
    db $83
    cp a,1
    jp z,.item
    cp a,4
    jr z,.letter
    cp a,5
    jr z,.begin
    cp a,7
    jr z,.title
    cp a,8
    jp z,catKey
    or a,a
    ret
.begin:
    call catPrefix
    jr nz,.return5
    push de
    ld de,-6
    add hl,de
    pop de
.return5:
    ld a,5
    or a,a
    ret
.letter:
    ld a,e
    or a,d
    ld a,4
    ret nz
    push de,hl
    ld hl,(hl)
    call catPrefix
    jr nz,.original
    pop de
    ld de,-6
    add hl,de
    pop de
    ld a,4
    cp a,a
    ret
.original:
    pop hl,de
    ld a,4
    or a,a
    ret
.title:
    ; CE 5.8 opens a secondary list with Catalog 2 active.
    ; Start at A using the catalog's own alphabet navigation.
    call catIndex
    or a,a
    jr z,.startA
    ; If another app owns the parser, HL was left at the original
    ; unshifted prefix. Still open the regular alphabetical catalog.
    call catLayout
    jr nz,.return7
.startA:
    ld a,ti.skMath
    ld (ti.kbdScanCode),a
    set ti.kbdSCR,(iy+ti.kbdFlags)
.return7:
    ld a,7
    or a,a
    ret
.item:
    call catIndex
    push af
    ld a,b
    or a,c
    jr nz,.plain
    ld a,(ti.kbdKey)
    cp a,ti.kQuote
    jr nz,.plain
    pop af
    push af,bc,de,hl
    call helpAttach
    pop hl,de,bc
    jr nz,.busy
    pop af
    cp a,12
    jr c,.display
    cp a,17
    jr nc,.display
    ; TI-OS still has the help editor but removed the three keys
    ; from its separate help index. Use a native two-byte entry.
    ld hl,.proxy
    cp a,16
    jr nz,.read
    ld hl,.auto
    jr .read
.busy:
    pop af
    cp a,16
    jr nz,.display
    ld hl,.run
    jr .read
.plain:
    pop af
.display:
    cp a,16
    jr z,.source
    jr nc,.normal
    cp a,12
    jr nc,.asm
    push de
    ld de,6
    add hl,de
    pop de
    jr .read
.asm:
    ld hl,.run
    jr z,.read
    ld hl,.compile
.read:
    ld d,(hl)
    inc hl
    ld e,(hl)
    dec hl
.normal:
    ld a,1
    cp a,a
    ret
.source:
    ; A program header is an editor action. Let the OS print the CE
    ; token name. Enter is handled by catKey, not a legacy Z80 key.
    push bc,de,hl
    ld de,ceHeader
    call ti.PutTokString
    pop hl,de,bc
    ld a,1
    or a,a
    ret
.auto:
    db ti.kExtendEcho3,$d6 ; AUTO Answer
.proxy:
    db ti.kExtendEcho2,ti.kArchive
.run:
    db ti.kExtendEcho2,ti.kAsm
.compile:
    db ti.kExtendEcho2,ti.kAsmComp

ceHeader := ti.tExtTok shl 8 or ti.tAsm84CePrgm

; Translate a single row step at either visible boundary. The extra
; CE list contains three-byte references. Only use the observed English
; 5.8.1 layout if its first two references point at the expected rows
; relative to the visible prefix. Never follow an unchecked reference.
extraToFirst := 121
extraToGet := 327
extraToSend := 629
absToQuest := 385*2
catKey:
    ld a,b
    cp a,ti.kAlphaDown
    jr z,.down
    cp a,ti.kDown
    jr z,.down
    cp a,ti.kAlphaUp
    jr z,.up
    cp a,ti.kUp
    jr nz,.other
.up:
    push hl,de
    ld hl,(ti.catalogCurrent)
    call catIndex
    or a,a
    jr nz,.normal
    ld de,-extraToFirst
    add hl,de
    push bc
    ld bc,extraToGet
    call .matches
    jr nz,.skip
    inc hl
    inc hl
    inc hl
    ld bc,extraToSend-3
    call .matches
    dec hl
    dec hl
    dec hl
.skip:
    pop bc
    jr nz,.normal
    ld (ti.catalogCurrent),hl
    jr .normal
.matches:
    push hl
    ld de,(hl)
    add hl,bc
    or a,a
    sbc hl,de
    pop hl
    ret
.down:
    push hl,de
    ld hl,(ti.catalogCurrent)
    ld a,(hl)
    or a,a
    jr nz,.normal
    inc hl
    ld a,(hl)
    cp a,ti.kQuest
    jr nz,.normal
    dec hl
    dec hl
    ld a,(hl)
    cp a,ti.kPi
    jr nz,.normal
    ; Validate the matching English prefix before returning to A.
    ld de,1-absToQuest
    add hl,de
    call catPrefix
    jr nz,.normal
    ld a,ti.skMath
    ld (ti.kbdScanCode),a
    set ti.kbdSCR,(iy+ti.kbdFlags)
.normal:
    pop de,hl
    jp .pass
.other:
    ld a,b
    cp a,ti.kEnter
    jr z,.enter
    cp a,ti.kAlphaEnter
    jr nz,.pass
.enter:
    push hl
    ld hl,(ti.catalogCurrent)
    call catIndex
    pop hl
    cp a,16
    jr nz,.pass
    ld a,(ti.cxCurApp)
    cp a,ti.cxPrgmEdit
    jr z,.editor
    cp a,ti.cxCmd
    jr nz,.cancel
.editor:
    bit ti.editOpen,(iy+ti.editFlags)
    jr z,.cancel
    ; Only edit a live input buffer with space for a full two-byte token.
    push hl,de
    ld hl,(ti.editTail)
    ld de,(ti.editCursor)
    or a,a
    sbc hl,de
    jr c,.noSpace
    ld de,3
    sbc hl,de
.noSpace:
    pop de,hl
    jr c,.cancel
    push bc,de,hl
    ld de,ceHeader
    call ti.BufInsert
    ; Restore the cursor before the new token. A single native Right
    ; after closing the catalog updates both the line and cursor column.
    call ti.BufLeft
    ld a,ti.skRight
    ld (ti.kbdScanCode),a
    set ti.kbdSCR,(iy+ti.kbdFlags)
    pop hl,de,bc
    ld b,ti.kClear
.pass:
    ld a,8
    or a,a
    ret
.cancel:
    ld a,8
    cp a,a
    ret

; Locate the prefix relative to this row without memorizing any OS
; addresses. Return an even byte offset 0..16, or FF for ordinary rows.
catIndex:
    push bc,de,hl
    ld de,6
    add hl,de
    ld b,9
    ld c,0
.loop:
    ld a,(hl)
    cp a,ti.kExtendEcho
    jr nz,.next
    call catPrefix
    jr z,.found
.next:
    dec hl
    dec hl
    inc c
    inc c
    djnz .loop
    ld c,$ff
.found:
    ld a,c
    pop hl,de,bc
    ret

; English CE catalog without the three commands. Do not duplicate them
; on a system whose catalog already has them.
catPrefix:
    call catLayout
    ret nz
    push bc,de,hl
    ; A different application may have taken over parsing since
    ; activation. In that case omit all three Paradox commands.
    bit ti.parserHookActive,(iy+ti.hookflags4)
    jr nz,.checkOwner
    ld a,1
    or a,a
    jr .done
.checkOwner:
    call control.parserFree
.done:
    pop hl,de,bc
    ret
catLayout:
    push bc,de,hl
    ld de,.rows
    ld b,.end-.rows
.loop:
    ld a,(de)
    cp a,(hl)
    jr nz,.done
    inc hl
    inc de
    djnz .loop
.done:
    pop hl,de,bc
    ret
.rows:
    db ti.kExtendEcho,ti.kAbs,ti.kExtendEcho,ti.kAnd
    db ti.kExtendEcho2,ti.kFAngle,$ff,ti.kANOVA
    db 0,ti.kAns,ti.kExtendEcho2,ti.kArchive
    db ti.kExtendEcho,ti.kAug
.end:
