.const REHEARSAL_SHIFT = 6
.const REHEARSALS = 1 << REHEARSAL_SHIFT
.const KNOCK_OUT_VALUE = 154
.const INFECTION_VALUE = 15
.const REPEL_VALUE = 41
.const SCARE_THRIFT = 102
.const STAKE_VALUE = 20
.const LOYALTY_VALUE = 102
.const ZOMBIE_KILL_VALUE = 26
.const FRAIL_HP = 4

prepareMind:
    sta mindIsHunter
    ldx rules
    lda unitHunterLossByRules,x
    sta unitHunter
    lda unitVampireLossByRules,x
    sta unitVampire
    lda biteLossByRules,x
    sta biteLoss
    lda #0
    sta mindSlotCount
    sta mindStep
    sta mindVampireStep
    ldx #0
!hunter:
    stx mindScan
    lda fightPresent
    and combatantBit,x
    beq !next+
    ldy mindSlotCount
    txa
    sta mindSlotHunter,y
    jsr zombieBlocking
    ldy mindSlotCount
    sta mindSlotZombie,y
    inc mindSlotCount
!next:
    ldx mindScan
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    rts

unitHunterLossByRules:
    .byte unitHunterLoss0, unitHunterLoss1
unitVampireLossByRules:
    .byte unitVampireLoss0, unitVampireLoss1
biteLossByRules:
    .byte 0, 2

buildHunterChips:
    lda #0
    sta mindSlot
!slot:
    lda mindSlot
    cmp mindSlotCount
    bne !build+
    rts
!build:
    tax
    lda slotBase,x
    sta mindChipWrite
    lda #0
    sta mindChipCount,x
    sta mindChipScan
!chip:
    ldx mindSlot
    lda mindSlotHunter,x
    tax
    lda mindChipScan
    jsr copiesLeft
    sta mindAvailable
    lda mindIsHunter
    beq !counted+
    ldx mindSlot
    lda mindSlotHunter,x
    tax
    lda planOffset,x
    tay
    ldx mindStep
    beq !counted+
!planned:
    lda hunterPlan,y
    cmp mindChipScan
    bne !otherChip+
    dec mindAvailable
!otherChip:
    iny
    dex
    bne !planned-
!counted:
    lda mindAvailable
    beq !nextChip+
    bmi !nextChip+
    ldx mindChipWrite
    lda mindChipScan
    sta mindChips,x
    inc mindChipWrite
    ldx mindSlot
    inc mindChipCount,x
!nextChip:
    inc mindChipScan
    lda mindChipScan
    cmp #HUNTER_CHIP_KINDS
    bne !chip-
    inc mindSlot
    jmp !slot-

slotBase:
    .byte 0, 10, 20

listOptions:
    sta optionsWithEscape
    lda #0
    sta optionCount
    sta optionScanChip
!chip:
    ldx #VAMPIRE
    lda optionScanChip
    jsr playableCopies
    sta optionAvailable
    ldx mindVampireStep
    beq !counted+
    dex
!planned:
    lda vampirePlanChip,x
    cmp optionScanChip
    bne !otherChip+
    dec optionAvailable
!otherChip:
    dex
    bpl !planned-
!counted:
    lda optionAvailable
    beq !nextChip+
    bmi !nextChip+
    lda optionScanChip
    cmp #CHIP_VAMPIRE_ESCAPE
    bne !allowed+
    lda optionsWithEscape
    beq !nextChip+
!allowed:
    lda optionScanChip
    jsr targetCount
    sta optionTargetCount
    lda #0
    sta optionMask
!mask:
    lda fightPresent
    eor #$ff
    and optionMask
    bne !nextMask+
    lda optionMask
    jsr countBits
    cmp optionTargetCount
    bne !nextMask+
    ldx optionCount
    cpx #MAX_OPTIONS
    bcs !nextMask+
    lda optionScanChip
    sta optionChip,x
    lda optionMask
    sta optionTargets,x
    inc optionCount
!nextMask:
    inc optionMask
    lda optionMask
    cmp #8
    bne !mask-
