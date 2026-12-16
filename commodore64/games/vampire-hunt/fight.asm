setupFight:
    lda #0
    ldx #fightStateEnd - fightStateStart - 1
!clear:
    sta fightStateStart,x
    dex
    bpl !clear-
    lda #NONE
    sta fightPreviousChip
    ldx #MAX_ZOMBIES - 1
!zombie:
    sta zombieBlocks,x
    dex
    bpl !zombie-
    lda #1
    sta fightClash
    sta fightAction
    lda encounterHunters
    sta fightPresent
    lda encounterKind
    cmp #ENCOUNTER_GUARD
    bne !vampire+
    lda #1
    sta fightIsGuard
    sta fightMaxClashes
    ldx encounterCity
    lda guardHp,x
    sta fightFoeHp
    jmp !night+
!vampire:
    lda #MAX_CLASHES
    sta fightMaxClashes
    lda zombieCount
    sta fightZombies
    tax
    beq !night+
    dex
!zombieHp:
    lda #ZOMBIE_MAX_HP
    sta zombieHp,x
    dex
    bpl !zombieHp-
!night:
    jsr isNight
    lda #0
    rol
    sta fightNight
    jsr pointMatrices
    ldx #0
!hunter:
    stx fightSetupHunter
    ldy #0
!chip:
    sty fightSetupChip
    ldx fightSetupHunter
    tya
    jsr chipCopiesOf
    pha
    lda fightSetupHunter
    asl
    asl
    adc fightSetupHunter
    asl
    adc fightSetupChip
    tax
    pla
    sta fightChipsLeft,x
    ldy fightSetupChip
    iny
    cpy #HUNTER_CHIP_KINDS
    bne !chip-
    ldx fightSetupHunter
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    ldx #VAMPIRE_CHIP_KINDS - 1
!vampireChip:
    lda vampireChipCopies,x
    sta fightChipsLeft + VAMPIRE * 10,x
    dex
    bpl !vampireChip-
    lda fightNight
    bne !fog+
    sta fightChipsLeft + VAMPIRE * 10 + CHIP_FOG
!fog:
    lda rules
    beq !noScare+
    lda scareFightsLeft
    bne !scare+
!noScare:
    lda #0
    sta fightChipsLeft + VAMPIRE * 10 + CHIP_SCARE
!scare:
    rts

pointMatrices:
    ldx rules
    lda matrixVampireLossLo,x
    sta zpMatrixVampireLoss
    lda matrixVampireLossHi,x
    sta zpMatrixVampireLoss + 1
    lda matrixHunterLossLo,x
    sta zpMatrixHunterLoss
    lda matrixHunterLossHi,x
    sta zpMatrixHunterLoss + 1
    lda matrixBlockedLo,x
    sta zpMatrixBlocked
    lda matrixBlockedHi,x
    sta zpMatrixBlocked + 1
    lda fightNight
    beq !done+
    ldx #4
!next:
    lda zpMatrixVampireLoss,x
    clc
    adc #200
    sta zpMatrixVampireLoss,x
    bcc !same+
    inc zpMatrixVampireLoss + 1,x
!same:
    dex
    dex
    bpl !next-
!done:
    rts

matrixVampireLossLo:
    .byte <matrixVampireLoss0, <matrixVampireLoss1
matrixVampireLossHi:
    .byte >matrixVampireLoss0, >matrixVampireLoss1
matrixHunterLossLo:
    .byte <matrixHunterLoss0, <matrixHunterLoss1
matrixHunterLossHi:
    .byte >matrixHunterLoss0, >matrixHunterLoss1
matrixBlockedLo:
    .byte <matrixEscapeBlocked0, <matrixEscapeBlocked1
matrixBlockedHi:
    .byte >matrixEscapeBlocked0, >matrixEscapeBlocked1

presentCount:
    lda fightPresent
    jmp countBits

chipSlot:
    sta chipSlotChip
    txa
    asl
    asl
    stx chipSlotCombatant
    adc chipSlotCombatant
    asl
    adc chipSlotChip
    tax
    rts

copiesLeft:
    jsr chipSlot
    lda fightChipsLeft,x
    rts

playableCopies:
    stx playableCombatant
    sta playableChip
    cmp #CHIP_SCARE
    bne !normal+
    cpx #VAMPIRE
    bne !normal+
    jsr presentCount
    cmp #2
    bcs !normal+
    lda #0
    rts
!normal:
    ldx playableCombatant
    lda playableChip
    jmp copiesLeft

