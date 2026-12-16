.const DIRECTION_RIGHT = 0
.const DIRECTION_LEFT = 1
.const DIRECTION_DOWN = 2
.const DIRECTION_UP = 3

.macro UsePrompt(routine) {
    lda #<routine
    sta promptVector
    lda #>routine
    sta promptVector + 1
}

callPrompt:
    jmp (promptVector)

selectCity:
    sta cursorCity
    jsr isDestination
    bne !started+
    jsr firstDestination
    sta cursorCity
!started:
    lda #NONE
    sta flashPhase
    jsr callPrompt
!loop:
    lda cursorCity
    jsr placeCursor
    lda frameCounter
    lsr
    lsr
    lsr
    lsr
    and #1
    cmp flashPhase
    beq !steady+
    sta flashPhase
    jsr flashCandidates
!steady:
    jsr pollInput
    lda inputPressed
    and #INPUT_FIRE
    bne !chosen+
    lda inputPressed
    and #INPUT_DIRECTIONS
    beq !keys+
    jsr moveCursor
    PlaySfx(SFX_MOVE)
    jsr callPrompt
    jmp !loop-
!keys:
    lda keyPressed
    cmp #NONE
    beq !loop-
    cmp #KEY_J
    bne !otherKey+
    jsr showJournal
    lda #NONE
    sta flashPhase
    jsr callPrompt
    jmp !loop-
!otherKey:
    sta selectedKey
    jsr leaveSelection
    lda selectedKey
    sec
    rts
!chosen:
    PlaySfx(SFX_SELECT)
    jsr leaveSelection
    lda cursorCity
    clc
    rts

leaveSelection:
    jsr colourCities
    ldx #CURSOR_SPRITE
    jsr hideSprite
    jmp waitForRelease

moveCursor:
    ldx #DIRECTION_UP
    lda inputPressed
    and #INPUT_UP
    bne !chosenDirection+
    ldx #DIRECTION_DOWN
    lda inputPressed
    and #INPUT_DOWN
    bne !chosenDirection+
    ldx #DIRECTION_LEFT
    lda inputPressed
    and #INPUT_LEFT
    bne !chosenDirection+
    ldx #DIRECTION_RIGHT
!chosenDirection:
    stx cursorDirection
    ldx cursorCity
    lda cityMapX,x
    sta cursorX
    lda cityMapY,x
    lsr
    sta cursorY
    lda #NONE
    sta cursorBest
    lda #$ff
    sta cursorBestScore
    sta cursorBestScore + 1
    lda #0
    sta cursorScan
!candidate:
    lda cursorScan
    cmp cursorCity
    bne *+5
    jmp !skip+
    jsr isDestination
    bne *+5
    jmp !skip+
    ldx cursorScan
    lda cityMapX,x
    sta candidateX
    lda cityMapY,x
    lsr
    sta candidateY
    lda cursorDirection
    cmp #DIRECTION_RIGHT
    beq !toRight+
    cmp #DIRECTION_LEFT
    beq !toLeft+
    cmp #DIRECTION_DOWN
    beq !toDown+
    lda cursorY
    sec
    sbc candidateY
    bne *+5
    jmp !skip+
    bcs *+5
    jmp !skip+
    sta cursorPrimary
    jmp !horizontalOffset+
!toDown:
    lda candidateY
    sec
    sbc cursorY
    beq !skip+
    bcc !skip+
    sta cursorPrimary
!horizontalOffset:
    lda candidateX
    sec
    sbc cursorX
    bcs !positiveX+
    eor #$ff
    adc #1
!positiveX:
    sta cursorSecondary
    jmp !score+
!toRight:
    lda candidateX
    sec
    sbc cursorX
    beq !skip+
    bcc !skip+
    sta cursorPrimary
    jmp !verticalOffset+
!toLeft:
    lda cursorX
    sec
    sbc candidateX
    beq !skip+
    bcc !skip+
    sta cursorPrimary
