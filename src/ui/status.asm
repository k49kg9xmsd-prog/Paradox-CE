; Native PutS uses a fixed-width grid. Center each label on the LCD,
; shifting its white-backed band by the remaining fraction of a cell.
; The CE large font leaves a two-pixel bearing at the left of each cell.
STATUS_INK_OFFSET := 1
STATUS_BODY_TOP := 35  ; First large-font row below the TI-OS status bar.
macro statusLine? row, label, finish
    local cells, column, shift, start, endPos
    cells := finish-label-1
    assert cells > 0 & cells < HELP_COLUMNS
    column := (HELP_COLUMNS-cells)/2
    shift := (ti.lcdWidth-cells*HELP_CELL_WIDTH)/2-column*HELP_CELL_WIDTH-STATUS_INK_OFFSET
    assert shift >= 0 & shift < HELP_CELL_WIDTH
    ld hl,(column shl 8) or row
    ld.sis (ti.curRow and $ffff),hl
    ld hl,label
    call ti.PutS
    if shift
        ; Move right, bottom-up. Both edges of each row are blank.
        start := ti.vRam+(STATUS_BODY_TOP+row*HELP_CELL_HEIGHT)*HELP_STRIDE
        endPos := start+HELP_CELL_HEIGHT*HELP_STRIDE-1
        assert endPos < ti.vRamEnd
        ld hl,endPos-shift*HELP_PIXEL_BYTES
        ld de,endPos
        ld bc,HELP_CELL_HEIGHT*HELP_STRIDE-shift*HELP_PIXEL_BYTES
        lddr
    end if
end macro

splashShowStatus:
    call ti.ClrScrnFull
    call ti.DrawStatusBar
    statusLine 0, .model, .modelEnd
    statusLine 1, .version, .versionEnd
    statusLine 7, .message, .end
    ld b,95
    jp noticeWait
.model:
    db "TI-84 Plus CE",0
.modelEnd:
.version:
    db "Paradox ",PARADOX_VERSION,0
.versionEnd:
.message:
    db "ASM Restored",0
.end:
purge statusLine
