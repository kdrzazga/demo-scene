.const NAME_ROW = 9
.const HP_ROW = 10
.const CHIP_ROW = 11
.const ZOMBIE_ROW = 13
.const CLASH_ROW = 14
.const TRAY_ROW = 15
.const ARROW_ROW = 17
.const INFO_ROW = 18
.const STORY_ROW = 20
.const STORY_ROWS = 4
.const FIGHT_PROMPT_ROW = 24
.const FOE_SLOT = 0
.const ZOMBIE_FACE = 4

slotTextColumn:
    .byte 0, 10, 20, 30
slotFaceColumn:
    .byte 1, 11, 21, 31

runEncounter:
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !shown+
    lda encounterKind
    cmp #ENCOUNTER_GUARD
    bne !shown+
    jsr autoGuardFight
    jmp !finished+
!shown:
    jsr runFightScreen
!finished:
    jsr finishFight
    jmp showMapScreen

autoGuardFight:
    jsr setupFight
    jsr planGuardSwords
    jsr planGuardClash
!action:
    jsr playAction
    lda fightOutcome
    beq !action-
    rts

runFightScreen:
    jsr showNewsBeforeFight
    jsr setupFight
    lda #0
    sta greyedBits
    jsr drawFightScreen
    lda fightIsGuard
    bne !plan+
    lda fightZombies
    beq !plan+
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !computerZombies+
    jsr humanPlaceZombies
    jmp !plan+
!computerZombies:
    jsr placeZombiesRandomly
!plan:
    jsr drawFighters
    jsr drawClashStatus
    lda humanSide
    cmp #SIDE_VAMPIRE
    beq !vampirePlans+
    jsr humanPlanHunters
    jsr showThinking
    lda fightIsGuard
    beq !vampireMind+
    jsr planGuardClash
    jmp !resolve+
!vampireMind:
    jsr planVampireClash
    jmp !resolve+
!vampirePlans:
    jsr humanPlanVampire
    jsr showThinking
    jsr planHunterClash
!resolve:
    jsr clearTray
!action:
    jsr playAction
    PlaySfx(SFX_HIT)
    jsr drawActionChips
    jsr drawFighters
    jsr narrateAction
    lda fightOutcome
    bne !over+
    jsr pressFire
    lda fightAction
    cmp #1
    bne !action-
    jmp !plan-
!over:
    lda fightOutcome
    cmp #OUTCOME_VAMPIRE_KILLED
    beq !doom+
    cmp #OUTCOME_GUARD_DESTROYED
    bne !quiet+
!doom:
    PlaySfx(SFX_DEATH)
!quiet:
    jsr pressFire
    jsr narrateOutcome
    jmp pressFire

showNewsBeforeFight:
    jsr refreshMap
    jmp showNews

pressFire:
    jsr clearFightPrompt
    Ink(YELLOW)
    Print("PRESS FIRE")
    jmp waitForFire

clearFightPrompt:
    Ink(WHITE)
    ldx #FIGHT_PROMPT_ROW
    ldy #1
    jsr clearRows
    At(0, FIGHT_PROMPT_ROW)
    rts

showThinking:
    jsr clearFightPrompt
    Ink(YELLOW)
    lda humanSide
    cmp #SIDE_VAMPIRE
    beq !hunters+
    lda fightIsGuard
    bne !zombie+
    Print("THE VAMPIRE PLANS HIS MOVES...")
    rts
!zombie:
    Print("THE ZOMBIE LURCHES...")
    rts
!hunters:
    Print("THE HUNTERS PLAN THEIR MOVES...")
    rts

drawFightScreen:
    jsr clearScreen
    jsr clearFaceArea
    lda #BLACK
    sta bitmapBackground
    lda #ZOMBIE_FACE
    ldx fightIsGuard
    bne !foe+
    lda #0
!foe:
    ldx slotFaceColumn
    jsr drawFace
    ldx #0
!hunter:
    stx fightUiHunter
    lda encounterHunters
    and combatantBit,x
    beq !next+
    txa
    clc
    adc #1
    pha
    lda slotFaceColumn + 1,x
    tax
    pla
    jsr drawFace
