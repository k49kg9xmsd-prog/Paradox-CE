; Included only in Paradox-UI. No settings, assets or guide storage in Paradox.
include 'ui/memory.inc'
include 'settings/constants.inc'
include 'ui/unpack.asm'
include 'ui/display.asm'
include 'ui/splash.asm'
include 'ui/triangle.asm'
include 'ui/text.asm'
include 'ui/logo.asm'
include 'ui/guide.asm'
include 'ui/slides.asm'
include 'ui/transition.asm'

include 'settings/panel.asm'
include 'settings/input.asm'
include 'settings/dialogs.asm'
include 'settings/apply.asm'
include 'settings/rows.asm'
include 'settings/brightness.asm'

; Only when Direct ASM is off, decline implicit program launches.
; Forward other requests to the unmodified handler with its own IX.
    db $83
explicitLaunchOnly:
    or a,a
    ret z
    ld ix,parser
    jp parser

include 'settings/preferences.asm'
include 'ui/sprites.asm'
