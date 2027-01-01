; The English CE supplemental list starts with Get and Send references.
; These are key identities, not addresses. Never follow a candidate pointer.
CATALOG_ENGLISH     := $09  ; English primary language ID on CE 5.8.1
CAT_MBL_GROUP       := $ff
CAT_AUTO_ANSWER_KEY := $d6
; Search budgets, not counts or positions. Keep all reads in the same bank.
CAT_SEARCH_PAGES    := 2
CAT_SEARCH_BYTES    := CAT_SEARCH_PAGES * 256 * CAT_ENTRY_BYTES
CAT_REFERENCE_LIMIT := 256
assert CAT_REFERENCE_LIMIT > 0 & CAT_REFERENCE_LIMIT <= 256
assert CAT_SEARCH_BYTES mod 256 = 0

; Native editor state and the observed initialized buffer extent.
HELP_CONTEXT        := $5b
HELP_CURSOR_DRAW    := $22
HELP_CURSOR_CLEAR   := $24
HELP_EDITOR_BYTES   := 101
helpIndex := ti.curRowBackup - word
helpToken := helpIndex - word
helpArgs  := helpToken - word - long

; Native text and editor metrics in pixels. The OS uses a full-color page.
HELP_CELL_WIDTH  := 12
HELP_CELL_HEIGHT := 20
HELP_TITLE_ROW   := 1
HELP_ARGS_ROW    := HELP_TITLE_ROW + 2
HELP_BODY_TOP    := (HELP_ARGS_ROW + 1) * HELP_CELL_HEIGHT
HELP_BODY_END    := ti.lcdHeight - 5 * HELP_CELL_HEIGHT / 2
HELP_BOX_TOP     := 112
HELP_BOX_BOTTOM  := 186
HELP_MARGIN      := 60
HELP_TEXT_SHIFT  := 3
HELP_TEXT_INSET     := 3
HELP_UPPER_NUDGE    := 3
HELP_LOWER_NUDGE    := -2