!next:
    ldx fightUiHunter
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    lda #FIGHT_SPLIT_ROW
    jmp setSplitLayout

drawFighters:
    Ink(WHITE)
    ldx #NAME_ROW
    ldy #2
    jsr clearRows
    ldx #ZOMBIE_ROW
    ldy #1
    jsr clearRows
    ldx slotTextColumn
    inx
    ldy #NAME_ROW
    jsr setCursor
    Ink(RED)
    lda fightIsGuard
    beq !vampireName+
    Ink(GREEN)
    lda #4
    jmp !foeName+
!vampireName:
    lda #VAMPIRE
!foeName:
    jsr printShortName
    ldx slotTextColumn
    inx
    ldy #HP_ROW
    jsr setCursor
    Ink(WHITE)
    Print("HP ")
    lda fightIsGuard
    beq !vampireHp+
    lda fightFoeHp
    jmp !foeHp+
!vampireHp:
    lda combatantHp + VAMPIRE
!foeHp:
    jsr printNumber
    lda fightZombies
    beq !noZombies+
    ldx slotTextColumn
    inx
    ldy #ZOMBIE_ROW
    jsr setCursor
    Ink(GREEN)
    Print("ZOMBIES ")
    lda fightZombies
    jsr printNumber
!noZombies:
    ldx #0
!hunter:
    stx fightUiHunter
    lda encounterHunters
    and combatantBit,x
    bne !inFight+
    jmp !next+
!inFight:
    jsr hunterNameInk
    ldx fightUiHunter
    lda slotTextColumn + 1,x
    tax
    inx
    ldy #NAME_ROW
    jsr setCursor
    lda fightUiHunter
    jsr printShortName
    lda #0
    sta textInverse
    ldx fightUiHunter
    lda fightPresent
    and combatantBit,x
    bne !stillHere+
    jsr greyHunterFace
!stillHere:
    ldx fightUiHunter
    lda slotTextColumn + 1,x
    tax
    inx
    ldy #HP_ROW
    jsr setCursor
    ldx fightUiHunter
    lda fightPresent
    and combatantBit,x
    bne !present+
    Ink(YELLOW)
    ldx fightUiHunter
    lda combatantHp,x
    bne !fled+
    Print("DEAD")
    jmp !next+
!fled:
    Print("GONE HP ")
    ldx fightUiHunter
    lda combatantHp,x
    jsr printNumber
    jmp !next+
!present:
    Ink(WHITE)
    Print("HP ")
    ldx fightUiHunter
    lda combatantHp,x
    jsr printNumber
    ldx fightUiHunter
    jsr zombieBlocking
    cmp #NONE
    beq !next+
    sta fightUiZombie
    ldx fightUiHunter
    lda slotTextColumn + 1,x
    tax
    inx
    ldy #ZOMBIE_ROW
    jsr setCursor
    Ink(GREEN)
    Print("ZOMBIE ")
    ldx fightUiZombie
    lda zombieHp,x
    jsr printNumber
!next:
    ldx fightUiHunter
    inx
    cpx #HUNTER_COUNT
    beq !done+
    jmp !hunter-
!done:
    rts

hunterNameInk:
    lda hunterInk,x
    sta textColor
    lda targetMarks
    and combatantBit,x
    beq !notMarked+
    lda #RED
    sta textColor
!notMarked:
    cpx targetCursor
    bne !done+
    lda targetChoosing
    beq !done+
    lda #1
    sta textInverse
!done:
    rts

greyHunterFace:
    ldx fightUiHunter
    lda greyedBits
    and combatantBit,x
    bne !done+
    lda greyedBits
    ora combatantBit,x
    sta greyedBits
    lda slotFaceColumn + 1,x
    tax
    jmp greyFace
!done:
    rts

