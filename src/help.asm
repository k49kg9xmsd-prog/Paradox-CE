; English CE catalog help editor. Let TI-OS own the input transaction,
; cursor, menus, original selection, ESC, PASTE and idle power handling.
; Only replace a freshly initialized help line, before its first cursor.
helpAttach:
    call helpDetach
    bit ti.cursorHookActive, (iy+ti.hookflags2)
    ret nz
    ld hl, helpNativeCursor
    call ti.SetCursorHook
    xor a, a
    ret

helpDetach:
    bit ti.cursorHookActive, (iy+ti.hookflags2)
    ret z
    ld hl, (ti.cursorHookPtr)
    ld de, helpNativeCursor
    or a, a
    sbc hl, de
    ret c
    ld de, helpCursorsEnd-helpNativeCursor
    sbc hl, de
    ret nc
    jp ti.ClrCursorHook

; Keep the current virtual page in the identity of our callback.
; No persistent variables and no GetCSC hook (Cesium uses that slot).
macro helpCursorEntry? address, page
address:
    db $83
    push af, bc
    ld c, page
    jr helpCursorEvent
end macro
helpCursorEntry helpNativeCursor, 0
helpCursorEntry helpRunCursor, CAT_RUN_ROW
helpCursorEntry helpCompileCursor, CAT_COMPILE_ROW
helpCursorEntry helpHeaderCursor, CAT_HEADER_ROW
helpCursorsEnd:
helpCursorEvent:
    push de, hl, ix, iy
    ld b, a
    ld a, (ti.cxCurApp)
    cp a, HELP_CONTEXT
    jr nz, .leave
    ld a, (ti.menuCurrentBackup)
    cp a, ti.mCatalog
    jr nz, .leave
    ld a, b
    cp a, HELP_CURSOR_DRAW
    call z, helpUpdate
    jr .return
.leave:
    call helpDetach
.return:
    pop iy, ix, hl, de, bc, af
    cp a, HELP_CURSOR_CLEAR
    ret nz
    ; Cursor off: B is the saved character under the cursor.
    ld a, b
    or a, a
    ret

helpUpdate:
    ld a, (ti.kbdKey)
    cp a, ti.kQuote
    jr z, .initial
    cp a, ti.kDown
    jr z, .down
    cp a, ti.kUp
    ret nz
    ld a, c
    or a, a
    jr z, .fromAug
    dec a
    cp a, CAT_ARCHIVE_ROW
    jr z, .native
    jr .select
.fromAug:
    ld hl, (helpIndex)
    ld a, h
    or a, a
    ret nz
    ld a, l
    cp a, CAT_ARCHIVE_ROW
    ret nz
    ; Match the ordinary page too, even when the catalog was scrolled.
    ld hl, (helpToken)
    ld a, h
    cp a, ti.t2ByteTok
    ret nz
    ld a, l
    cp a, ti.tArchive ; Archive
    ret nz
    ld a, CAT_HEADER_ROW
    jr .select
.down:
    ld a, c
    or a, a
    jr z, .fromArchive
    inc a
    cp a, CAT_PREFIX_COUNT
    jr z, .native
    jr .select
.fromArchive:
    ld hl, (helpIndex)
    ld a, h
    or a, a
    ret nz
    ld a, l
    cp a, CAT_AUGMENT_ROW
    ret nz
    ld hl, (helpToken)
    ld a, h
    or a, a
    ret nz
    ld a, l
    cp a, ti.tAug ; augment(
    ret nz
    ld a, CAT_RUN_ROW
    jr .select
.native:
    ld hl, helpNativeCursor
    jp ti.SetCursorHook
.initial:
    ld a, c
    or a, a
    ret nz
    ld hl, (ti.catalogCurrentBackup)
    call catalogRowOffset
    cp a, CAT_RUN_OFFSET
    ret c
    cp a, CAT_AFTER_HEADER
    ret nc
    rrca
.select:
    ld c, a
    ; Only touch an empty native editor containing its initial token.
    ld hl, (ti.editTail)
    ld de, (ti.editTop)
    or a, a
    sbc hl, de
    ld de, HELP_EDITOR_BYTES
    sbc hl, de
    ret nz
    ld hl, (ti.editBtm)
    ld de, (ti.editTail)
    sbc hl, de
    ret nz
    ld hl, (ti.editTop)
    ld a, (helpToken+1)
    or a, a
    jr z, .single
    cp a, (hl)
    ret nz
    inc hl
.single:
    ld a, (helpToken)
    cp a, (hl)
    ret nz
    inc hl
    ld de, (ti.editCursor)
    or a, a
    sbc hl, de
    ret nz
    ld a, c
    cp a, CAT_HEADER_ROW
    jr z, .header
    cp a, CAT_COMPILE_ROW
    jr z, .comp
    ld ix, helpRunCursor
    ld hl, .runText
    ld de, ti.t2ByteTok shl 8 or ti.tasm
    ld bc, (RUN_COLUMNS shl 8) or CAT_AUGMENT_ROW
    jr .replace
.comp:
    ld ix, helpCompileCursor
    ld hl, .compText
    ld de, ti.t2ByteTok shl 8 or ti.tasmComp
    ld bc, (COMPILE_COLUMNS shl 8) or CAT_AUGMENT_ROW
    jr .replace
.header:
    ld ix, helpHeaderCursor
    ld hl, .headerText
    ld de, CE_HEADER_TOKEN
    ld bc, (HEADER_COLUMNS shl 8) or CAT_ARCHIVE_ROW
.replace:
    ; The previous/next native rows for the two outer edges are
    ; Archive (5) and augment( (6). TI-OS keeps its own backup for ESC.
    ld a, c
    ld (helpIndex), a
    ld (helpArgs), hl
    ld hl, (ti.editTop)
    ld (hl), d
    inc hl
    ld (hl), e
    inc hl
    ld (ti.editCursor), hl
    ld.sis (helpToken and $ffff), de
    push bc, de, ix
    pop hl
    call ti.SetCursorHook
    pop de, bc
    push bc
    ld hl, HELP_TITLE_ROW
    ld.sis (ti.curRow and $ffff), hl
    push de
    ld hl, .blank
    call ti.PutS
    ld hl, HELP_TITLE_ROW
    ld.sis (ti.curRow and $ffff), hl
    pop de
    call ti.PutTokString
    pop bc
    push bc
    ld a, b
    cp a, HEADER_COLUMNS
    jr z, .noargs
    call helpClearBody
    ld hl, HELP_ARGS_ROW
    ld.sis (ti.curRow and $ffff), hl
    ld hl, (helpArgs)
    inc hl
    call ti.PutS
    jr .position
.noargs:
    ld hl, (ti.vRam+HELP_BOX_TOP*HELP_STRIDE+HELP_CENTER_X*HELP_PIXEL_BYTES)
    ld a, h
    or a, l
    jr z, .position
    call helpClearBody
    call helpDrawNoArguments
.position:
    pop bc
    ld h, b
    ld l, HELP_TITLE_ROW
    ld.sis (ti.curRow and $ffff), hl
    ret
.blank:
    repeat HEADER_COLUMNS
        db " "
    end repeat
    db 0
.runText:
    db 1, "(assemblyprgmname)", 0
.compText:
    db 1, "(prgmASM1,prgmASM2)", 0
.headerText:
    db 0
include 'catalog/help_body.asm'
