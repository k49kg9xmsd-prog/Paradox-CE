; English CE catalog help editor. Let TI-OS own the input transaction,
; cursor, menus, original selection, ESC, PASTE and idle power handling.
; Only replace a freshly initialized help line, before its first cursor.
helpIndex := ti.curRowBackup-2
helpToken := helpIndex-2
helpArgs := helpToken-5
nativeHelp := $5b

helpAttach:
    call helpDetach
    bit ti.cursorHookActive,(iy+ti.hookflags2)
    ret nz
    ld hl,uiCursor
    call ti.SetCursorHook
    xor a,a
    ret
helpDetach:
    bit ti.cursorHookActive,(iy+ti.hookflags2)
    ret z
    ld hl,(ti.cursorHookPtr)
    ld de,uiCursor
    or a,a
    sbc hl,de
    ret c
    ld de,endCursors-uiCursor
    sbc hl,de
    ret nc
    jp ti.ClrCursorHook

; Keep the current virtual page in the identity of our callback.
; No persistent variables and no GetCSC hook (Cesium uses that slot).
macro cursorEntry? address, page
address:
    db $83
    push af,bc
    ld c,page
    jr cursorEvent
end macro
cursorEntry uiCursor,0
cursorEntry runCursor,6
cursorEntry compCursor,7
cursorEntry headerCursor,8
endCursors:
cursorEvent:
    push de,hl,ix,iy
    ld b,a
    ld a,(ti.cxCurApp)
    cp a,nativeHelp
    jr nz,.leave
    ld a,(ti.menuCurrentBackup)
    cp a,ti.mCatalog
    jr nz,.leave
    ld a,b
    cp a,$22
    call z,updateHelp
    jr .return
.leave:
    call helpDetach
.return:
    pop iy,ix,hl,de,bc,af
    cp a,$24
    ret nz
    ; Cursor off: B is the saved character under the cursor.
    ld a,b
    or a,a
    ret

updateHelp:
    ld a,(ti.kbdKey)
    cp a,ti.kQuote
    jr z,.initial
    cp a,ti.kDown
    jr z,.down
    cp a,ti.kUp
    ret nz
    ld a,c
    or a,a
    jr z,.fromAug
    dec a
    cp a,5
    jr z,.native
    jr .select
.fromAug:
    ld hl,(helpIndex)
    ld a,h
    or a,a
    ret nz
    ld a,l
    cp a,5
    ret nz
    ; Match the ordinary page too, even when the catalog was scrolled.
    ld hl,(helpToken)
    ld a,h
    cp a,ti.t2ByteTok
    ret nz
    ld a,l
    cp a,$68 ; Archive
    ret nz
    ld a,8
    jr .select
.down:
    ld a,c
    or a,a
    jr z,.fromArchive
    inc a
    cp a,9
    jr z,.native
    jr .select