!verticalOffset:
    lda candidateY
    sec
    sbc cursorY
    bcs !positiveY+
    eor #$ff
    adc #1
!positiveY:
    sta cursorSecondary
!score:
    lda #0
    sta cursorScore + 1
    lda cursorSecondary
    asl
    rol cursorScore + 1
    clc
    adc cursorPrimary
    sta cursorScore
    bcc !compare+
    inc cursorScore + 1
!compare:
    lda cursorScore
    cmp cursorBestScore
    lda cursorScore + 1
    sbc cursorBestScore + 1
    bcs !skip+
    lda cursorScore
    sta cursorBestScore
    lda cursorScore + 1
    sta cursorBestScore + 1
    lda cursorScan
    sta cursorBest
!skip:
    inc cursorScan
    lda cursorScan
    cmp #CITY_COUNT
    beq !done+
    jmp !candidate-
!done:
    lda cursorBest
    cmp #NONE
    beq !stay+
    sta cursorCity
!stay:
    rts

printCursorCity:
    Ink(WHITE)
    lda cursorCity
    jmp printCityName

promptHunterMove:
    jsr clearPrompt
    ldx currentHunter
    lda hunterInk,x
    sta textColor
    txa
    jsr printHunterName
    Ink(WHITE)
    ldx currentHunter
    jsr isLured
    beq !free+
    Ink(YELLOW)
    Print(" TRAIL")
!free:
    Ink(WHITE)
    Print(" > ")
    jsr printCursorCity
    At(26, PROMPT_ROW)
    Ink(YELLOW)
    Print("FIRE=GO J=NEWS")
    rts

promptHunterFlight:
    jsr clearPrompt
    ldx currentHunter
    lda hunterInk,x
    sta textColor
    txa
    jsr printHunterName
    Ink(YELLOW)
    Print(" FLEES > ")
    jmp printCursorCity

humanHunterMoves:
    jsr refreshMap
    jsr showNews
    jsr moverBits
    sta humanMovers
    ldx #0
!hunter:
    stx currentHunter
    lda humanMovers
    and combatantBit,x
    beq !next+
    jsr destinationsFor
    UsePrompt(promptHunterMove)
!select:
    ldx currentHunter
    lda hunterCity,x
    jsr selectCity
    bcs !select-
    ldx currentHunter
    sta moveTarget,x
!next:
    ldx currentHunter
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    jmp submitMoves

humanHunterFlight:
    jsr refreshMap
    jsr showNews
    ldx #0
!hunter:
    stx currentHunter
    lda fleeingBits
    and combatantBit,x
    beq !next+
    jsr destinationsFor
    UsePrompt(promptHunterFlight)
!select:
    ldx currentHunter
    lda hunterCity,x
    jsr selectCity
    bcs !select-
    ldx currentHunter
    sta moveTarget,x
!next:
    ldx currentHunter
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    jmp submitFlight

promptLair:
    jsr clearPrompt
    Ink(RED)
    Print("CHOOSE YOUR LAIR > ")
    jmp printCursorCity

humanChooseLair:
    jsr refreshMap
    lda #<setLairs
    sta zpPointer
    lda #>setLairs
    sta zpPointer + 1
    jsr copyToDestinations
    UsePrompt(promptLair)
!select:
    lda #0
    jsr selectCity
    bcs !select-
    jsr settleInLair
    jmp refreshMap

promptRetreat:
    jsr clearPrompt
    Ink(RED)
    Print("SLIP AWAY TO > ")
    jmp printCursorCity

humanRetreat:
    jsr refreshMap
    jsr showNews
    jsr fillRetreatOptions
    jsr firstDestination
    cmp #CITY_COUNT
    bne !options+
    lda vampireCity
    jmp retreatTo
!options:
    UsePrompt(promptRetreat)
!select:
    lda vampireCity
    jsr selectCity
    bcs !select-
    jmp retreatTo

promptNight:
    jsr clearPrompt
    jsr printCursorCity
    At(13, PROMPT_ROW)
    jsr vampireCanFeed
    bcc !noFeed+
    Ink(YELLOW)
    Print("F:FEED ")