drawClashStatus:
    Ink(WHITE)
    ldx #CLASH_ROW
    ldy #1
    jsr clearRows
    At(0, CLASH_ROW)
    Ink(YELLOW)
    Print("CLASH ")
    lda fightClash
    jsr printNumber
    Print(" OF ")
    lda fightMaxClashes
    jsr printNumber
    jsr isNight
    bcc !day+
    Ink(YELLOW)
    Print("  NIGHT")
    rts
!day:
    Ink(YELLOW)
    Print("  DAYLIGHT")
    rts

drawIcon:
    sta iconNumber
    jsr setCursor
    lda iconNumber
    asl
    asl
    clc
    adc #FIRST_ICON_CHAR
    sta iconChar
    ldx iconNumber
    lda iconSymbolColor,x
    sta textColor
    lda iconChar
    jsr printChar
    lda iconChar
    clc
    adc #1
    jsr printChar
    lda zpScreen
    clc
    adc #38
    sta zpScreen
    sta zpColor
    bcc !same+
    inc zpScreen + 1
    inc zpColor + 1
!same:
    lda iconChar
    clc
    adc #2
    jsr printChar
    lda iconChar
    clc
    adc #3
    jmp printChar

clearChipRows:
    Ink(WHITE)
    ldx #CHIP_ROW
    ldy #2
    jmp clearRows

drawSlotIcon:
    sta slotIcon
    lda slotTextColumn,x
    clc
    adc #1
    adc slotPositionColumn,y
    tax
    ldy #CHIP_ROW
    lda slotIcon
    jmp drawIcon

slotPositionColumn:
    .byte 0, 3, 6

drawActionChips:
    jsr clearChipRows
    lda #ICON_ZOMBIE
    ldx fightIsGuard
    bne !foeIcon+
    lda reportVampireChip
    clc
    adc #10
!foeIcon:
    ldx #FOE_SLOT
    ldy #1
    jsr drawSlotIcon
    ldx #0
!hunter:
    stx fightUiHunter
    lda reportActing
    and combatantBit,x
    beq !next+
    lda resultChip,x
    inx
    ldy #1
    jsr drawSlotIcon
!next:
    ldx fightUiHunter
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    rts

drawHunterPlan:
    ldx #0
!step:
    stx planDrawStep
    cpx planCount
    bcs !done+
    ldy planDrawHunter
    lda planOffset,y
    clc
    adc planDrawStep
    tay
    lda hunterPlan,y
    ldx planDrawHunter
    inx
    ldy planDrawStep
    jsr drawSlotIcon
    ldx planDrawStep
    inx
    bne !step-
!done:
    rts

drawVampirePlan:
    ldx #0
!step:
    stx planDrawStep
    cpx planCount
    bcs !done+
    lda vampirePlanChip,x
    clc
    adc #10
    ldx #FOE_SLOT
    ldy planDrawStep
    jsr drawSlotIcon
    ldx planDrawStep
    inx
    bne !step-
!done:
    rts

clearTray:
    Ink(WHITE)
    ldx #TRAY_ROW
    ldy #5
    jmp clearRows

buildHunterTray:
    sta trayCombatant
    lda #0
    sta trayCount
    sta trayScan
!chip:
    ldx trayCombatant
    lda trayScan
    jsr copiesLeft
    beq !skip+
    ldx trayCount
    lda trayScan
    sta trayChips,x
    inc trayCount
!skip:
    inc trayScan
    lda trayScan
    cmp #HUNTER_CHIP_KINDS
    bne !chip-
    rts

buildVampireTray:
    lda #VAMPIRE
    sta trayCombatant
    lda #0
    sta trayCount
    sta trayScan
!chip:
    ldx #VAMPIRE
    lda trayScan
    jsr playableCopies
    beq !skip+
    ldx trayCount
    lda trayScan
    sta trayChips,x
    inc trayCount
!skip:
    inc trayScan
    lda trayScan
    cmp #VAMPIRE_CHIP_KINDS
    bne !chip-
    rts

trayRemaining:
    tax
    lda trayChips,x
    sta trayRemainingChip
    lda trayCombatant
    cmp #VAMPIRE
    beq !vampire+
    tax
    lda trayRemainingChip
    jsr copiesLeft
    sta trayRemainingCount
    ldx trayCombatant
    lda planOffset,x
    tay
    ldx planCount
    beq !done+