!nextChip:
    inc optionScanChip
    lda optionScanChip
    cmp #VAMPIRE_CHIP_KINDS
    bne !chip-
    rts

computePayoffs:
    jsr buildHunterChips
    jsr actionsLeft
    sta payActionsLeft
    lda #0
    sta mindSlot
!slot:
    lda mindSlot
    cmp mindSlotCount
    bne !slotGo+
    rts
!slotGo:
    tax
    lda mindSlotHunter,x
    sta payHunter
    lda mindSlotZombie,x
    sta paySlotZombie
    lda #0
    sta payChipIndex
!chip:
    ldx mindSlot
    lda payChipIndex
    cmp mindChipCount,x
    beq !nextSlot+
    clc
    adc slotBase,x
    sta payRow
    tax
    lda mindChips,x
    sta payChip
    ldx payRow
    lda payRowLoLo,x
    sta zpPayLo
    lda payRowLoHi,x
    sta zpPayLo + 1
    lda payRowHiLo,x
    sta zpPayHi
    lda payRowHiHi,x
    sta zpPayHi + 1
    lda #0
    sta payOption
!option:
    lda payOption
    cmp optionCount
    beq !nextChip+
    jsr payoff
    ldy payOption
    lda payValue
    sta (zpPayLo),y
    lda payValue + 1
    sta (zpPayHi),y
    inc payOption
    jmp !option-
!nextChip:
    inc payChipIndex
    jmp !chip-
!nextSlot:
    inc mindSlot
    jmp !slot-

addToPay:
    clc
    adc payValue
    sta payValue
    bcc !done+
    inc payValue + 1
!done:
    rts

subtractFromPay:
    sta paySubtrahend
    lda payValue
    sec
    sbc paySubtrahend
    sta payValue
    bcs !done+
    dec payValue + 1
!done:
    rts

addProductToPay:
    jsr multiply
    lda payValue
    clc
    adc zpProduct
    sta payValue
    lda payValue + 1
    adc zpProduct + 1
    sta payValue + 1
    rts

subtractProductFromPay:
    jsr multiply
    lda payValue
    sec
    sbc zpProduct
    sta payValue
    lda payValue + 1
    sbc zpProduct + 1
    sta payValue + 1
    rts

payoff:
    lda #0
    sta payValue
    sta payValue + 1
    ldx payOption
    lda optionChip,x
    sta payVampireChip
    ldy payHunter
    lda optionTargets,x
    and combatantBit,y
    sta payTargeted
    lda #NONE
    sta payZombie
    lda payChip
    jsr isInterceptable
    beq !noZombie+
    lda paySlotZombie
    sta payZombie
!noZombie:
    lda payVampireChip
    cmp #CHIP_SCARE
    bne !matrix+
    lda payTargeted
    beq !matrix+
    lda payActionsLeft
    beq !noRepel+
    sec
    sbc #1
    sta zpMultiplier
    lda #REPEL_VALUE
    jsr addProductToPay
!noRepel:
    lda #SCARE_THRIFT
    jsr subtractFromPay
    jmp !adjust+
!matrix:
    lda payChip
    asl
    sta matrixIndex
    asl
    asl
    adc matrixIndex
    adc payVampireChip
    tay
    lda (zpMatrixVampireLoss),y
    sta payCellVampireLoss
    lda (zpMatrixHunterLoss),y
    sta payCellHunterLoss
    lda (zpMatrixBlocked),y
    sta payCellBlocked
    lda #0
    sta payHunterLoss
    lda payTargeted
    beq !noHunterLoss+
    ldx payHunter
    lda payCellHunterLoss
    cmp combatantHp,x
    bcc !lossFits+
    lda combatantHp,x
!lossFits:
    sta payHunterLoss
    sta zpMultiplier
    lda unitHunter
    jsr addProductToPay
!noHunterLoss:
    lda payZombie
    cmp #NONE
    beq !fullLoss+
    lda #0
    ldx payChip
    cpx #CHIP_AXE
    bne !blockedLoss+
    lda #1
!blockedLoss:
    jmp !vampireLoss+
!fullLoss:
    lda payCellVampireLoss