targetCount:
    tax
    lda fightIsGuard
    beq !vampire+
    lda #1
    jmp !limit+
!vampire:
    lda vampireChipTargets,x
!limit:
    sta targetLimit
    jsr presentCount
    cmp targetLimit
    bcc !done+
    lda targetLimit
!done:
    rts

zombieBlocking:
    stx blockingHunter
    ldy #0
!next:
    cpy fightZombies
    beq !none+
    lda zombieBlocks,y
    cmp blockingHunter
    beq !found+
    iny
    bne !next-
!none:
    lda #NONE
    rts
!found:
    tya
    rts

isInterceptable:
    cmp #CHIP_HUNTER_DODGE
    beq !no+
    cmp #CHIP_HUNTER_ESCAPE
    beq !no+
    cmp #CHIP_PIKE
    beq !no+
    lda #1
    rts
!no:
    lda #0
    rts

zombieDamage:
    cmp #CHIP_CRUCIFIX
    bne !notCrucifix+
    lda #0
    rts
!notCrucifix:
    cmp #CHIP_KNIFE
    bne !heavy+
    lda #1
    rts
!heavy:
    lda #ZOMBIE_MAX_HP
    rts

actionsLeft:
    lda fightMaxClashes
    sec
    sbc fightClash
    sta actionsLeftClashes
    asl
    adc actionsLeftClashes
    clc
    adc #ACTIONS_PER_CLASH + 1
    sec
    sbc fightAction
    rts

presentTargets:
    sta targetsChip
    lda targetsPlanned
    and fightPresent
    sta targetsResult
    lda targetsChip
    jsr targetCount
    sta targetsWanted
    lda #0
    sta targetsScan
!fill:
    lda targetsResult
    jsr countBits
    cmp targetsWanted
    bcs !done+
    ldx targetsScan
    lda fightPresent
    and combatantBit,x
    beq !skip+
    lda targetsResult
    ora combatantBit,x
    sta targetsResult
!skip:
    inc targetsScan
    lda targetsScan
    cmp #HUNTER_COUNT
    bne !fill-
!done:
    lda targetsResult
    rts

playAction:
    ldx fightAction
    dex
    stx actionIndex
    lda vampirePlanTargets,x
    sta targetsPlanned
    lda vampirePlanChip,x
    sta reportVampireChip
    jsr presentTargets
    sta reportTargets
    lda #0
    sta reportVampireLoss
    sta reportHealing
    sta reportStaked
    sta reportEscaped
    sta reportEscapeBlockers
    sta reportZombiesKilled
    sta reportScareWorks
    lda reportVampireChip
    cmp #CHIP_SCARE
    bne !noScare+
    lda fightIsGuard
    bne !noScare+
    jsr presentCount
    cmp #2
    bcc !noScare+
    lda #1
    sta reportScareWorks
!noScare:
    lda fightPresent
    sta reportActing
    ldx #0
!hunter:
    stx resolveHunterIndex
    lda #NONE
    sta resultChip,x
    lda reportActing
    and combatantBit,x
    beq !nextHunter+
    lda planOffset,x
    clc
    adc actionIndex
    tay
    lda hunterPlan,y
    sta resultChip,x
    lda fightIsGuard
    beq !vampireRules+
    jsr resolveAgainstGuard
    jmp !nextHunter+
!vampireRules:
    jsr resolveHunter
!nextHunter:
    ldx resolveHunterIndex
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    lda fightIsGuard
    bne !losses+
    jsr strikeZombies
!losses:
    jsr applyLosses
    jsr applyDepartures
    jsr spendChips
    lda reportVampireChip
    sta fightPreviousChip
    jsr findOutcome
    sta fightOutcome
    inc fightAction
    lda fightOutcome
    bne !done+
    lda fightAction
    cmp #ACTIONS_PER_CLASH + 1
    bne !done+
    inc fightClash
    lda #1
    sta fightAction
!done:
    rts

planOffset:
    .byte 0, 3, 6

clearResult:
    lda #0
    sta resultVampireLoss,x
    sta resultHunterLoss,x
    sta resultFled,x
    sta resultScared,x
    sta resultFleeBlocked,x
    sta resultKnockedOut,x
    sta resultInfected,x
    sta resultBitten,x
    sta resultStaked,x
    sta resultTargeted,x
    lda #NONE
    sta resultZombie,x
    rts