!planned:
    lda hunterPlan,y
    cmp trayRemainingChip
    bne !other+
    dec trayRemainingCount
!other:
    iny
    dex
    bne !planned-
    jmp !done+
!vampire:
    ldx #VAMPIRE
    lda trayRemainingChip
    jsr playableCopies
    sta trayRemainingCount
    ldx planCount
    beq !done+
    dex
!plannedVampire:
    lda vampirePlanChip,x
    cmp trayRemainingChip
    bne !otherVampire+
    dec trayRemainingCount
!otherVampire:
    dex
    bpl !plannedVampire-
!done:
    lda trayRemainingCount
    rts

trayIconOf:
    lda trayChips,x
    ldy trayCombatant
    cpy #VAMPIRE
    bne !hunter+
    clc
    adc #10
!hunter:
    rts

drawTray:
    jsr clearTray
    lda #0
    sta trayScan
!entry:
    lda trayScan
    cmp trayCount
    bne !draw+
    jmp !arrow+
!draw:
    tax
    jsr trayIconOf
    pha
    lda trayScan
    asl
    asl
    tax
    ldy #TRAY_ROW
    pla
    jsr drawIcon
    lda trayScan
    asl
    asl
    clc
    adc #2
    tax
    ldy #TRAY_ROW + 1
    jsr setCursor
    lda trayScan
    jsr trayRemaining
    pha
    Ink(WHITE)
    pla
    pha
    bne !some+
    Ink(YELLOW)
!some:
    pla
    clc
    adc #$30
    jsr printChar
    inc trayScan
    jmp !entry-
!arrow:
    lda traySelection
    asl
    asl
    tax
    ldy #ARROW_ROW
    jsr setCursor
    Ink(YELLOW)
    lda #ARROW_CHAR
    jsr printChar
    lda #ARROW_CHAR
    jsr printChar
    ldx traySelection
    jsr trayIconOf
    sta trayInfoIcon
    jsr sayChip
    Say(": ")
    ldx trayInfoIcon
    lda chipDescriptionLo,x
    sta zpPointer
    lda chipDescriptionHi,x
    sta zpPointer + 1
    jsr sayString
    lda #YELLOW
    ldx #INFO_ROW
    ldy #2
    jmp showMessageAt

moveTraySelection:
    lda inputPressed
    and #INPUT_RIGHT
    beq !notRight+
    inc traySelection
    lda traySelection
    cmp trayCount
    bcc !moved+
    lda #0
    sta traySelection
!moved:
    PlaySfx(SFX_MOVE)
    sec
    rts
!notRight:
    lda inputPressed
    and #INPUT_LEFT
    beq !notLeft+
    dec traySelection
    bpl !moved-
    ldx trayCount
    dex
    stx traySelection
    sec
    rts
!notLeft:
    clc
    rts

humanPlanHunters:
    ldx #0
!hunter:
    stx planDrawHunter
    lda fightPresent
    and combatantBit,x
    bne !plans+
    jmp !nextHunter+
!plans:
    lda #0
    sta planCount
    sta traySelection
    lda planDrawHunter
    jsr buildHunterTray
!redraw:
    jsr clearChipRows
    jsr drawHunterPlan
    jsr drawTray
    jsr clearFightPrompt
    ldx planDrawHunter
    lda hunterInk,x
    sta textColor
    txa
    jsr printShortName
    Ink(WHITE)
    Print(": CHIP ")
    lda planCount
    clc
    adc #1
    jsr printNumber
    Print(" OF 3  FIRE=PICK DEL=UNDO")
!wait:
    jsr pollInput
    jsr moveTraySelection
    bcs !redraw-
    lda keyPressed
    cmp #KEY_DEL
    bne !notUndo+
    lda planCount
    beq !wait-
    dec planCount
    jmp !redraw-
