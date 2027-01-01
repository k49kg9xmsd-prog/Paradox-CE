; The same ordered prefix drives catalog highlighting and help navigation.
; The two native neighbors are labels in the checked catalog prefix.
CAT_EVENT_ITEM   := 1
CAT_EVENT_LETTER := 4
CAT_EVENT_BEGIN  := 5
CAT_EVENT_TITLE  := 7
CAT_EVENT_KEY    := 8

CAT_ENTRY_BYTES   := word
CAT_ARCHIVE_ROW   := (catalogLayout.archive - catalogLayout.rows) / CAT_ENTRY_BYTES
CAT_AUGMENT_ROW   := (catalogLayout.augment - catalogLayout.rows) / CAT_ENTRY_BYTES
CAT_RUN_ROW       := CAT_AUGMENT_ROW
CAT_COMPILE_ROW   := CAT_RUN_ROW + 1
CAT_HEADER_ROW    := CAT_COMPILE_ROW + 1
CAT_PREFIX_COUNT  := CAT_HEADER_ROW + 1
CAT_ADDED_BYTES   := (CAT_PREFIX_COUNT - CAT_AUGMENT_ROW) * CAT_ENTRY_BYTES
CAT_RUN_OFFSET    := CAT_RUN_ROW * CAT_ENTRY_BYTES
CAT_HEADER_OFFSET := CAT_HEADER_ROW * CAT_ENTRY_BYTES
CAT_AFTER_HEADER  := CAT_HEADER_OFFSET + 1
CAT_OTHER         := $ff
CE_HEADER_TOKEN   := ti.tExtTok shl 8 or ti.tAsm84CePrgm

; The offset-to-row conversion uses one right shift on an even byte offset.
assert CAT_ENTRY_BYTES = 2
assert CAT_ARCHIVE_ROW + 1 = CAT_AUGMENT_ROW
assert CAT_HEADER_OFFSET < CAT_OTHER
assert CAT_PREFIX_COUNT <= 255