.fromArchive:
    ld hl,(helpIndex)
    ld a,h
    or a,a
    ret nz
    ld a,l
    cp a,6
    ret nz
    ld hl,(helpToken)
    ld a,h
    or a,a
    ret nz
    ld a,l
    cp a,$14 ; augment(
    ret nz
    ld a,6
    jr .select
.native:
    ld hl,uiCursor
    jp ti.SetCursorHook
.initial:
    ld a,c
    or a,a
    ret nz
    ld hl,(ti.catalogCurrentBackup)
    call catIndex
    cp a,12
    ret c
    cp a,17
    ret nc
    rrca
.select:
    ld c,a
    ; Only touch an empty native editor containing its initial token.
    ld hl,(ti.editTail)
    ld de,(ti.editTop)
    or a,a
    sbc hl,de
    ld de,101
    sbc hl,de
    ret nz
    ld hl,(ti.editBtm)
    ld de,(ti.editTail)
    sbc hl,de
    ret nz
    ld hl,(ti.editTop)
    ld a,(helpToken+1)
    or a,a
    jr z,.single
    cp a,(hl)
    ret nz
    inc hl
.single:
    ld a,(helpToken)
    cp a,(hl)
    ret nz
    inc hl
    ld de,(ti.editCursor)
    or a,a
    sbc hl,de
    ret nz
    ld a,c
    cp a,8
    jr z,.header
    cp a,7
    jr z,.comp
    ld ix,runCursor
    ld hl,.runText
    ld de,ti.t2ByteTok shl 8 or ti.tasm
    ld bc,$0406
    jr .replace
.comp:
    ld ix,compCursor
    ld hl,.compText
    ld de,ti.t2ByteTok shl 8 or ti.tasmComp
    ld bc,$0806
    jr .replace
.header:
    ld ix,headerCursor
    ld hl,.headerText
    ld de,ceHeader
    ld bc,$0b05
.replace:
    ; The previous/next native rows for the two outer edges are
    ; Archive (5) and augment( (6). TI-OS keeps its own backup for ESC.
    ld a,c
    ld (helpIndex),a
    ld (helpArgs),hl
    ld hl,(ti.editTop)
    ld (hl),d
    inc hl
    ld (hl),e
    inc hl
    ld (ti.editCursor),hl
    ld.sis (helpToken and $ffff),de
    push bc,de,ix
    pop hl
    call ti.SetCursorHook
    pop de,bc
    push bc
    ld hl,1
    ld.sis (ti.curRow and $ffff),hl
    push de
    ld hl,.blank
    call ti.PutS
    ld hl,1
    ld.sis (ti.curRow and $ffff),hl
    pop de
    call ti.PutTokString
    pop bc
    push bc
    ld a,b
    cp a,11
    jr z,.noargs
    call blankBody
    ld hl,3
    ld.sis (ti.curRow and $ffff),hl
    ld hl,(helpArgs)
    inc hl
    call ti.PutS
    jr .position
.noargs:
    ld hl,(ti.vRam+112*640+160*2)
    ld a,h
    or a,l
    jr z,.position
    call blankBody
    call noArguments
.position:
    pop bc
    ld h,b
    ld l,1
    ld.sis (ti.curRow and $ffff),hl
    ret
.blank:
    db "           ",0
.runText:
    db 1,"(assemblyprgmname)",0
.compText:
    db 1,"(prgmASM1,prgmASM2)",0
.headerText:
    db 0
blankBody:
    ld hl,ti.vRam+80*640
    ld de,ti.vRam+80*640+1
    ld bc,110*640-1
    ld (hl),$ff
    ldir
    ret
; When scrolling up from augment( the OS has prepared Archive
; (one argument). Recreate the no-argument panel with the OS font.
macro blackLine? x,y,w
    ld hl,ti.vRam+y*640+x*2
    ld bc,w*2-1
    call blackRun
end macro
noArguments:
    ld hl,$0704
    ld.sis (ti.curRow and $ffff),hl
    ld hl,.one
    call ti.PutS
    ld hl,$0705
    ld.sis (ti.curRow and $ffff),hl
    ld hl,.two
    call ti.PutS
    ld hl,$0906
    ld.sis (ti.curRow and $ffff),hl
    ld hl,.three
    call ti.PutS
    ; The native panel is offset from the normal 12x20 grid.
    ld hl,ti.vRam+175*640-1
    ld de,ti.vRam+178*640-5
    ld bc,20*640
    lddr
    ld hl,ti.vRam+155*640-1
    ld de,ti.vRam+158*640+5
    ld bc,40*640
    lddr
    blackLine 63,112,195
    blackLine 62,113,197
    blackLine 61,184,199
    blackLine 62,185,197
    blackLine 63,186,195
    ld hl,ti.vRam+114*640+60*2
    ld b,70
.side:
    push bc,hl
    ld bc,3
    call blackRun
    pop hl
    ld de,199*2
    add hl,de
    push hl
    ld bc,3
    call blackRun
    pop hl,bc
    ld a,b
    cp a,70
    jr z,.next
    dec a
    jr z,.next
    xor a,a
    ld (de),a
    inc de
    ld (de),a
.next:
    ld de,640-199*2
    add hl,de
    djnz .side
    ret
.one:
    db "NO ARGUMENTS",0
.two:
    db "REQUIRED FOR",0
.three:
    db "THIS ITEM",0
blackRun:
    push hl
    pop de
    inc de
    ld (hl),0
    ldir
    ret