resolveHunter:
    jsr clearResult
    lda reportTargets
    and combatantBit,x
    sta resultTargeted,x
    lda resultChip,x
    asl
    sta matrixIndex
    asl
    asl
    adc matrixIndex
    adc reportVampireChip
    tay
    lda (zpMatrixVampireLoss),y
    sta cellVampireLoss
    lda (zpMatrixHunterLoss),y
    sta cellHunterLoss
    lda (zpMatrixBlocked),y
    sta cellBlocked
    lda resultChip,x
    jsr isInterceptable
    beq !noZombie+
    ldx resolveHunterIndex
    jsr zombieBlocking
    jmp !zombieKnown+
!noZombie:
    lda #NONE
!zombieKnown:
    sta resolveZombie
    ldx resolveHunterIndex
    lda #0
    sta resolveScared
    lda reportScareWorks
    beq !notScared+
    lda resultTargeted,x
    beq !notScared+
    lda #1
    sta resolveScared
!notScared:
    lda resolveScared
    bne !lossDone+
    lda resolveZombie
    cmp #NONE
    beq !direct+
    lda resultChip,x
    cmp #CHIP_AXE
    bne !lossDone+
    lda #1
    sta resultVampireLoss,x
    jmp !lossDone+
!direct:
    lda cellVampireLoss
    sta resultVampireLoss,x
!lossDone:
    lda resultTargeted,x
    beq !untouched+
    lda cellHunterLoss
    sta resultHunterLoss,x
!untouched:
    lda resolveScared
    bne !scaredOff+
    lda resolveZombie
    sta resultZombie,x
    lda resultChip,x
    cmp #CHIP_HUNTER_ESCAPE
    bne !escapeDone+
    lda resultTargeted,x
    beq !flees+
    lda cellBlocked
    beq !flees+
    lda #1
    sta resultFleeBlocked,x
    jmp !escapeDone+
!flees:
    lda #1
    sta resultFled,x
    jmp !escapeDone+
!scaredOff:
    lda #1
    sta resultFled,x
    sta resultScared,x
    lda fightScared
    ora combatantBit,x
    sta fightScared
!escapeDone:
    lda reportVampireChip
    cmp #CHIP_VAMPIRE_ESCAPE
    bne !noBlock+
    lda resolveZombie
    cmp #NONE
    bne !noBlock+
    lda cellBlocked
    beq !noBlock+
    lda fightPreviousChip
    cmp #CHIP_FOG
    beq !noBlock+
    lda reportEscapeBlockers
    ora combatantBit,x
    sta reportEscapeBlockers
!noBlock:
    lda fightNight
    bne !noStake+
    lda resolveZombie
    cmp #NONE
    bne !noStake+
    lda resultChip,x
    cmp #CHIP_PEG
    bne !noStake+
    lda reportVampireChip
    cmp #CHIP_STRENGTH
    bne !noStake+
    jsr random
    ldx resolveHunterIndex
    cmp #STAKE_CHANCE
    bcs !noStake+
    lda #1
    sta reportStaked
    sta resultStaked,x
!noStake:
    lda reportVampireLoss
    clc
    adc resultVampireLoss,x
    sta reportVampireLoss
    rts

resolveAgainstGuard:
    jsr clearResult
    lda reportTargets
    and combatantBit,x
    sta resultTargeted,x
    lda resultChip,x
    cmp #CHIP_CRUCIFIX
    beq !harmless+
    cmp #CHIP_HUNTER_DODGE
    beq !harmless+
    cmp #CHIP_HUNTER_ESCAPE
    beq !harmless+
    ldy #ZOMBIE_MAX_HP
    cmp #CHIP_KNIFE
    beq !light+
    cmp #CHIP_PIKE
    bne !heavy+
!light:
    ldy #1
!heavy:
    tya
    sta resultVampireLoss,x
    lda resultTargeted,x
    beq !sum+
    lda #1
    sta resultHunterLoss,x
    jmp !sum+
!harmless:
    cmp #CHIP_HUNTER_ESCAPE
    bne !sum+
    lda #1
    sta resultFled,x
!sum:
    lda reportVampireLoss
    clc
    adc resultVampireLoss,x
    sta reportVampireLoss
    rts

strikeZombies:
    lda fightZombies
    sta zombiesBefore
    ldx #0
!strike:
    lda reportActing
    and combatantBit,x
    beq !nextStrike+
    ldy resultZombie,x
    cpy #NONE
    beq !nextStrike+
    lda resultChip,x
    jsr zombieDamage
    sta strikeDamage
    lda zombieHp,y
    sec
    sbc strikeDamage
    bcs !alive+
    lda #0
