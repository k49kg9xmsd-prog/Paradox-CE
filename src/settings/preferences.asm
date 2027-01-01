; Read legacy four-switch records. Bit 4 marks the completed introduction.
; Layout is YZCF, version, generation, flags, optional brightness, checksum.
; Keep both AppVar names unchanged so existing settings remain discoverable.
prefsNameA: db ti.AppVarObj,'YUZUCFGA'
prefsNameB: db ti.AppVarObj,'YUZUCFGB'
PREFS_NAME_BYTES := prefsNameB-prefsNameA-1
assert $-prefsNameB = PREFS_NAME_BYTES+1
PREFS_DATA_BYTES := PROGRAM_SIZE_BYTES + GUIDE_MARKER_SIZE
PREFS_ARCHIVE_BYTES := ARCHIVE_HEADER_BYTES + PREFS_NAME_BYTES + PREFS_DATA_BYTES

; A=0 or 1. Return A=0 absent, 1 other, 2 valid RAM, 3 valid archive.
; For valid entries HL points to the generation. Read only after checking size.
prefsReadSlot:
    call prefsSelectName
    call ti.ChkFindSym
    jr nc,.found
    xor a,a
    ret
.found:
    ex de,hl
    ld a,b
    cp a,RAM_FIRST_BANK
    ld d,PREFS_IN_RAM
    jr nc,.size
    ld bc,ARCHIVE_HEADER_BYTES + PREFS_NAME_BYTES
    add hl,bc
    inc d
.size:
    ld a,(hl)
    cp a,PREFS_LEGACY_SIZE
    jr z,.oldFormat
    cp a,PREFS_SIZE
    jr nz,.bad
    ld a,PREFS_VERSION
    jr .sizeOK
.oldFormat:
    ld a,PREFS_LEGACY_VERSION
.sizeOK:
    ld (prefsRecordVersion),a
    inc hl
    ld a,(hl)
    or a,a
    jr nz,.bad
    inc hl
    ld bc,prefsSignature
    ld e,PREFS_SIGNATURE_LEN
.loop:
    ld a,(bc)
    cp a,(hl)
    jr nz,.bad
    inc hl
    inc bc
    dec e
    jr nz,.loop
    ld a,(prefsRecordVersion)
    cp a,(hl)
    jr nz,.bad
    inc hl
    ld a,(hl)
    inc hl
    ld e,(hl)
    xor a,e
    xor a,PREFS_CHECKSUM_SEED
    inc hl
    ld b,a
    ld a,(prefsRecordVersion)
    cp a,PREFS_VERSION
    ld a,b
    jr nz,.legacy
    xor a,(hl)
    inc hl
    cp a,(hl)
    jr nz,.bad
    dec hl
    jr .valid
.legacy:
    cp a,(hl)
    jr nz,.bad
.valid:
    dec hl
    dec hl
    ld a,e
    and a,$ff xor FLAGS_VALID_MASK
    jr nz,.bad
    ld a,d
    ret
.bad:
    ld a,PREFS_OTHER_FILE
    ret
prefsSignature: db PREFS_SIGNATURE

; The guide is a one-way event. Either committed slot can attest to it.
; Old switch and brightness bytes are checked for integrity only.
guideCompleted:
    xor a,a
    call .check
    ret nz
    ld a,1
.check:
    call prefsReadSlot
    cp a,PREFS_ARCHIVED
    jr nz,.absent
    inc hl
    bit BIT_GUIDE_SEEN,(hl)
    ret
.absent:
    xor a,a
    ret

; A constant v1 record keeps old builds readable without capturing any
; user choices. The four compatibility bits are always factory defaults.
GUIDE_GENERATION := 1
guideMarker:
    db PREFS_SIGNATURE,PREFS_LEGACY_VERSION,GUIDE_GENERATION,GUIDE_MARKER_FLAGS
    db GUIDE_GENERATION xor GUIDE_MARKER_FLAGS xor PREFS_CHECKSUM_SEED
GUIDE_MARKER_SIZE := $-guideMarker
assert GUIDE_MARKER_SIZE = PREFS_LEGACY_SIZE

; Prefer B as before. Never replace an existing RAM or archive variable.
guideCommit:
    ld hl,.error
    call ti.PushErrorHandler
    ld a,1
    call prefsReadSlot
    or a,a
    ld a,1
    jr z,.available
    xor a,a
    call prefsReadSlot
    or a,a
    jp nz,.conflict
.available:
    ld (prefsTargetSlot),a
    ld hl,PREFS_DATA_BYTES + VAT_MAX_BYTES
    call ti.ErrNotEnoughMem
    call ti.ArcChk
    ld hl,(ti.tempFreeArc)
    ld de,PREFS_ARCHIVE_BYTES
    or a,a
    sbc hl,de
    jp c,.fail
    ld a,(prefsTargetSlot)
    call prefsSelectName
    call ti.ChkFindSym
    jp nc,.conflict
    ld hl,GUIDE_MARKER_SIZE
    call ti.CreateAppVar
    inc de
    inc de
    ld hl,guideMarker
    ld bc,GUIDE_MARKER_SIZE
    ldir
    ; Only this interval owns an uncommitted RAM record. Earlier
    ; failures must never trigger cleanup of an existing user file.
    call ti.PopErrorHandler
    ld hl,.interrupted
    call ti.PushErrorHandler
    ld a,(prefsTargetSlot)
    call prefsSelectName
    call ti.Arc_Unarc
    call ti.PopErrorHandler
.interrupted:
    ; An OS error alone does not tell us whether the write committed.
    ; Read the target back on both exits, under a fresh error handler.
    ld hl,.error
    call ti.PushErrorHandler
    call prefsReadTarget
    cp a,PREFS_ARCHIVED
    jr z,.archived
    cp a,PREFS_IN_RAM
    jr nz,.fail
    call prefsMatchWrite
    jr nz,.fail
    ; Reacquire the VAT entry after a possible collection. DelVarArc
    ; needs the symbol pointers returned by ChkFindSym.
    ld a,(prefsTargetSlot)
    call prefsSelectName
    call ti.ChkFindSym
    jr c,.fail
    ld a,b
    cp a,RAM_FIRST_BANK
    jr c,.fail
    call ti.DelVarArc
    jr .fail
.archived:
    call prefsMatchWrite
    jr nz,.fail
    call ti.PopErrorHandler
    xor a,a
    ret
.conflict:
    call ti.PopErrorHandler
    ld a,PREFS_SAVE_CONFLICT
    or a,a
    ret
.fail:
    call ti.PopErrorHandler
.error:
    ld a,PREFS_SAVE_FAILED
    or a,a
    ret

; The reader already checked the signature, exact length and checksum.
prefsMatchWrite:
    ld a,(prefsRecordVersion)
    cp a,PREFS_LEGACY_VERSION
    ret nz
    ld a,(hl)
    cp a,GUIDE_GENERATION
    ret nz
    inc hl
    ld a,(hl)
    cp a,GUIDE_MARKER_FLAGS
    ret

prefsReadTarget:
    ld a,(prefsTargetSlot)
    jp prefsReadSlot

prefsSelectName:
    or a,a
    ld hl,prefsNameA
    jr z,.set
    ld hl,prefsNameB
.set:
    jp ti.Mov9ToOP1
