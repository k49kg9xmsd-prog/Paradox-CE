; Page-relative text. Glyphs contain a bearing, dimensions, advance and
; four 2-bit coverage samples per byte. Transparent pixels keep the flow.
textDrawPage:
    ld de,(displayBackBuffer)

textDrawAt:
    push ix
    ld (textBase),de
    push bc
    pop ix
.line:
    ld a,(ix)
    or a,a
    jp z,.done
    ld b,a
    ld a,(textOverride)
    or a,a
    jr nz,.shade
    ld a,b
.shade:
    ld (textShade),a
    ld hl,(ix+1)
    ld de,(textBase)
    add hl,de
    ld (textPosition),hl
    lea ix,ix+4
.char:
    ld hl,0
    ld l,(ix)
    ld h,(ix+1)
    lea ix,ix+2
    ld a,h
    or a,l
    jr z,.line
    push ix
    ld de,GLYPH_BUFFER-1
    add hl,de
    push hl
    pop ix
    ld hl,0
    ld l,(ix)
    ld h,(ix+1)
    ld de,(textPosition)
    add hl,de
    ld (glyphPen),hl
    ld hl,0
    ld l,(ix+4)
    add hl,de
    ld (textPosition),hl
    ld a,(ix+2)
    ld (glyphWidth),a
    add a,a
    add a,a
    ld de,0
    ld e,a
    ld hl,ti.lcdWidth
    or a,a
    sbc hl,de
    ld (glyphStride),hl
    ld a,(ix+3)
    ld (glyphHeight),a
    ld de,(glyphPen)
    lea hl,ix+5
    ld a,(textShade)
    ld c,a
.row:
    ld a,(glyphWidth)
    ld b,a
.byte:
    ld a,(hl)
    inc hl
    or a,a
    jr z,.blank
    push hl
    repeat 4
        rlca
        rlca
        ld l,a
        and a,3
        jr z,$+4
        add a,c
        ld (de),a
        inc de
        ld a,l
    end repeat
    pop hl
    jr .step
.blank:
    inc de
    inc de
    inc de
    inc de
.step:
    djnz .byte
    push hl
    ld hl,(glyphStride)
    add hl,de
    ex de,hl
    ld hl,glyphHeight
    dec (hl)
    pop hl
    jr nz,.row
    pop ix
    jp .char
.done:
    pop ix
    ret
