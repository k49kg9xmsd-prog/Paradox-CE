; Only finishing the activation guide can write a marker.
guideDrawBar:
    ld de,(displayBackBuffer)
    add hl,de
    ex de,hl
    ld bc,assetButton
    jp displayBlit

guideFirstRun:
    call guideCompleted
    jp nz,splashStart
    call displayInit
    xor a,a
    ld (guideReplay),a
    call guideShow
    ; The OS can open its garbage collector while archiving the marker.
    call displayRestore
    call ti.DrawStatusBar
    call guideCommit
    ret z
    call dialogSaveError
    jp displayRestore

aboutShow:
    xor a,a
    ld (guideCompactMode),a
    ld a,2
    call logoSetSize
    call displayClear
    ld bc,assetAbout
    call textDrawPage
    ld hl,ti.lcdWidth*215
    call guideDrawBar
    ld bc,assetAboutNavigation
    call textDrawPage
    call logoPresent
.wait:
    call dialogWaitKey
    cp a,ti.skClear
    jp z,panelRedrawAll
    cp a,ti.skEnter
    jr nz,.wait
    ld a,1
    ld (guideReplay),a
    call guideShow
    jr aboutShow
; Keep both 10-step maps available during forward and backward slides.
; The last shrink record is also the static compact logo.
SCALE_SHRINK := SCALE_BUFFER
SCALE_COMPACT := SCALE_SHRINK + ASSET_COMPACT_OFFSET
SCALE_GROW := SCALE_SHRINK + ASSET_GROW_OFFSET
guideShow:
    ld bc,assetSlideScales
    ld de,SCALE_BUFFER
    call unpackStream
    ld a,(guideReplay)
    ld (warningRead),a
    xor a,a
    ld (guidePage),a
    ld (slideDirection),a
.redraw:
    call displayClear
    ld hl,ti.lcdWidth*209
    call guideDrawBar
    ld a,2
    call logoSetSize
    ld a,(guidePage)
    cp a,1
    jr z,.desc
    cp a,2
    jr z,.warning
    or a,a
    jr nz,.last
    ld hl,ti.lcdWidth*100
    ld bc,assetWordmark
    call .art
    ld hl,ti.lcdWidth*144
    ld bc,assetTagline
    call .art
    ld bc,assetGuideStart
    call textDrawPage
    ld bc,assetPageDots0
    jr .dots
.desc:
    ld bc,assetGuideDescription
    call textDrawPage
    ld bc,assetGuideNavigation
    call textDrawPage
    ld bc,assetPageDots1
    jr .dots
.warning:
    ld bc,assetGuideWarning
    call textDrawPage
    ld a,(warningRead)
    or a,a
    ld bc,assetWarningNav0
    jr nz,.ready
    ld bc,assetWarningNav3
.ready:
    push bc
    ld hl,assetWarningMuted
    ld de,NAV_PALETTE
    ld bc,8
    ldir
    pop bc
    call textDrawPage
    ld bc,assetPageDots2
    jr .dots
.last:
    ld bc,assetGuideEnd
    call textDrawPage
    ld bc,assetGuideFinish
    call textDrawPage
    ld bc,assetPageDots3
.dots:
    ld hl,ti.lcdWidth*185
    call .art
    ld a,(guidePage)
    cp a,1
    jr z,.compact
    cp a,2
    jr z,.compact
    xor a,a
    jr .mode
.compact:
    ld a,1
.mode:
    ld (guideCompactMode),a
    ld a,(slideDirection)
    or a,a
    call nz,slideAnimate
    ld a,(guidePage)
    cp a,2
    jr nz,.normal
    call warningShow
    jr .input
.normal:
    call logoClearTile
    call guideDrawLogo
    call displayPresentFull
.wait:
    call dialogWaitKey
.input:
    cp a,ti.skEnter
    jr z,.forward
    cp a,ti.skClear
    jr nz,.arrow
    ld a,(guideReplay)
    or a,a
    ret nz
    jr .back
.arrow:
    cp a,ti.skLeft
    jr nz,.wait
.back:
    ld a,(guidePage)
    or a,a
    jr z,.wait
    dec a
    ld (guidePage),a
    ld a,2
    ld (slideDirection),a
    jp .redraw
.forward:
    ld a,(guidePage)
    cp a,3
    jp z,guideAnimateExit
    inc a
    ld (guidePage),a
    ld a,1
    ld (slideDirection),a
    jp .redraw
.art:
    ld de,(displayBackBuffer)
    add hl,de
    ex de,hl
    jp displayBlit