!notUndo:
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    lda traySelection
    jsr trayRemaining
    beq !wait-
    ldx planDrawHunter
    lda planOffset,x
    clc
    adc planCount
    tay
    ldx traySelection
    lda trayChips,x
    sta hunterPlan,y
    inc planCount
    lda planCount
    cmp #ACTIONS_PER_CLASH
    beq *+5
    jmp !redraw-
    jsr clearChipRows
    jsr drawHunterPlan
!nextHunter:
    ldx planDrawHunter
    inx
    cpx #HUNTER_COUNT
    beq !done+
    jmp !hunter-
!done:
    jsr clearChipRows
    jmp waitForRelease

humanPlanVampire:
    lda #0
    sta planCount
    sta traySelection
!redraw:
    jsr buildVampireTray
    lda traySelection
    cmp trayCount
    bcc !inside+
    lda #0
    sta traySelection
!inside:
    jsr clearChipRows
    jsr drawVampirePlan
    jsr drawTray
    jsr clearFightPrompt
    Ink(RED)
    Print("ACTION ")
    lda planCount
    clc
    adc #1
    jsr printNumber
    Ink(WHITE)
    Print(" OF 3  FIRE=PICK DEL=UNDO")
!wait:
    jsr pollInput
    jsr moveTraySelection
    bcs !redraw-
    lda keyPressed
    cmp #KEY_DEL
    bne !notUndo+
    lda planCount
    beq !wait-
    dec planCount
    jmp !redraw-
!notUndo:
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    lda traySelection
    jsr trayRemaining
    beq !wait-
    ldx traySelection
    lda trayChips,x
    sta planChosenChip
    jsr waitForRelease
    lda planChosenChip
    jsr targetCount
    sta targetsNeeded
    beq !noTargets+
    jsr presentCount
    cmp targetsNeeded
    beq !everyone+
    jsr chooseTargets
    bcc *+5
    jmp !redraw-
    jmp !store+
!noTargets:
    lda #0
    sta targetMarks
    jmp !store+
!everyone:
    lda fightPresent
    sta targetMarks
!store:
    ldx planCount
    lda planChosenChip
    sta vampirePlanChip,x
    lda targetMarks
    sta vampirePlanTargets,x
    lda #0
    sta targetMarks
    inc planCount
    lda planCount
    cmp #ACTIONS_PER_CLASH
    beq *+5
    jmp !redraw-
    jsr drawFighters
    jsr clearChipRows
    jmp waitForRelease

firstPresentHunter:
    ldx #0
!next:
    lda fightPresent
    and combatantBit,x
    bne !found+
    inx
    cpx #HUNTER_COUNT
    bne !next-
!found:
    stx targetCursor
    rts

stepTargetCursor:
    ldy #HUNTER_COUNT
!next:
    lda targetCursor
    clc
    adc targetStep
    bpl !notNegative+
    lda #HUNTER_COUNT - 1
!notNegative:
    cmp #HUNTER_COUNT
    bcc !inside+
    lda #0
!inside:
    sta targetCursor
    tax
    lda fightPresent
    and combatantBit,x
    bne !done+
    dey
    bne !next-
!done:
    rts

chooseTargets:
    lda #0
    sta targetMarks
    lda #1
    sta targetChoosing
    jsr firstPresentHunter
!redraw:
    jsr drawFighters
    jsr clearFightPrompt
    Ink(WHITE)
    Print("MARK ")
    lda targetsNeeded
    jsr printNumber
    Print(" TARGET")
    lda targetsNeeded
    cmp #1
    beq !one+
    Print("S")
!one:
    Print(": FIRE=MARK DEL=BACK")
!wait:
    jsr pollInput
    lda inputPressed
    and #INPUT_RIGHT | INPUT_DOWN
    beq !notNext+
    lda #1
    sta targetStep
    jsr stepTargetCursor
    jmp !redraw-
!notNext:
    lda inputPressed
    and #INPUT_LEFT | INPUT_UP
    beq !notPrevious+
    lda #$ff
    sta targetStep
    jsr stepTargetCursor
    jmp !redraw-