!noFeed:
    jsr canLeaveGuard
    bcc !noGuard+
    Ink(GREEN)
    Print("G:GUARD")
    lda actionLeavesGuard
    beq !guardOff+
    Print("+ ")
    jmp !noGuard+
!guardOff:
    Print("- ")
!noGuard:
    jsr anyPlotPossible
    bcc !noPlot+
    Ink(YELLOW)
    Print("P:PLOT")
!noPlot:
    rts

promptDay:
    jsr clearPrompt
    Ink(YELLOW)
    Print("DAYLIGHT. FIRE: SLEEP")
    jsr anyPlotPossible
    bcc !noPlot+
    Ink(YELLOW)
    Print("  P: PLOT")
!noPlot:
    rts

humanVampireTurn:
    jsr refreshMap
    jsr showNews
    lda #0
    sta actionFeeds
    sta actionLeavesGuard
    jsr isNight
    bcs !night+
!day:
    jsr promptDay
!dayWait:
    jsr pollInput
    lda inputPressed
    and #INPUT_FIRE
    bne !sleep+
    lda keyPressed
    cmp #KEY_J
    bne !dayPlot+
    jsr showJournal
    jmp !day-
!dayPlot:
    cmp #KEY_P
    bne !dayWait-
    jsr plotMenu
    jsr refreshMap
    jmp !day-
!sleep:
    jsr waitForRelease
    jmp playVampireTurn
!night:
    jsr pointToVampireMoves
    jsr copyToDestinations
    UsePrompt(promptNight)
    lda vampireCity
    sta nightCursor
!select:
    lda nightCursor
    jsr selectCity
    bcs !key+
    sta actionCity
    jmp playVampireTurn
!key:
    sta nightKey
    lda cursorCity
    sta nightCursor
    lda nightKey
    cmp #KEY_F
    bne !notFeed+
    jsr vampireCanFeed
    bcc !select-
    lda #1
    sta actionFeeds
    jmp playVampireTurn
!notFeed:
    cmp #KEY_G
    bne !notGuard+
    jsr canLeaveGuard
    bcc !select-
    lda actionLeavesGuard
    eor #1
    sta actionLeavesGuard
    jmp !select-
!notGuard:
    cmp #KEY_P
    bne !select-
    jsr plotMenu
    jsr refreshMap
    jsr pointToVampireMoves
    jsr copyToDestinations
    jmp !select-

anyPlotPossible:
    jsr collectPlotChoices
    lda plotChoiceCount
    cmp #1
    rts

collectPlotChoices:
    lda #0
    sta plotChoiceCount
    lda #PLOT_TRAIL
    sta plotScanKind
!kind:
    ldx #0
!hunter:
    stx plotScanVictim
    lda plotScanKind
    jsr canPlot
    bcc !next+
    lda plotScanKind
    cmp #PLOT_TRAIL
    bne !add+
    ldx plotScanVictim
    lda hunterCity,x
    sta setOrigin
    PointToCitySet(setLure, setOrigin)
    jsr countSetMembers
    beq !next+
!add:
    ldy plotChoiceCount
    lda plotScanKind
    sta plotChoiceKinds,y
    lda plotScanVictim
    sta plotChoiceVictims,y
    inc plotChoiceCount
!next:
    ldx plotScanVictim
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    inc plotScanKind
    lda plotScanKind
    cmp #PLOT_THIEF + 1
    bne !kind-
    rts

promptPlot:
    jsr clearPrompt
    Ink(YELLOW)
    ldx plotMenuIndex
    lda plotChoiceKinds,x
    tax
    lda plotNameLo - 1,x
    sta zpPointer
    lda plotNameHi - 1,x
    sta zpPointer + 1
    jsr printString
    Ink(WHITE)
    Print(" ON ")
    ldx plotMenuIndex
    lda plotChoiceVictims,x
    tax
    lda hunterInk,x
    sta textColor
    txa
    jsr printHunterName
    At(30, PROMPT_ROW)
    Ink(YELLOW)
    Print("DEL=BACK")
    rts