!alive:
    sta zombieHp,y
!nextStrike:
    inx
    cpx #HUNTER_COUNT
    bne !strike-
    ldx #0
!sword:
    lda reportActing
    and combatantBit,x
    beq !nextSword+
    lda resultZombie,x
    cmp #NONE
    beq !nextSword+
    lda resultChip,x
    cmp #CHIP_SWORD
    bne !nextSword+
    ldy #0
!another:
    cpy fightZombies
    beq !nextSword+
    lda zombieHp,y
    bne !kill+
    iny
    bne !another-
!kill:
    lda #0
    sta zombieHp,y
!nextSword:
    inx
    cpx #HUNTER_COUNT
    bne !sword-
    ldx #0
    ldy #0
!compact:
    cpx fightZombies
    beq !compacted+
    lda zombieHp,x
    beq !gone+
    sta zombieHp,y
    lda zombieBlocks,x
    sta zombieBlocks,y
    iny
!gone:
    inx
    bne !compact-
!compacted:
    sty fightZombies
    lda zombiesBefore
    sec
    sbc fightZombies
    sta reportZombiesKilled
    rts

applyLosses:
    ldx #0
!hunter:
    lda reportActing
    and combatantBit,x
    beq !next+
    lda combatantHp,x
    sec
    sbc resultHunterLoss,x
    bcs !alive+
    lda #0
!alive:
    sta combatantHp,x
    bne !standing+
    lda #1
    sta resultKnockedOut,x
!standing:
    lda resultHunterLoss,x
    beq !next+
    lda reportVampireChip
    cmp #CHIP_RATS
    bne !notRats+
    lda #1
    sta resultInfected,x
    sta combatantInfected,x
!notRats:
    lda reportVampireChip
    cmp #CHIP_TEETH
    bne !next+
    lda fightIsGuard
    bne !next+
    lda #TEETH_HEALING
    sta reportHealing
    lda rules
    sta resultBitten,x
    inc fightBites,x
!next:
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    lda fightIsGuard
    beq !vampire+
    lda fightFoeHp
    sec
    sbc reportVampireLoss
    bcs !guardAlive+
    lda fightFoeHp
    sta reportVampireLoss
    lda #0
!guardAlive:
    sta fightFoeHp
    rts
!vampire:
    lda reportStaked
    beq !wounds+
    lda #0
    sta combatantHp + VAMPIRE
    rts
!wounds:
    lda combatantHp + VAMPIRE
    clc
    adc reportHealing
    sec
    sbc reportVampireLoss
    bcs !positive+
    lda #0
!positive:
    cmp combatantMaxHp + VAMPIRE
    bcc !store+
    lda combatantMaxHp + VAMPIRE
!store:
    sta combatantHp + VAMPIRE
    rts

applyDepartures:
    ldx #0
!hunter:
    lda reportActing
    and combatantBit,x
    beq !next+
    lda resultFled,x
    ora resultKnockedOut,x
    beq !next+
    lda combatantBit,x
    eor #$ff
    and fightPresent
    sta fightPresent
!next:
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    lda fightIsGuard
    bne !done+
    lda reportVampireChip
    cmp #CHIP_VAMPIRE_ESCAPE
    bne !done+
    lda combatantHp + VAMPIRE
    beq !done+
    lda reportEscapeBlockers
    bne !done+
    lda #1
    sta reportEscaped
!done:
    rts

spendChips:
    ldx #0
!hunter:
    stx spendHunter
    lda reportActing
    and combatantBit,x
    beq !next+
    lda resultChip,x
    jsr chipSlot
    dec fightChipsLeft,x
!next:
    ldx spendHunter
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    lda fightIsGuard
    bne !done+
    ldx reportVampireChip
    dec fightChipsLeft + VAMPIRE * 10,x
!done:
    rts

findOutcome:
    lda fightIsGuard
    beq !vampire+
    lda fightFoeHp
    bne !guardStands+
    lda #OUTCOME_GUARD_DESTROYED
    rts
!guardStands:
    lda fightPresent
    bne !guardTime+
    lda #OUTCOME_HUNTERS_GONE
    rts
!guardTime:
    jsr actionsLeft
    cmp #1
    bne !none+
    lda #OUTCOME_GUARD_STANDS
    rts
!vampire:
    lda combatantHp + VAMPIRE
    bne !alive+
    lda #OUTCOME_VAMPIRE_KILLED
    rts