!vampireLoss:
    beq !noVampireLoss+
    sta zpMultiplier
    lda unitVampire
    jsr subtractProductFromPay
!noVampireLoss:
    lda payHunterLoss
    beq !noBonus+
    ldx payHunter
    cmp combatantHp,x
    bcc !notKnockedOut+
    lda #KNOCK_OUT_VALUE
    jsr addToPay
!notKnockedOut:
    lda payVampireChip
    cmp #CHIP_TEETH
    bne !notTeeth+
    lda unitVampire
    asl
    jsr addToPay
    lda biteLoss
    beq !notTeeth+
    sta zpMultiplier
    lda unitHunter
    jsr addProductToPay
!notTeeth:
    lda payVampireChip
    cmp #CHIP_RATS
    bne !noBonus+
    lda #INFECTION_VALUE
    jsr addToPay
!noBonus:
    lda payZombie
    cmp #NONE
    bne !noStake+
    lda fightNight
    bne !noStake+
    lda payChip
    cmp #CHIP_PEG
    bne !noStake+
    lda payVampireChip
    cmp #CHIP_STRENGTH
    bne !noStake+
    lda #STAKE_VALUE
    jsr subtractFromPay
!noStake:
    lda payVampireChip
    cmp #CHIP_VAMPIRE_ESCAPE
    bne !adjust+
    lda payCellBlocked
    beq !adjust+
    lda payZombie
    cmp #NONE
    bne !adjust+
    lda payPreviousChip
    cmp #CHIP_FOG
    beq !adjust+
    lda escapeValue + 1
    bmi !adjust+
    lda payValue
    sec
    sbc escapeValue
    sta payValue
    lda payValue + 1
    sbc escapeValue + 1
    sta payValue + 1
!adjust:
    lda mindIsHunter
    beq !done+
    lda payChip
    cmp #CHIP_HUNTER_ESCAPE
    bne !zombieCost+
    ldx payHunter
    lda combatantHp,x
    cmp #FRAIL_HP + 1
    bcc !frail+
    lda #LOYALTY_VALUE
    jmp addToPay
!frail:
    lda #LOYALTY_VALUE
    jmp subtractFromPay
!zombieCost:
    ldy payZombie
    cpy #NONE
    beq !done+
    lda payChip
    jsr zombieDamage
    cmp zombieHp,y
    bcc !damageFits+
    lda zombieHp,y
!damageFits:
    beq !done+
    sta zpMultiplier
    lda #ZOMBIE_KILL_VALUE
    jmp subtractProductFromPay
!done:
    rts

rehearse:
    ldx #MAX_OPTIONS - 1
    lda #0
!clearOptions:
    sta optionTotalLo,x
    sta optionTotalMid,x
    sta optionTotalHi,x
    sta optionWeight,x
    dex
    bpl !clearOptions-
    ldx #PAYOFF_ROWS - 1
!clearChips:
    sta chipTotalLo,x
    sta chipTotalMid,x
    sta chipTotalHi,x
    sta chipWeight,x
    dex
    bpl !clearChips-
    lda #0
    sta rehearseValue
    sta rehearseValue + 1
    lda optionCount
    bne !go+
    rts
!go:
    lda escapeValue + 1
    and #$80
    beq !positive+
    lda #$ff
!positive:
    sta escapeSign
    lda #0
    sta rehearseRound
!round:
    lda #0
    sta mindSlot
!slot:
    lda mindSlot
    cmp mindSlotCount
    bne !slotGo+
    jmp !vampireTurn+
!slotGo:
    tax
    lda slotBase,x
    sta rehearseBase
    sta rehearseBest
    clc
    adc mindChipCount,x
    sta rehearseEnd
    ldx rehearseBase
    inx
!lowest:
    cpx rehearseEnd
    bcs !lowestFound+
    ldy rehearseBest
    lda chipTotalLo,x
    cmp chipTotalLo,y
    lda chipTotalMid,x
    sbc chipTotalMid,y
    lda chipTotalHi,x
    sbc chipTotalHi,y
    bvc !noOverflow+
    eor #$80
!noOverflow:
    bpl !notLower+
    stx rehearseBest
