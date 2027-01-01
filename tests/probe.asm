; Standalone CE application smoke test. No libraries or persistent storage.
include 'include/ez80.inc'
include 'include/tiformat.inc'
format ti executable protected program 'YZPROBE'
include 'include/ti84pceg.inc'

    call ti.ClrScrn
    call ti.HomeUp
    ld hl, message
    call ti.PutS
    call ti.NewLine
    ld hl, prompt
    call ti.PutS
    call ti.GetKey
    call ti.ClrScrn
    jp ti.HomeUp
message:
    db "Paradox ASM probe OK",0
prompt:
    db "Press a key to return",0
