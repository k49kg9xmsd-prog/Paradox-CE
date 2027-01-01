; Shared CE program format. TI variable names contain a type and up to 8 bytes.
PROGRAM_NAME_MAX      := 8
PROGRAM_NAME_RECORD   := 1 + PROGRAM_NAME_MAX
PROGRAM_SIZE_BYTES    := word
PROGRAM_MARKER_BYTES  := 2
ARCHIVE_HEADER_BYTES  := 10  ; excludes the variable-length name
RAM_FIRST_BANK        := ti.ramStart shr 16
VAT_MAX_BYTES         := 7 + PROGRAM_NAME_MAX
COMPILE_OVERHEAD      := PROGRAM_SIZE_BYTES + PROGRAM_MARKER_BYTES + VAT_MAX_BYTES

; These parser event IDs have a different namespace from ti.tasm and ti.tasmComp.
PARSER_COMMAND_EVENT  := 2
PARSER_ASM            := $5D
PARSER_ASM_COMP       := $5E
KEY_MODE_MASK         := ti.keyModeScan
CLEANUP_FRAME_WORDS   := 11  ; upstream ADL stack layout

assert PROGRAM_NAME_RECORD = 3*long
assert PROGRAM_MARKER_BYTES = 2