!notLower:
    inx
    bne !lowest-
!lowestFound:
    ldx rehearseBest
    inc chipWeight,x
    lda payRowLoLo,x
    sta zpPayLo
    lda payRowLoHi,x
    sta zpPayLo + 1
    lda payRowHiLo,x
    sta zpPayHi
    lda payRowHiHi,x
    sta zpPayHi + 1
    ldy optionCount
    dey
!addRow:
    lda (zpPayHi),y
    and #$80
    beq !rowPositive+
    lda #$ff
!rowPositive:
    sta rowSign
    lda (zpPayLo),y
    clc
    adc optionTotalLo,y
    sta optionTotalLo,y
    lda (zpPayHi),y
    adc optionTotalMid,y
    sta optionTotalMid,y
    lda rowSign
    adc optionTotalHi,y
    sta optionTotalHi,y
    dey
    bpl !addRow-
    inc mindSlot
    jmp !slot-
!vampireTurn:
    lda rehearseBonus
    beq !noBonus+
    ldy optionCount
    dey
!bonus:
    lda optionChip,y
    cmp #CHIP_VAMPIRE_ESCAPE
    bne !nextBonus+
    lda escapeValue
    clc
    adc optionTotalLo,y
    sta optionTotalLo,y
    lda escapeValue + 1
    adc optionTotalMid,y
    sta optionTotalMid,y
    lda escapeSign
    adc optionTotalHi,y
    sta optionTotalHi,y
!nextBonus:
    dey
    bpl !bonus-
!noBonus:
    lda #0
    sta rehearseBestOption
    ldx #1
!highest:
    cpx optionCount
    bcs !highestFound+
    ldy rehearseBestOption
    lda optionTotalLo,y
    cmp optionTotalLo,x
    lda optionTotalMid,y
    sbc optionTotalMid,x
    lda optionTotalHi,y
    sbc optionTotalHi,x
    bvc !noOverflow2+
    eor #$80
!noOverflow2:
    bpl !notHigher+
    stx rehearseBestOption
!notHigher:
    inx
    bne !highest-
!highestFound:
    ldy rehearseBestOption
    lda optionWeight,y
    clc
    adc #1
    sta optionWeight,y
    lda #0
    sta mindSlot
!chipSlot:
    lda mindSlot
    cmp mindSlotCount
    beq !nextRound+
    tax
    lda slotBase,x
    sta rehearseBase
    clc
    adc mindChipCount,x
    sta rehearseEnd
    ldx rehearseBase
!column:
    cpx rehearseEnd
    bcs !nextChipSlot+
    lda payRowLoLo,x
    sta zpPayLo
    lda payRowLoHi,x
    sta zpPayLo + 1
    lda payRowHiLo,x
    sta zpPayHi
    lda payRowHiHi,x
    sta zpPayHi + 1
    ldy rehearseBestOption
    lda (zpPayHi),y
    and #$80
    beq !columnPositive+
    lda #$ff
!columnPositive:
    sta rowSign
    lda (zpPayLo),y
    clc
    adc chipTotalLo,x
    sta chipTotalLo,x
    lda (zpPayHi),y
    adc chipTotalMid,x
    sta chipTotalMid,x
    lda rowSign
    adc chipTotalHi,x
    sta chipTotalHi,x
    inx
    bne !column-
!nextChipSlot:
    inc mindSlot
    jmp !chipSlot-
!nextRound:
    inc rehearseRound
    lda rehearseRound
    cmp #REHEARSALS
    beq !finished+
    jmp !round-
!finished:
    ldy rehearseBestOption
    lda optionTotalLo,y
    sta rehearseValue
    lda optionTotalMid,y
    sta rehearseValue + 1
    lda optionTotalHi,y
    sta rehearseValueHi
    ldx #REHEARSAL_SHIFT
!shift:
    lda rehearseValueHi
    cmp #$80
    ror rehearseValueHi
    ror rehearseValue + 1
    ror rehearseValue
    dex
    bne !shift-
    rts

