; TI-BASIC single-statement launchers for the YZPROBE test.
include 'include/ez80.inc'
include 'include/tiformat.inc'
include 'include/ti84pceg.inc'
if defined explicit_asm
    format ti program 'YZASM'
    db ti.t2ByteTok, ti.tasm, ti.tProg, "YZPROBE", ti.tRParen
else
    format ti program 'YZCALL'
    db ti.tProg, "YZPROBE"
end if
