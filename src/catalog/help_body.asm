helpClearBody:
    ld hl, HELP_BODY_START
    ld de, HELP_BODY_START+1
    ld bc, HELP_BODY_BYTES-1
    ld (hl), $ff
    ldir
    ret

; On a return from augment(, recreate the native no-argument panel.
macro helpBorderLine? y, inset
    ld hl, ti.vRam + (y)*HELP_STRIDE + (HELP_MARGIN + inset)*HELP_PIXEL_BYTES
    ld bc, (HELP_BOX_WIDTH - 2*(inset))*HELP_PIXEL_BYTES - 1
    call helpBlackRun
end macro

macro helpCenteredLine? line, text, address
    assert lengthof text <= HELP_COLUMNS
    ld hl, (((HELP_COLUMNS - lengthof text + 1) / 2) shl 8) or (HELP_TEXT_ROW + line)
    ld.sis (ti.curRow and $ffff), hl
    ld hl, address
    call ti.PutS
end macro

; Move bottom-up because the destination overlaps the source.
macro helpMoveLines? first, count, nudge
    local endAddress
    endAddress := ti.vRam + (HELP_TEXT_TOP + (first + count) * HELP_CELL_HEIGHT)*HELP_STRIDE
    ld hl, endAddress-1
    ld de, endAddress-1 + HELP_TEXT_SHIFT*HELP_STRIDE + (nudge)*HELP_PIXEL_BYTES
    ld bc, (count)*HELP_CELL_HEIGHT*HELP_STRIDE
    lddr
end macro

helpDrawNoArguments:
    helpCenteredLine 0, HELP_LINE_ONE, .one
    helpCenteredLine 1, HELP_LINE_TWO, .two
    helpCenteredLine 2, HELP_LINE_THREE, .three
    helpMoveLines 2, 1, HELP_LOWER_NUDGE
    helpMoveLines 0, 2, HELP_UPPER_NUDGE
    helpBorderLine HELP_BOX_TOP, 3
    helpBorderLine HELP_BOX_TOP+1, 2
    helpBorderLine HELP_BOX_BOTTOM-2, 1
    helpBorderLine HELP_BOX_BOTTOM-1, 2
    helpBorderLine HELP_BOX_BOTTOM, 3
    ld hl, ti.vRam+HELP_SIDE_TOP*HELP_STRIDE+HELP_MARGIN*HELP_PIXEL_BYTES
    ld b, HELP_SIDE_ROWS
; Draw both short sides inline. HL ends just beyond the right stroke.
.side:
    xor a, a
    repeat HELP_STROKE
        ld (hl), a
        inc hl
    end repeat
    ld de, HELP_SIDE_GAP - HELP_STROKE
    add hl, de
    repeat HELP_STROKE
        ld (hl), a
        inc hl
    end repeat
    ld a, b
    cp a, HELP_SIDE_ROWS
    jr z, .next
    dec a
    jr z, .next
    ; Add one shadow pixel without moving the row anchor.
    xor a, a
    ld (hl), a
    inc hl
    ld (hl), a
    dec hl
.next:
    ld de, HELP_STRIDE - HELP_SIDE_GAP - HELP_STROKE
    add hl, de
    djnz .side
    ret
.one:
    db HELP_LINE_ONE, 0
.two:
    db HELP_LINE_TWO, 0
.three:
    db HELP_LINE_THREE, 0

helpBlackRun:
    push hl
    pop de
    inc de
    ld (hl), 0
    ldir
    ret