valueOfEscape:
    sta escapePlanned
    lda #0
    sta escapeValue
    sta escapeValue + 1
    sta rehearseBonus
    lda #0
    jsr listOptions
    jsr computePayoffs
    jsr rehearse
    jsr actionsLeft
    sec
    sbc escapePlanned
    sec
    sbc #1
    bcs !later+
    lda #0
!later:
    tax
    lda #0
    sta escapeValue
    sta escapeValue + 1
    cpx #0
    beq !pride+
!multiply:
    lda escapeValue
    sec
    sbc rehearseValue
    sta escapeValue
    lda escapeValue + 1
    sbc rehearseValue + 1
    sta escapeValue + 1
    dex
    bne !multiply-
!pride:
    lda combatantHp + VAMPIRE
    sta zpMultiplier
    lda unitVampire
    jsr multiply
    lda zpProduct
    sta prideLo
    lda zpProduct + 1
    sta prideHi
    asl zpProduct
    rol zpProduct + 1
    asl zpProduct
    rol zpProduct + 1
    lda zpProduct
    clc
    adc prideLo
    sta prideLo
    lda zpProduct + 1
    adc prideHi
    ldx #4
!quarter:
    lsr
    ror prideLo
    dex
    bne !quarter-
    sta prideHi
    lda escapeValue
    sec
    sbc prideLo
    sta escapeValue
    lda escapeValue + 1
    sbc prideHi
    sta escapeValue + 1
    rts

pickWeighted:
    sta pickCount
    jsr random
    and #REHEARSALS - 1
    sta pickRemaining
    ldy #0
!next:
    lda pickRemaining
    sec
    sbc (zpPointer),y
    bcc !found+
    sta pickRemaining
    iny
    cpy pickCount
    bne !next-
    dey
!found:
    tya
    rts

planVampireClash:
    lda #0
    jsr prepareMind
    lda fightPreviousChip
    sta payPreviousChip
!step:
    lda payPreviousChip
    pha
    lda mindVampireStep
    jsr valueOfEscape
    pla
    sta payPreviousChip
    lda #1
    jsr listOptions
    jsr computePayoffs
    lda #1
    sta rehearseBonus
    jsr rehearse
    lda #<optionWeight
    sta zpPointer
    lda #>optionWeight
    sta zpPointer + 1
    lda optionCount
    jsr pickWeighted
    tax
    ldy mindVampireStep
    lda optionChip,x
    sta vampirePlanChip,y
    sta payPreviousChip
    lda optionTargets,x
    sta vampirePlanTargets,y
    inc mindVampireStep
    lda mindVampireStep
    cmp #ACTIONS_PER_CLASH
    bne !step-
    rts

planHunterClash:
    lda #1
    jsr prepareMind
!step:
    lda #NONE
    ldx mindStep
    bne !later+
    lda fightPreviousChip
!later:
    sta payPreviousChip
    lda mindStep
    jsr valueOfEscape
    lda #1
    jsr listOptions
    jsr computePayoffs
    lda #1
    sta rehearseBonus
    jsr rehearse
    lda #0
    sta mindSlot
!slot:
    ldx mindSlot
    cpx mindSlotCount
    beq !nextStep+
    lda slotBase,x
    clc
    adc #<chipWeight
    sta zpPointer
    lda #>chipWeight
    adc #0
    sta zpPointer + 1
    lda mindChipCount,x
    jsr pickWeighted
    ldx mindSlot
    clc
    adc slotBase,x
    tay
    lda mindChips,y
    pha
    lda mindSlotHunter,x
    tax
    lda planOffset,x
    clc
    adc mindStep
    tay
    pla
    sta hunterPlan,y
    inc mindSlot
    jmp !slot-
!nextStep:
    inc mindStep
    lda mindStep
    cmp #ACTIONS_PER_CLASH
    bne !step-
    rts

placeZombiesRandomly:
    lda #0
    sta shuffleCount
    ldx #0
!collect:
    lda fightPresent
    and combatantBit,x
    beq !skip+
    txa
    ldy shuffleCount
    sta shuffled,y
    inc shuffleCount
!skip:
    inx
    cpx #HUNTER_COUNT
    bne !collect-
    lda shuffleCount
    sta shuffleIndex