!notPrevious:
    lda keyPressed
    cmp #KEY_DEL
    bne !notBack+
    lda #0
    sta targetMarks
    sta targetChoosing
    jsr drawFighters
    sec
    rts
!notBack:
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    ldx targetCursor
    lda targetMarks
    eor combatantBit,x
    sta targetMarks
    jsr countBits
    cmp targetsNeeded
    beq *+5
    jmp !redraw-
    lda #0
    sta targetChoosing
    jsr drawFighters
    jsr waitForRelease
    clc
    rts

humanPlaceZombies:
    lda #0
    sta zombiePlacing
    sta targetMarks
!zombie:
    lda zombiePlacing
    cmp fightZombies
    bcc *+5
    jmp !done+
    lda targetMarks
    cmp fightPresent
    bne *+5
    jmp !done+
    lda #1
    sta targetChoosing
    jsr firstFreeHunter
!redraw:
    jsr drawFighters
    jsr clearFightPrompt
    Ink(GREEN)
    Print("ZOMBIE ")
    lda zombiePlacing
    clc
    adc #1
    jsr printNumber
    Ink(WHITE)
    Print(" BLOCKS WHICH HUNTER? FIRE=CHOOSE")
!wait:
    jsr pollInput
    lda inputPressed
    and #INPUT_DIRECTIONS
    beq !notMove+
    lda #1
    sta targetStep
    lda inputPressed
    and #INPUT_LEFT | INPUT_UP
    beq !forward+
    lda #$ff
    sta targetStep
!forward:
    jsr stepTargetCursor
    ldx targetCursor
    lda targetMarks
    and combatantBit,x
    bne !forward-
    jmp !redraw-
!notMove:
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    ldx zombiePlacing
    lda targetCursor
    sta zombieBlocks,x
    tax
    lda targetMarks
    ora combatantBit,x
    sta targetMarks
    inc zombiePlacing
    jsr waitForRelease
    jmp !zombie-
!done:
    lda #0
    sta targetMarks
    sta targetChoosing
    rts

firstFreeHunter:
    ldx #0
!next:
    lda fightPresent
    and combatantBit,x
    beq !skip+
    lda targetMarks
    and combatantBit,x
    beq !found+
!skip:
    inx
    cpx #HUNTER_COUNT
    bne !next-
    ldx #0
!found:
    stx targetCursor
    rts

narrateAction:
    lda fightIsGuard
    beq !vampire+
    Say("THE ZOMBIE ATTACKS ")
    jsr sayTargets
    Say(".")
    jmp !hunters+
!vampire:
    lda reportVampireChip
    clc
    adc #10
    jsr sayChip
    lda reportTargets
    beq !noTargets+
    Say(" ON ")
    jsr sayTargets
!noTargets:
    Say(".")
!hunters:
    ldx #0
!hunter:
    stx narrateHunter
    lda reportActing
    and combatantBit,x
    bne !narrate+
    jmp !nextHunter+
!narrate:
    Say(" ")
    lda narrateHunter
    jsr sayShortName
    Say(": ")
    ldx narrateHunter
    lda resultChip,x
    jsr sayChip
    ldx narrateHunter
    lda resultVampireLoss,x
    beq !noHit+
    Say(" HITS ")
    ldx narrateHunter
    lda resultVampireLoss,x
    jsr sayNumber
!noHit:
    ldx narrateHunter
    lda resultZombie,x
    cmp #NONE
    beq !noZombie+
    Say(" ON A ZOMBIE")
!noZombie:
    ldx narrateHunter
    lda resultHunterLoss,x
    beq !noLoss+
    Say(", LOSES ")
    ldx narrateHunter
    lda resultHunterLoss,x
    jsr sayNumber
!noLoss:
    ldx narrateHunter
    lda resultScared,x
    beq !notScared+
    Say(", SCARED OFF")
    jmp !departed+
!notScared:
    lda resultFled,x
    beq !notFled+
    Say(", FLEES")
    jmp !departed+
!notFled:
    lda resultFleeBlocked,x
    beq !departed+
    Say(", CANNOT FLEE")