!alive:
    lda reportEscaped
    beq !stays+
    lda #OUTCOME_VAMPIRE_ESCAPED
    rts
!stays:
    lda fightPresent
    bne !time+
    lda #OUTCOME_HUNTERS_GONE
    rts
!time:
    jsr actionsLeft
    cmp #1
    bne !none+
    lda #OUTCOME_TIME_UP
    rts
!none:
    lda #OUTCOME_NONE
    rts

planGuardClash:
    ldx #ACTIONS_PER_CLASH - 1
!action:
    stx guardPlanIndex
    lda #CHIP_ZOMBIE_ATTACK
    sta vampirePlanChip,x
    jsr presentCount
    jsr randomBelow
    sta guardPick
    ldx #0
!find:
    lda fightPresent
    and combatantBit,x
    beq !skip+
    lda guardPick
    beq !found+
    dec guardPick
!skip:
    inx
    cpx #HUNTER_COUNT
    bne !find-
    ldx #0
!found:
    lda combatantBit,x
    ldx guardPlanIndex
    sta vampirePlanTargets,x
    dex
    bpl !action-
    rts

planGuardSwords:
    ldx #HUNTER_COUNT * ACTIONS_PER_CLASH - 1
    lda #CHIP_SWORD
!next:
    sta hunterPlan,x
    dex
    bpl !next-
    rts

fightStateStart:
fightIsGuard:
    .byte 0
fightNight:
    .byte 0
fightPresent:
    .byte 0
fightMaxClashes:
    .byte 0
fightClash:
    .byte 0
fightAction:
    .byte 0
fightZombies:
    .byte 0
fightPreviousChip:
    .byte 0
fightScared:
    .byte 0
fightOutcome:
    .byte 0
fightFoeHp:
    .byte 0
fightBites:
    .fill HUNTER_COUNT, 0
fightChipsLeft:
    .fill 40, 0
zombieHp:
    .fill MAX_ZOMBIES, 0
zombieBlocks:
    .fill MAX_ZOMBIES, 0
hunterPlan:
    .fill HUNTER_COUNT * ACTIONS_PER_CLASH, 0
vampirePlanChip:
    .fill ACTIONS_PER_CLASH, 0
vampirePlanTargets:
    .fill ACTIONS_PER_CLASH, 0
fightStateEnd:

reportVampireChip:
    .byte 0
reportTargets:
    .byte 0
reportActing:
    .byte 0
reportVampireLoss:
    .byte 0
reportHealing:
    .byte 0
reportStaked:
    .byte 0
reportEscaped:
    .byte 0
reportEscapeBlockers:
    .byte 0
reportZombiesKilled:
    .byte 0
reportScareWorks:
    .byte 0
resultChip:
    .fill HUNTER_COUNT, 0
resultTargeted:
    .fill HUNTER_COUNT, 0
resultVampireLoss:
    .fill HUNTER_COUNT, 0
resultHunterLoss:
    .fill HUNTER_COUNT, 0
resultZombie:
    .fill HUNTER_COUNT, 0
resultFled:
    .fill HUNTER_COUNT, 0
resultScared:
    .fill HUNTER_COUNT, 0
resultFleeBlocked:
    .fill HUNTER_COUNT, 0
resultKnockedOut:
    .fill HUNTER_COUNT, 0
resultInfected:
    .fill HUNTER_COUNT, 0
resultBitten:
    .fill HUNTER_COUNT, 0
resultStaked:
    .fill HUNTER_COUNT, 0

fightSetupHunter:
    .byte 0
fightSetupChip:
    .byte 0
chipSlotChip:
    .byte 0
chipSlotCombatant:
    .byte 0
targetLimit:
    .byte 0
blockingHunter:
    .byte 0
actionsLeftClashes:
    .byte 0
targetsChip:
    .byte 0
targetsPlanned:
    .byte 0
targetsResult:
    .byte 0
targetsWanted:
    .byte 0
targetsScan:
    .byte 0
playableCombatant:
    .byte 0
playableChip:
    .byte 0
actionIndex:
    .byte 0
resolveHunterIndex:
    .byte 0
resolveZombie:
    .byte 0
resolveScared:
    .byte 0
matrixIndex:
    .byte 0
cellVampireLoss:
    .byte 0
cellHunterLoss:
    .byte 0
cellBlocked:
    .byte 0
zombiesBefore:
    .byte 0
strikeDamage:
    .byte 0
spendHunter:
    .byte 0
guardPlanIndex:
    .byte 0
guardPick:
    .byte 0
