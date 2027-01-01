; Tokenized TI-BASIC examples. Select one output at assembly time.
include 'include/ez80.inc'
include 'include/tiformat.inc'
include 'include/ti84pceg.inc'

if defined runorbit
    format ti program 'RUNORBIT'
    db ti.tDisp,ti.tString,"BEFORE",ti.tSpace,"ASM",ti.tString,ti.tEnter
    db ti.tPause,ti.tEnter
    db ti.tProg,"ORBIT",ti.tEnter
    db ti.tDisp,ti.tString,"BACK",ti.tSpace,"IN",ti.tSpace,"BASIC",ti.tString
else if defined compile
    format ti program 'PXCMP'
    db ti.t2ByteTok,ti.tasmComp,ti.tProg,"PXHEX",ti.tComma,ti.tProg,"PXSHOW",ti.tRParen
else
    format ti program 'PXHEX'
    db ti.tExtTok,ti.tAsm84CePrgm,ti.tEnter
    ; Clear the screen, move the cursor home, and display the letters A, S, M.
    db "CD140802CD280802",ti.tEnter
    db "3E41CDB80702",ti.tEnter
    db "3E53CDB80702",ti.tEnter
    db "3E4DCDB80702",ti.tEnter
    ; Wait for a key, clear the screen, and return to the home position.
    db "CD8C0D02CD140802C3280802"
end if
