; LCD indexed pages. Save the OS palette and use only pixel shadows as scratch.
DISPLAY_PAGE_BYTES := ti.lcdWidth * ti.lcdHeight
DISPLAY_PAGE_B := ti.vRam + DISPLAY_PAGE_BYTES
PALETTE_BYTES := 256 * word
GRADIENT_BYTES := GRADIENT_COLORS * word
FOREGROUND_BYTES := FOREGROUND_COLORS * word
PANEL_COLOR_BYTES := PANEL_COLORS * word
assert GRADIENT_BYTES + FOREGROUND_BYTES + PANEL_COLOR_BYTES = PALETTE_BYTES
assert GRADIENT_BYTES <= 256
assert DISPLAY_PAGE_B + DISPLAY_PAGE_BYTES = ti.vRamEnd
; Indexed palette banks for the splash, guide navigation and logo.
PANEL_PALETTE := ti.mpLcdPalette + GRADIENT_BYTES + FOREGROUND_BYTES
NAV_PALETTE := PANEL_PALETTE + (8+4)*word
LOGO_PALETTE := ti.mpLcdPalette + PALETTE_BYTES - 4*word
SAVED_PALETTE := (ti.pixelShadow + 255) and $ffff00
ROW_COLORS := SAVED_PALETTE + PALETTE_BYTES
SPRITE_BUFFER := ROW_COLORS + ASSET_ROW_BYTES
; UI scratch below UI_STATE. Sprites and triangle tiles share a buffer.
; Scale and departure tables are mutually exclusive. Keep glyphs live.
SCALE_BUFFER := SPRITE_BUFFER + ASSET_SPRITE_BYTES
GLYPH_BUFFER := SCALE_BUFFER + ASSET_SCALE_BYTES
UI_STATE := (GLYPH_BUFFER + ASSET_GLYPH_BYTES + 255) and $ffff00
assert (ROW_COLORS and $ff) = 0  ; indexed by replacing L
assert GLYPH_BUFFER + ASSET_GLYPH_BYTES <= UI_STATE
assert ASSET_VERSION = PARADOX_VERSION

; Allocate the transient fields in one pass. No alignment is needed
; except at polygonSlope, where polygonStep replaces the low byte.
SLOPE_BYTES := 8*long
virtual at UI_STATE
; Triangle rasterizer and display
polygonSlope:              rb SLOPE_BYTES
polygonX:                  rb long+1  ; 16.8 edge plus a zero extension byte
polygonDx:                 rb long
polygonDy:                 rb long
polygonPos:                rb long
polygonRows:               rb 1
polygonIndex:              rb 1
displayBackBuffer:         rb long
splashFrame:               rb 1
gradientDelay:             rb 1
gradientPhase:             rb 1
panelRowAddress:           rb long
polygonCount:              rb 1
polygonMode:               rb 1
polygonY:                  rb long+1  ; 16.8 edge plus a zero extension byte

; Text rendering
textPosition:              rb long
textBase:                  rb long
textOverride:              rb 1
textShade:                 rb 1
glyphHeight:               rb 1
glyphWidth:                rb 1
glyphStride:               rb long
glyphPen:                  rb long

; Logo and guide
logoSize:                  rb 1
logoColor:                 rb 1
logoNextFrame:             rb long
logoFramesLeft:            rb 1
logoDelay:                 rb 1
guidePage:                 rb 1
guideReplay:               rb 1
slideDirection:            rb 1
slideSpan:                 rb long
slideStep:                 rb long
slideTotal:                rb long
slideOffset:               rb long

; Scale maps and slide animation
scaleWidth:                rb 1
scaleMapCursor:            rb long
scaleSourceRow:            rb long
scaleTargetRow:            rb long
scaleMap:                  rb long
scaleRowsLeft:             rb 1
scaleRefreshCounter:       rb 1
guideCompactMode:          rb 1
triangleSolid:             rb 1

; Warning and exit effects
warningRead:               rb 1
warningSeconds:            rb 1
warningCount:              rb 1
warningPhase:              rb 1
warningStep:               rb 1
alignRemaining:            rb 1
alignColor:                rb 1
disableFrame:              rb 1
warningLit:                rb 1

; Input and idle timer
idleArmed:                 rb 1
brightnessDirection:       rb 1
brightnessDelay:           rb 1
brightnessStepsLeft:       rb 1
brightnessStep:            rb 1
warningRelease:            rb 1
panelPreviousRow:          rb 1
panelHeldDirection:        rb 1
panelRepeatDelay:          rb 1
secondPending:             rb 1
idlePeriod:                rb 1
assert $ <= ti.cmdPixelShadow
end virtual
assert (polygonSlope and $ff) = 0  ; polygonStep replaces L
assert SAVED_PALETTE >= ti.pixelShadow