!shuffle:
    lda shuffleIndex
    cmp #2
    bcc !assign+
    jsr randomBelow
    tax
    dec shuffleIndex
    ldy shuffleIndex
    lda shuffled,x
    pha
    lda shuffled,y
    sta shuffled,x
    pla
    sta shuffled,y
    jmp !shuffle-
!assign:
    ldx #0
!zombie:
    cpx fightZombies
    beq !done+
    lda #NONE
    cpx shuffleCount
    bcs !unassigned+
    lda shuffled,x
!unassigned:
    sta zombieBlocks,x
    inx
    bne !zombie-
!done:
    rts

payRowLoLo:
    .fill PAYOFF_ROWS, <(payoffLo + i * MAX_OPTIONS)
payRowLoHi:
    .fill PAYOFF_ROWS, >(payoffLo + i * MAX_OPTIONS)
payRowHiLo:
    .fill PAYOFF_ROWS, <(payoffHi + i * MAX_OPTIONS)
payRowHiHi:
    .fill PAYOFF_ROWS, >(payoffHi + i * MAX_OPTIONS)

mindIsHunter:
    .byte 0
unitHunter:
    .byte 0
unitVampire:
    .byte 0
biteLoss:
    .byte 0
mindSlotCount:
    .byte 0
mindSlotHunter:
    .fill HUNTER_COUNT, 0
mindSlotZombie:
    .fill HUNTER_COUNT, 0
mindScan:
    .byte 0
mindStep:
    .byte 0
mindVampireStep:
    .byte 0
mindSlot:
    .byte 0
mindChipWrite:
    .byte 0
mindChipScan:
    .byte 0
mindAvailable:
    .byte 0
mindChipCount:
    .fill HUNTER_COUNT, 0
mindChips:
    .fill PAYOFF_ROWS, 0
optionsWithEscape:
    .byte 0
optionCount:
    .byte 0
optionScanChip:
    .byte 0
optionAvailable:
    .byte 0
optionTargetCount:
    .byte 0
optionMask:
    .byte 0
optionChip:
    .fill MAX_OPTIONS, 0
optionTargets:
    .fill MAX_OPTIONS, 0
payActionsLeft:
    .byte 0
payHunter:
    .byte 0
paySlotZombie:
    .byte 0
payChipIndex:
    .byte 0
payRow:
    .byte 0
payChip:
    .byte 0
payOption:
    .byte 0
payValue:
    .word 0
paySubtrahend:
    .byte 0
payVampireChip:
    .byte 0
payTargeted:
    .byte 0
payZombie:
    .byte 0
payCellVampireLoss:
    .byte 0
payCellHunterLoss:
    .byte 0
payCellBlocked:
    .byte 0
payHunterLoss:
    .byte 0
payPreviousChip:
    .byte 0
escapeValue:
    .word 0
escapeSign:
    .byte 0
escapePlanned:
    .byte 0
prideLo:
    .byte 0
prideHi:
    .byte 0
rehearseBonus:
    .byte 0
rehearseValue:
    .word 0
rehearseValueHi:
    .byte 0
rehearseRound:
    .byte 0
rehearseBase:
    .byte 0
rehearseBest:
    .byte 0
rehearseEnd:
    .byte 0
rehearseBestOption:
    .byte 0
rowSign:
    .byte 0
pickCount:
    .byte 0
pickRemaining:
    .byte 0
shuffleCount:
    .byte 0
shuffleIndex:
    .byte 0
shuffled:
    .fill HUNTER_COUNT, 0
optionTotalLo:
    .fill MAX_OPTIONS, 0
optionTotalMid:
    .fill MAX_OPTIONS, 0
optionTotalHi:
    .fill MAX_OPTIONS, 0
optionWeight:
    .fill MAX_OPTIONS, 0
chipTotalLo:
    .fill PAYOFF_ROWS, 0
chipTotalMid:
    .fill PAYOFF_ROWS, 0
chipTotalHi:
    .fill PAYOFF_ROWS, 0
chipWeight:
    .fill PAYOFF_ROWS, 0