!departed:
    ldx narrateHunter
    lda resultKnockedOut,x
    beq !standing+
    Say(", FALLS")
!standing:
    ldx narrateHunter
    lda resultInfected,x
    beq !clean+
    Say(", INFECTED")
!clean:
    ldx narrateHunter
    lda resultBitten,x
    beq !unbitten+
    Say(", BITTEN")
!unbitten:
    Say(".")
!nextHunter:
    ldx narrateHunter
    inx
    cpx #HUNTER_COUNT
    beq !extras+
    jmp !hunter-
!extras:
    lda reportZombiesKilled
    beq !noKills+
    Say(" ")
    lda reportZombiesKilled
    jsr sayNumber
    Say(" ZOMBIE")
    lda reportZombiesKilled
    cmp #1
    beq !oneKill+
    Say("S")
!oneKill:
    Say(" DESTROYED.")
!noKills:
    lda reportHealing
    beq !noHealing+
    Say(" HE DRINKS AND HEALS 2.")
!noHealing:
    lda reportStaked
    beq !noStake+
    Say(" A STAKE THROUGH HIS HEART!")
!noStake:
    lda reportEscaped
    beq !show+
    Say(" HE ESCAPES!")
!show:
    lda #WHITE
    ldx #STORY_ROW
    ldy #STORY_ROWS
    jmp showMessageAt

sayTargets:
    lda #0
    sta sayListCount
    ldx #0
!next:
    stx narrateTarget
    lda reportTargets
    and combatantBit,x
    beq !skip+
    lda sayListCount
    beq !first+
    Say(" AND ")
!first:
    lda narrateTarget
    jsr sayShortName
    inc sayListCount
!skip:
    ldx narrateTarget
    inx
    cpx #HUNTER_COUNT
    bne !next-
    rts

narrateOutcome:
    ldx fightOutcome
    lda outcomeLo - 1,x
    sta zpPointer
    lda outcomeHi - 1,x
    sta zpPointer + 1
    jsr sayString
    lda #YELLOW
    ldx #STORY_ROW
    ldy #STORY_ROWS
    jmp showMessageAt

outcomeLo:
    .byte <outcomeKilled, <outcomeEscaped, <outcomeGone, <outcomeTime, <outcomeDestroyed, <outcomeStands
outcomeHi:
    .byte >outcomeKilled, >outcomeEscaped, >outcomeGone, >outcomeTime, >outcomeDestroyed, >outcomeStands
outcomeKilled:
    .text "THE VAMPIRE IS DESTROYED!"
    .byte $ff
outcomeEscaped:
    .text "THE VAMPIRE ESCAPES INTO THE DARK."
    .byte $ff
outcomeGone:
    .text "NO HUNTER IS LEFT IN THE FIGHT."
    .byte $ff
outcomeTime:
    .text "THE FIGHT IS OVER. THE VAMPIRE SLIPS AWAY."
    .byte $ff
outcomeDestroyed:
    .text "THE ZOMBIE IS DESTROYED."
    .byte $ff
outcomeStands:
    .text "THE ZOMBIE STILL STANDS."
    .byte $ff

fightUiHunter:
    .byte 0
fightUiZombie:
    .byte 0
greyedBits:
    .byte 0
iconNumber:
    .byte 0
iconChar:
    .byte 0
slotIcon:
    .byte 0
planDrawStep:
    .byte 0
planDrawHunter:
    .byte 0
planCount:
    .byte 0
planChosenChip:
    .byte 0
trayCombatant:
    .byte 0
trayCount:
    .byte 0
trayScan:
    .byte 0
traySelection:
    .byte 0
trayChips:
    .fill 10, 0
trayRemainingChip:
    .byte 0
trayRemainingCount:
    .byte 0
trayInfoIcon:
    .byte 0
targetsNeeded:
    .byte 0
targetMarks:
    .byte 0
targetCursor:
    .byte 0
targetChoosing:
    .byte 0
targetStep:
    .byte 0
zombiePlacing:
    .byte 0
narrateHunter:
    .byte 0
narrateTarget:
    .byte 0