plotNameLo:
    .byte <plotNameTrail, <plotNameMayor, <plotNameThief
plotNameHi:
    .byte >plotNameTrail, >plotNameMayor, >plotNameThief
plotNameTrail:
    .text "FALSE TRAIL (1)"
    .byte $ff
plotNameMayor:
    .text "CORRUPT MAYOR (2)"
    .byte $ff
plotNameThief:
    .text "THIEF (FREE)"
    .byte $ff

promptLure:
    jsr clearPrompt
    Ink(YELLOW)
    Print("LURE HIM TO > ")
    jmp printCursorCity

plotMenu:
    jsr collectPlotChoices
    lda plotChoiceCount
    bne !choose+
    rts
!choose:
    lda #0
    sta plotMenuIndex
!draw:
    jsr promptPlot
!wait:
    jsr pollInput
    lda inputPressed
    and #INPUT_RIGHT | INPUT_DOWN
    beq !notNext+
    inc plotMenuIndex
    lda plotMenuIndex
    cmp plotChoiceCount
    bcc !draw-
    lda #0
    sta plotMenuIndex
    jmp !draw-
!notNext:
    lda inputPressed
    and #INPUT_LEFT | INPUT_UP
    beq !notPrevious+
    dec plotMenuIndex
    bpl !draw-
    ldx plotChoiceCount
    dex
    stx plotMenuIndex
    jmp !draw-
!notPrevious:
    lda keyPressed
    cmp #KEY_DEL
    bne !notBack+
    rts
!notBack:
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    jsr waitForRelease
    ldx plotMenuIndex
    lda plotChoiceKinds,x
    cmp #PLOT_TRAIL
    bne !start+
    lda plotChoiceVictims,x
    tax
    lda hunterCity,x
    sta setOrigin
    PointToCitySet(setLure, setOrigin)
    jsr copyToDestinations
    UsePrompt(promptLure)
!lure:
    lda #0
    jsr selectCity
    bcc !lureChosen+
    lda selectedKey
    cmp #KEY_DEL
    bne !lure-
    jmp !draw-
!lureChosen:
    tay
    jmp !startWithCity+
!start:
    ldy #NONE
!startWithCity:
    ldx plotMenuIndex
    lda plotChoiceVictims,x
    pha
    lda plotChoiceKinds,x
    tax
    pla
    sta plotVictimChosen
    txa
    ldx plotVictimChosen
    jmp startPlot

computerVampireTurn:
    jsr choosePlot
    cmp #PLOT_NONE
    beq !noPlot+
    jsr startPlot
!noPlot:
    jsr isNight
    bcc !day+
    jsr chooseNightAction
!day:
    jmp playVampireTurn

computerHunterMoves:
    jsr chooseMoves
    jmp submitMoves

computerHunterFlight:
    jsr chooseFlight
    jmp submitFlight

computerRetreat:
    jsr chooseRetreat
    jmp retreatTo

promptVector:
    .word 0
cursorCity:
    .byte 0
selectedKey:
    .byte 0
cursorDirection:
    .byte 0
cursorX:
    .byte 0
cursorY:
    .byte 0
cursorBest:
    .byte 0
cursorBestScore:
    .word 0
cursorScore:
    .word 0
cursorScan:
    .byte 0
candidateX:
    .byte 0
candidateY:
    .byte 0
cursorPrimary:
    .byte 0
cursorSecondary:
    .byte 0
currentHunter:
    .byte 0
humanMovers:
    .byte 0
nightCursor:
    .byte 0
nightKey:
    .byte 0
plotChoiceCount:
    .byte 0
plotChoiceKinds:
    .fill 9, 0
plotChoiceVictims:
    .fill 9, 0
plotScanKind:
    .byte 0
plotScanVictim:
    .byte 0
plotMenuIndex:
    .byte 0
plotVictimChosen:
    .byte 0
