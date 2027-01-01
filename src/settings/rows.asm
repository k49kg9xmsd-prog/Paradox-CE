; A = row index -> A = y, HL = y * 320
panelRowOffset:
    ld h,a
    ld l,PANEL_ROW_HEIGHT
    mlt hl
    ld a,l
    add a,PANEL_TOP
    ld h,a
    ld l,PANEL_WIDTH/4
    mlt hl
    add hl,hl
    add hl,hl
    ret

panelDrawRow:
    ld (panelDrawingRow),a
    call panelRowOffset
    ld de,(displayBackBuffer)
    add hl,de
    ld (panelRowAddress),hl
    ld a,(panelDrawingRow)
    ld b,a
    ld a,(panelSelectedRow)
    cp a,b
    jr nz,.plain
    ld de,(panelRowAddress)
    ld bc,assetRowHighlight
    call displayBlit
    ld a,236
    ld (textOverride),a
.plain:
    ld a,(panelDrawingRow)
    ld b,a
    add a,a
    add a,b
    ld hl,assetRowOffsets
    ld de,0
    ld e,a
    add hl,de
    ld bc,(hl)
    ld hl,assetPanelHeader
    add hl,bc
    push hl
    pop bc
    ld de,(panelRowAddress)
    call textDrawAt
    ld a,(panelDrawingRow)
    cp a,ROW_BRIGHTNESS
    call z,brightnessDraw
    xor a,a
    ld (textOverride),a
    ld a,(panelDrawingRow)
    cp a,ROW_BRIGHTNESS
    ret nc
    or a,a
    jr nz,.known
    ld a,(inversionKnown)
    or a,a
    ld bc,assetSwitchUnknown
    jr z,.draw
    xor a,a
.known:
    call panelSwitchMask
    ld a,(settingsFlags)
    and a,b
    ld bc,assetSwitch0
    jr z,.draw
    ld bc,assetSwitch1
.draw:
    ld hl,(panelRowAddress)
    ld de,PANEL_WIDTH*2+244
    add hl,de
    ex de,hl
    jp displayBlit
