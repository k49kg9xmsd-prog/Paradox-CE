macro catalogSelectFirstLetter
    ld a, ti.skMath
    ld (ti.kbdScanCode), a
    set ti.kbdSCR, (iy+ti.kbdFlags)
end macro

; TI-84 Plus CE Catalog 2 events. No permanent RAM table. The cursor
; uses two bytes per entry, and can start three positions before abs(.
; We translate only the first nine rows. All positions at augment( and
; beyond stay unchanged, including the letter index for B through Z.
catalogHook:
    db $83
    ; Only the English catalog has a validated prefix and HELP layout.
    push af
    ld a,(ti.localLanguage)
    cp a,CATALOG_ENGLISH
    jr z,.english
    pop af
    or a,a
    ret
.english:
    pop af
    cp a, CAT_EVENT_ITEM
    jp z, .item
    cp a, CAT_EVENT_LETTER
    jr z, .letter
    cp a, CAT_EVENT_BEGIN
    jr z, .begin
    cp a, CAT_EVENT_TITLE
    jr z, .title
    cp a, CAT_EVENT_KEY
    jp z, catalogHandleKey
    or a, a
    ret
.begin:
    call catalogCheckPrefix
    jr nz, .returnBegin
    push de
    ld de, -CAT_ADDED_BYTES
    add hl, de
    pop de
.returnBegin:
    ld a, CAT_EVENT_BEGIN
    or a, a
    ret
.letter:
    ld a, e
    or a, d
    ld a, CAT_EVENT_LETTER
    ret nz
    push de, hl
    ld hl, (hl)
    call catalogCheckPrefix
    jr nz, .original
    pop de
    ld de, -CAT_ADDED_BYTES
    add hl, de
    pop de
    ld a, CAT_EVENT_LETTER
    cp a, a
    ret
.original:
    pop hl, de
    ld a, CAT_EVENT_LETTER
    or a, a
    ret
.title:
    ; CE 5.8 opens a secondary list with Catalog 2 active.
    ; Start at A using the catalog's own alphabet navigation.
    call catalogRowOffset
    or a, a
    jr z, .startA
    ; If another app owns the parser, HL was left at the original
    ; unshifted prefix. Still open the regular alphabetical catalog.
    call catalogLayout
    jr nz, .returnTitle
.startA:
    catalogSelectFirstLetter
.returnTitle:
    ld a, CAT_EVENT_TITLE
    or a, a
    ret
.item:
    ld a, b
    or a, c
    jr nz, .plain
    ld a, (ti.kbdKey)
    cp a, ti.kQuote
    jr nz, .plain
    call catalogRowOffset
    push af, bc, de, hl
    call helpAttach
    pop hl, de, bc
    jr nz, .busy
    pop af
    cp a, CAT_RUN_OFFSET
    jr c, .display
    cp a, CAT_AFTER_HEADER
    jr nc, .display
    ; TI-OS still has the help editor but removed the three keys
    ; from its separate help index. Use a native two-byte entry.
    ld hl, .proxy
    cp a, CAT_HEADER_OFFSET
    jr nz, .read
    ld hl, .auto
    jr .read
.busy:
    pop af
    cp a, CAT_HEADER_OFFSET
    jr nz, .display
    ld hl, .run
    jr .read
.plain:
    call catalogRowOffset
.display:
    cp a, CAT_HEADER_OFFSET
    jr z, .source
    jr nc, .normal
    cp a, CAT_RUN_OFFSET
    jr nc, .asm
    push de
    ld de, CAT_ADDED_BYTES
    add hl, de
    pop de
    jr .read
.asm:
    ld hl, .run
    jr z, .read
    ld hl, .compile
.read:
    ld d, (hl)
    inc hl
    ld e, (hl)
    dec hl
.normal:
    ld a, CAT_EVENT_ITEM
    cp a, a
    ret
.source:
    ; A program header is an editor action. Let the OS print the CE
    ; token name. Enter is handled by catalogHandleKey, not a legacy Z80 key.
    push bc, de, hl
    ld de, CE_HEADER_TOKEN
    call ti.PutTokString
    pop hl, de, bc
    ld a, CAT_EVENT_ITEM
    or a, a
    ret
.auto:
    db ti.kExtendEcho3, CAT_AUTO_ANSWER_KEY ; AUTO Answer
.proxy:
    db ti.kExtendEcho2, ti.kArchive
.run:
    db ti.kExtendEcho2, ti.kAsm
.compile:
    db ti.kExtendEcho2, ti.kAsmComp

include 'catalog/boundary.asm'

; Only the boundary key events need a catalog walk.
catalogHandleKey:
    ld a, b
    cp a, ti.kAlphaDown
    jr z, .down
    cp a, ti.kDown
    jr z, .down
    cp a, ti.kAlphaUp
    jr z, .up
    cp a, ti.kUp
    jr nz, .other
.up:
    push hl, de
    ld hl, (ti.catalogCurrent)
    call catalogRowOffset
    or a, a
    jr nz, .normal
    push bc, ix
    call catalogFindReferencePair
    pop ix, bc
    jr nz, .normal
    ld (ti.catalogCurrent), hl
    jr .normal
.down:
    push hl, de
    ld hl, (ti.catalogCurrent)
    ld a, (hl)
    or a, a
    jr nz, .normal
    inc hl
    ld a, (hl)
    cp a, ti.kQuest
    jr nz, .normal
    dec hl
    call catalogAtEnd
    jr nz, .normal
    catalogSelectFirstLetter
.normal:
    pop de, hl
    jp .pass
.other:
    ld a, b
    cp a, ti.kEnter
    jr z, .enter
    cp a, ti.kAlphaEnter
    jr nz, .pass
.enter:
    push hl
    ld hl, (ti.catalogCurrent)
    call catalogRowOffset
    pop hl
    cp a, CAT_HEADER_OFFSET
    jr nz, .pass
    ld a, (ti.cxCurApp)
    cp a, ti.cxPrgmEdit
    jr z, .editor
    cp a, ti.cxCmd
    jr nz, .cancel
.editor:
    bit ti.editOpen, (iy+ti.editFlags)
    jr z, .cancel
    ; Only edit a live input buffer with space for a full two-byte token.
    push hl, de
    ld hl, (ti.editTail)
    ld de, (ti.editCursor)
    or a, a
    sbc hl, de
    jr c, .noSpace
    ld de, PROGRAM_MARKER_BYTES+1
    sbc hl, de
.noSpace:
    pop de, hl
    jr c, .cancel
    push bc, de, hl
    ld de, CE_HEADER_TOKEN
    call ti.BufInsert
    ; Restore the cursor before the new token. A single native Right
    ; after closing the catalog updates both the line and cursor column.
    call ti.BufLeft
    ld a, ti.skRight
    ld (ti.kbdScanCode), a
    set ti.kbdSCR, (iy+ti.kbdFlags)
    pop hl, de, bc
    ld b, ti.kClear
.pass:
    ld a, CAT_EVENT_KEY
    or a, a
    ret
.cancel:
    ld a, CAT_EVENT_KEY
    cp a, a
    ret

; Locate the prefix relative to this row without memorizing any OS
; addresses. Return an even byte offset 0..16, or FF for ordinary rows.
catalogRowOffset:
    push bc, de, hl
    ld de, CAT_ADDED_BYTES
    add hl, de
    ld b, CAT_PREFIX_COUNT
    ld c, 0
.loop:
    ld a, (hl)
    cp a, ti.kExtendEcho
    jr nz, .next
    call catalogCheckPrefix
    jr z, .found
.next:
    repeat CAT_ENTRY_BYTES
        dec hl
    end repeat
    repeat CAT_ENTRY_BYTES
        inc c
    end repeat
    djnz .loop
    ld c, CAT_OTHER
.found:
    ld a, c
    pop hl, de, bc
    ret

; English CE catalog without the three commands. Do not duplicate them
; on a system whose catalog already has them.
catalogCheckPrefix:
    call catalogLayout
    ret nz
    push bc, de, hl
    ; A different application may have taken over parsing since
    ; activation. In that case omit all three Paradox commands.
    bit ti.parserHookActive, (iy+ti.hookflags4)
    jr nz, .checkOwner
    ld a, 1
    or a, a
    jr .done
.checkOwner:
    call control.parserFree
.done:
    pop hl, de, bc
    ret

catalogLayout:
    push bc, de, hl
    ld de, .rows
    ld b, .end-.rows
.loop:
    ld a, (de)
    cp a, (hl)
    jr nz, .done
    inc hl
    inc de
    djnz .loop
.done:
    pop hl, de, bc
    ret
include 'catalog/english_prefix.inc'
