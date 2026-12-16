.const TITLE_RULES_ROW = 15
.const TITLE_SIDE_ROW = 17

runTitle:
    jsr clearScreen
    lda #BLACK
    sta bitmapBackground
    jsr drawPortraitRow
    lda #FIGHT_SPLIT_ROW
    jsr setSplitLayout
    At(13, 10)
    Ink(RED)
    Print("V A M P I R E")
    At(4, 12)
    Ink(YELLOW)
    Print("THREE HUNTERS. ONE VAMPIRE. 10 DAYS.")
    lda #0
    sta titleRow
    jsr drawTitleOptions
    jsr playIntroMusic
!redraw:
    jsr drawTitleOptions
!wait:
    jsr pollInput
    jsr random
    lda inputPressed
    and #INPUT_UP | INPUT_DOWN
    beq !notRow+
    PlaySfx(SFX_MOVE)
    lda titleRow
    eor #1
    sta titleRow
    jmp !redraw-
!notRow:
    lda inputPressed
    and #INPUT_LEFT | INPUT_RIGHT
    beq !notChange+
    PlaySfx(SFX_MOVE)
    lda titleRow
    bne !side+
    lda rules
    eor #1
    sta rules
    jmp !redraw-
!side:
    lda humanSide
    eor #1
    sta humanSide
    jmp !redraw-
!notChange:
    lda keyPressed
    cmp #KEY_1
    bne !notOne+
    lda #SIDE_HUNTERS
    sta humanSide
    jmp !redraw-
!notOne:
    cmp #KEY_2
    bne !notTwo+
    lda #SIDE_VAMPIRE
    sta humanSide
    jmp !redraw-
!notTwo:
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    PlaySfx(SFX_SELECT)
    jsr waitForRelease
    lda zpRandom
    ora zpRandom + 1
    bne !seeded+
    inc zpRandom
!seeded:
    rts

drawTitleOptions:
    Ink(WHITE)
    ldx #TITLE_RULES_ROW
    ldy #10
    jsr clearRows
    At(6, TITLE_RULES_ROW)
    jsr titleRowInk
    Print("RULES:    < ")
    lda rules
    bne !new+
    Print("CLASSIC")
    jmp !rulesDone+
!new:
    Print("NEW")
!rulesDone:
    Print(" >")
    At(6, TITLE_SIDE_ROW)
    lda titleRow
    eor #1
    jsr titleRowInkFor
    Print("PLAY AS:  < ")
    lda humanSide
    bne !vampire+
    Print("THE HUNTERS")
    jmp !sideDone+
!vampire:
    Print("THE VAMPIRE")
!sideDone:
    Print(" >")
    At(0, 20)
    Ink(YELLOW)
    lda rules
    bne !newText+
    Print("  VAMPIRE 45 HP. THE ORIGINAL RULES.")
    jmp !hint+
!newText:
    Print(" VAMPIRE 58 HP, SCARE CHIP, BITES BLEED,")
    At(0, 21)
    Print("   SLOW HEALING, THIEVES, SIGHT LIMITS.")
!hint:
    At(2, 23)
    Ink(YELLOW)
    Print("JOYSTICK PORT 2  UP/DOWN  LEFT/RIGHT")
    At(11, 24)
    Ink(YELLOW)
    Print("PRESS FIRE TO START")
    rts

titleRowInk:
    lda titleRow
titleRowInkFor:
    beq !selected+
    Ink(YELLOW)
    rts
!selected:
    Ink(WHITE)
    rts

playGame:
    jsr newGame
    jsr showMapScreen
!loop:
    ldx phase
    lda phaseHandlerLo,x
    sta phaseVector
    lda phaseHandlerHi,x
    sta phaseVector + 1
    jsr callPhase
    lda phase
    cmp #PHASE_OVER
    bne !loop-
    jmp gameOver

callPhase:
    jmp (phaseVector)

phaseHandlerLo:
    .byte <humanChooseLair, <vampirePhase, <movingPhase, <runEncounter, <fleeingPhase, <retreatingPhase, <gameOver
phaseHandlerHi:
    .byte >humanChooseLair, >vampirePhase, >movingPhase, >runEncounter, >fleeingPhase, >retreatingPhase, >gameOver

vampirePhase:
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !computer+
    jmp humanVampireTurn
!computer:
    jmp computerVampireTurn

movingPhase:
    lda humanSide
    cmp #SIDE_HUNTERS
    bne !computer+
    jmp humanHunterMoves
!computer:
    jmp computerHunterMoves

fleeingPhase:
    lda humanSide
    cmp #SIDE_HUNTERS
    bne !computer+
    jmp humanHunterFlight
!computer:
    jmp computerHunterFlight

retreatingPhase:
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !computer+
    jmp humanRetreat
!computer:
    jmp computerRetreat

gameOver:
    PlaySfx(SFX_DEATH)
    jsr showMapScreen
    jsr showNews
    jsr clearPrompt
    Ink(YELLOW)
    Print("GAME OVER - PRESS FIRE")
!wait:
    jsr pollInput
    lda keyPressed
    cmp #KEY_J
    bne !notJournal+
    jsr showJournal
    jsr clearPrompt
    Ink(YELLOW)
    Print("GAME OVER - PRESS FIRE")
    jmp !wait-
!notJournal:
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    jmp waitForRelease

titleRow:
    .byte 0
phaseVector:
    .word 0
