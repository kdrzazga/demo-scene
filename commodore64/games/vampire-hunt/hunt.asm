newGame:
    jsr resetJournal
    lda #0
    ldx #huntStateEnd - huntStateStart - 1
!clear:
    sta huntStateStart,x
    dex
    bpl !clear-
    ldx #CITY_COUNT - 1
!city:
    lda #NONE
    sta turnedTurn,x
    sta sighting,x
    sta visit,x
    lda #0
    sta knownVictim,x
    sta guardHp,x
    sta knownGuard,x
    dex
    bpl !city-
    ldx #LAST_TURN
    lda #0
!chronicle:
    sta chronicleValid,x
    dex
    bpl !chronicle-
    ldx #HUNTER_COUNT * HUNTER_CHIP_KINDS - 1
!stolen:
    sta stolenChips,x
    dex
    bpl !stolen-
    lda #TURNS_PER_DAY - 1
    sta turnOfDay
    lda #NONE
    sta lastPlotVictim
    sta lastEncounterCity
    sta lastEncounterTurn
    sta vampireCity
    lda rules
    beq !classic+
    lda #SCARE_FIGHTS
    sta scareFightsLeft
!classic:
    lda rules
    asl
    adc rules
    tay
    ldx #0
!hunter:
    lda hunterMaxHpByRuleset,y
    sta combatantMaxHp,x
    sta combatantHp,x
    lda startCity,x
    sta hunterCity,x
    iny
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    ldy rules
    lda vampireMaxHpByRuleset,y
    sta combatantMaxHp + VAMPIRE
    sta combatantHp + VAMPIRE
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !computerLair+
    lda #PHASE_LAIR
    sta phase
    rts
!computerLair:
    jsr chooseLair
    jmp settleInLair

startCity:
    .byte CITY_VIENNA, CITY_BUCHAREST, CITY_LWOW

settleInLair:
    sta vampireCity
    tax
    lda #0
    sta visit,x
    Say("THE HUNT BEGINS. THE VAMPIRE IS HIDING IN ONE OF THE CITIES.")
    Publish(NEWS_PLAIN)
    jmp nextTurn

isNight:
    lda turnOfDay
    cmp #DAY_TURNS
    rts

isLastTurnOfNight:
    lda turnOfDay
    cmp #TURNS_PER_DAY - 1
    rts

livingHunterBits:
    lda #0
    sta bitsResult
    ldx #HUNTER_COUNT - 1
!next:
    lda combatantHp,x
    beq !skip+
    lda bitsResult
    ora combatantBit,x
    sta bitsResult
!skip:
    dex
    bpl !next-
    lda bitsResult
    rts

activeHunterBits:
    jsr livingHunterBits
    sta bitsResult
    lda plotKind
    cmp #PLOT_MAYOR
    bne !done+
    ldx plotHunter
    lda combatantBit,x
    eor #$ff
    and bitsResult
    sta bitsResult
!done:
    lda bitsResult
    rts

hunterBitsInCity:
    sta bitsCity
    jsr activeHunterBits
    sta bitsActive
    lda #0
    sta bitsResult
    ldx #HUNTER_COUNT - 1
!next:
    lda bitsActive
    and combatantBit,x
    beq !skip+
    lda hunterCity,x
    cmp bitsCity
    bne !skip+
    lda bitsResult
    ora combatantBit,x
    sta bitsResult
!skip:
    dex
    bpl !next-
    lda bitsResult
    rts

countBits:
    ldx #0
!next:
    lsr
    bcc !zero+
    inx
!zero:
    cmp #0
    bne !next-
    txa
    rts

isLured:
    lda plotKind
    cmp #PLOT_TRAIL
    bne !no+
    cpx plotHunter
    bne !no+
    lda #1
    rts
!no:
    lda #0
    rts

seesHunter:
    lda rules
    beq !yes+
    lda vampireCity
    cmp #NONE
    beq !yes+
    lda hunterCity,x
    sta zpTemp
    lda vampireCity
    jsr roadDistanceBetween
    sta sightDistance
    ldx #1
    jsr isNight
    bcc !day+
    ldx #3
!day:
    stx sightRange
    lda sightRange
    cmp sightDistance
    rts
!yes:
    sec
    rts

visibleHunterBits:
    jsr activeHunterBits
    sta visibleActive
    lda #0
    sta visibleResult
    lda #HUNTER_COUNT - 1
    sta visibleIndex
!next:
    ldx visibleIndex
    lda visibleActive
    and combatantBit,x
    beq !skip+
    jsr seesHunter
    bcc !skip+
    ldx visibleIndex
    lda visibleResult
    ora combatantBit,x
    sta visibleResult
!skip:
    dec visibleIndex
    bpl !next-
    lda visibleResult
    rts

watchersOf:
    sta zpTemp
    jsr activeHunterBits
    sta watchersActive
    lda #0
    sta watchersResult
    lda #HUNTER_COUNT - 1
    sta watchersIndex
!next:
    ldx watchersIndex
    lda watchersActive
    and combatantBit,x
    beq !skip+
    lda hunterCity,x
    jsr roadDistanceBetween
    cmp #2
    bcs !skip+
    ldx watchersIndex
    lda watchersResult
    ora combatantBit,x
    sta watchersResult
!skip:
    dec watchersIndex
    bpl !next-
    lda watchersResult
    rts

spotGuards:
    lda rules
    bne !new+
    rts
!new:
    jsr isNight
    bcc !day+
    rts
!day:
    lda #0
    sta spotCity
!city:
    lda spotCity
    jsr watchersOf
    beq !nextCity+
    sta spotWatchers
    ldx spotCity
    lda guardHp,x
    bne !guarded+
    lda #0
    sta knownGuard,x
    jmp !nextCity+
!guarded:
    lda knownGuard,x
    bne !nextCity+
    lda #1
    sta knownGuard,x
    lda spotWatchers
    jsr sayHunterList
    cmp #1
    bne !several+
    Say(" SEES")
    jmp !seen+
!several:
    Say(" SEE")
!seen:
    Say(" A ZOMBIE GUARDING ")
    lda spotCity
    jsr sayCity
    Say(".")
    Publish(NEWS_CLUE)
!nextCity:
    inc spotCity
    lda spotCity
    cmp #CITY_COUNT
    bne !city-
    rts

servantCount:
    lda zombieCount
    ldx #CITY_COUNT - 1
!next:
    ldy guardHp,x
    beq !skip+
    clc
    adc #1
!skip:
    dex
    bpl !next-
    rts

plotPoints:
    lda turnedCount
    sec
    sbc plotPointsSpent
    rts

moverBits:
    lda phase
    cmp #PHASE_FLEEING
    bne !moving+
    lda fleeingBits
    rts
!moving:
    jsr activeHunterBits
    sta bitsResult
    lda foughtThisTurn
    eor #$ff
    and bitsResult
    rts

destinationsFor:
    stx destinationHunter
    lda hunterCity,x
    sta destinationOrigin
    lda phase
    cmp #PHASE_FLEEING
    bne !moving+
    PointToCitySet(setRoadNeighbours, destinationOrigin)
    jmp copyToDestinations
!moving:
    jsr isNight
    bcc !day+
    PointToCitySet(setWithin1, destinationOrigin)
    jmp !reachable+
!day:
    PointToCitySet(setDayMoves, destinationOrigin)
!reachable:
    jsr copyToDestinations
    ldx destinationHunter
    jsr isLured
    beq !done+
    lda plotCity
    jsr keepClosestDestinations
!done:
    rts

copyToDestinations:
    ldy #4
!copy:
    lda (zpPointer),y
    sta destinationSet,y
    dey
    bpl !copy-
    rts

keepClosestDestinations:
    sta closestGoal
    lda #NONE
    sta closestDistance
    lda #0
    sta closestCity
!scan:
    jsr isClosestCandidate
    bcc !nextScan+
    lda closestGoal
    sta zpTemp
    lda closestCity
    jsr roadDistanceBetween
    cmp closestDistance
    bcs !nextScan+
    sta closestDistance
!nextScan:
    inc closestCity
    lda closestCity
    cmp #CITY_COUNT
    bne !scan-
    lda #0
    sta closestCity
!filter:
    jsr isClosestCandidate
    bcc !nextFilter+
    lda closestGoal
    sta zpTemp
    lda closestCity
    jsr roadDistanceBetween
    cmp closestDistance
    beq !nextFilter+
    ldx closestCity
    lda cityByteIndex,x
    tay
    lda cityBitMask,x
    eor #$ff
    and destinationSet,y
    sta destinationSet,y
!nextFilter:
    inc closestCity
    lda closestCity
    cmp #CITY_COUNT
    bne !filter-
    rts

isClosestCandidate:
    ldx closestCity
    lda cityByteIndex,x
    tay
    lda cityBitMask,x
    and destinationSet,y
    beq !no+
    sec
    rts
!no:
    clc
    rts

isDestination:
    tax
    lda cityByteIndex,x
    tay
    lda cityBitMask,x
    and destinationSet,y
    rts

firstDestination:
    lda #0
    sta firstDestinationCity
!next:
    lda firstDestinationCity
    jsr isDestination
    bne !found+
    inc firstDestinationCity
    lda firstDestinationCity
    cmp #CITY_COUNT
    bne !next-
!found:
    lda firstDestinationCity
    rts

defaultDestination:
    stx defaultHunter
    jsr isLured
    beq !stay+
    ldx defaultHunter
    jsr destinationsFor
    jmp firstDestination
!stay:
    ldx defaultHunter
    lda hunterCity,x
    rts

nextTurn:
    inc turn
    inc turnOfDay
    lda turnOfDay
    cmp #TURNS_PER_DAY
    bne !sameDay+
    lda #0
    sta turnOfDay
    inc dayNumber
!sameDay:
    lda #0
    sta foughtThisTurn
    jsr releasePrisoner
    jsr bleedHunters
    lda phase
    cmp #PHASE_OVER
    beq !done+
    lda #PHASE_VAMPIRE
    sta phase
!done:
    rts

playVampireTurn:
    lda #PHASE_MOVING
    sta phase
    jsr isNight
    bcc !noAction+
    jsr playVampireNight
!noAction:
    ldx vampireCity
    lda turn
    sta visit,x
    jmp spotGuards

bleedHunters:
    lda #0
    sta bleedHunter
!next:
    ldx bleedHunter
    lda combatantHp,x
    bne *+5
    jmp !skip+
    lda woundCount,x
    bne *+5
    jmp !skip+
    sta bleedLoss
    lda combatantHp,x
    sec
    sbc bleedLoss
    bcs !alive+
    lda #0
!alive:
    sta combatantHp,x
    jsr shortenWounds
    lda bleedHunter
    jsr sayHunter
    ldx bleedHunter
    lda combatantHp,x
    beq !dead+
    Say(" BLEEDS FROM THE BITES AND LOSES ")
    lda bleedLoss
    jsr sayNumber
    Say(" HP.")
    Publish(NEWS_DANGER)
    jmp !skip+
!dead:
    Say(" BLEEDS TO DEATH.")
    Publish(NEWS_DANGER)
    lda plotKind
    beq !skip+
    lda plotHunter
    cmp bleedHunter
    bne !skip+
    lda #PLOT_NONE
    sta plotKind
!skip:
    inc bleedHunter
    lda bleedHunter
    cmp #HUNTER_COUNT
    beq *+5
    jmp !next-
    jsr livingHunterBits
    bne !done+
    lda #RESULT_HUNTERS_DEAD
    jmp finish
!done:
    rts

shortenWounds:
    lda woundBase,x
    tay
    lda woundCount,x
    sta woundsLeft
    lda #0
    sta woundsKept
!wound:
    lda woundTurns,y
    sec
    sbc #1
    beq !healed+
    sty woundReadIndex
    pha
    lda woundBase,x
    clc
    adc woundsKept
    tay
    pla
    sta woundTurns,y
    inc woundsKept
    ldy woundReadIndex
!healed:
    iny
    dec woundsLeft
    bne !wound-
    lda woundsKept
    sta woundCount,x
    rts

addWound:
    sta newWoundTurns
    lda woundCount,x
    cmp #MAX_WOUNDS
    bcs !full+
    clc
    adc woundBase,x
    tay
    lda newWoundTurns
    sta woundTurns,y
    inc woundCount,x
!full:
    rts

woundBase:
    .byte 0, MAX_WOUNDS, MAX_WOUNDS * 2

woundBitten:
    lda rules
    bne !new+
    rts
!new:
    lda #0
    sta biteHunter
!next:
    ldx biteHunter
    lda fightBites,x
    bne *+5
    jmp !skip+
    lda combatantHp,x
    bne *+5
    jmp !skip+
    lda fightBites,x
    cpx #VAN_HELSING
    bne !noExtra+
    clc
    adc #1
!noExtra:
    sta biteTurns
    jsr addWound
    lda biteHunter
    jsr sayHunter
    Say(" WAS BITTEN ")
    ldx biteHunter
    lda fightBites,x
    cmp #1
    bne !times+
    Say("ONCE")
    jmp !bleeds+
!times:
    jsr sayNumber
    Say(" TIMES")
!bleeds:
    Say(". HE WILL LOSE 1 MORE HP EACH TURN FOR ")
    lda biteTurns
    cmp #1
    bne !turns+
    Say("THE NEXT TURN.")
    jmp !said+
!turns:
    Say("THE NEXT ")
    lda biteTurns
    jsr sayNumber
    Say(" TURNS.")
!said:
    Publish(NEWS_DANGER)
!skip:
    inc biteHunter
    lda biteHunter
    cmp #HUNTER_COUNT
    beq *+5
    jmp !next-
    rts

releasePrisoner:
    lda plotKind
    cmp #PLOT_MAYOR
    bne !done+
    lda plotRelease
    cmp turn
    bne !done+
    lda plotHunter
    jsr sayHunter
    Say(" IS RELEASED FROM JAIL IN ")
    lda plotCity
    jsr sayCity
    Say(".")
    Publish(NEWS_PLAIN)
    lda #PLOT_NONE
    sta plotKind
!done:
    rts

canPlot:
    sta canPlotKind
    stx canPlotHunter
    lda plotKind
    bne !no+
    lda turn
    cmp nextPlotTurn
    bcc !no+
    lda combatantHp,x
    beq !no+
    cpx lastPlotVictim
    beq !no+
    jsr seesHunter
    bcc !no+
    ldx canPlotKind
    jsr plotPoints
    cmp plotCost,x
    bcc !no+
    lda canPlotKind
    cmp #PLOT_MAYOR
    bne !notMayor+
    ldx canPlotHunter
    ldy hunterCity,x
    lda visit,y
    cmp #NONE
    beq !no+
!notMayor:
    lda canPlotKind
    cmp #PLOT_THIEF
    bne !yes+
    jsr thiefIsAvailable
    bcc !no+
    ldx canPlotHunter
    jsr countValuables
    beq !no+
!yes:
    sec
    rts
!no:
    clc
    rts

plotCost:
    .byte 0, 1, 2, 0

thiefIsAvailable:
    lda rules
    beq !no+
    ldx thievesHired
    cpx #2
    bcs !no+
    lda turn
    cmp thiefTurn,x
    rts
!no:
    clc
    rts

thiefTurn:
    .byte FIRST_THIEF_TURN, SECOND_THIEF_TURN

chipCopiesOf:
    stx copiesHunter
    sta copiesChip
    txa
    asl
    asl
    adc copiesHunter
    asl
    adc copiesChip
    tay
    lda hunterChipCopies,y
    sec
    sbc stolenChips,y
    rts

countValuables:
    stx valuablesHunter
    lda #0
    sta valuablesCount
    ldy #VALUABLE_CHIP_KINDS - 1
!next:
    sty valuablesIndex
    ldx valuablesHunter
    tya
    jsr chipCopiesOf
    beq !none+
    ldy valuablesIndex
    lda valuablesCount
    sta valuablesList,y
    inc valuablesCount
!none:
    ldy valuablesIndex
    dey
    bpl !next-
    lda valuablesCount
    rts

hireThief:
    stx thiefVictim
    lda #0
    sta thiefPick
    jsr countValuables
    jsr randomBelow
    sta thiefPick
    ldy #0
!find:
    sty thiefChip
    ldx thiefVictim
    tya
    jsr chipCopiesOf
    beq !skip+
    lda thiefPick
    beq !found+
    dec thiefPick
!skip:
    ldy thiefChip
    iny
    cpy #VALUABLE_CHIP_KINDS
    bne !find-
    rts
!found:
    ldx thiefVictim
    lda thiefChip
    jsr chipCopiesOf
    lda stolenChips,y
    clc
    adc #1
    sta stolenChips,y
    inc thievesHired
    Say("A THIEF HIRED BY THE VAMPIRE ROBS ")
    lda thiefVictim
    jsr sayHunter
    Say(" IN ")
    ldx thiefVictim
    lda hunterCity,x
    jsr sayCity
    Say("! THE ")
    lda thiefChip
    jsr sayChip
    Say(" IS GONE FOR GOOD.")
    Publish(NEWS_DANGER)
    rts

startPlot:
    stx plotStartHunter
    sty plotStartCity
    sta plotStartKind
    tax
    lda plotPointsSpent
    clc
    adc plotCost,x
    sta plotPointsSpent
    lda turn
    clc
    adc #TURNS_BETWEEN_PLOTS
    sta nextPlotTurn
    lda plotStartHunter
    sta lastPlotVictim
    lda plotStartKind
    cmp #PLOT_THIEF
    bne !notThief+
    ldx plotStartHunter
    jmp hireThief
!notThief:
    cmp #PLOT_TRAIL
    bne !mayor+
    sta plotKind
    lda plotStartHunter
    sta plotHunter
    lda plotStartCity
    sta plotCity
    Say("A FALSE TRAIL! ")
    lda plotHunter
    jsr sayHunter
    Say(" MUST HURRY TO ")
    lda plotCity
    jsr sayCity
    Say(".")
    Publish(NEWS_DANGER)
    rts
!mayor:
    sta plotKind
    ldx plotStartHunter
    stx plotHunter
    lda hunterCity,x
    sta plotCity
    lda turn
    clc
    adc #ARREST_TURNS
    sta plotRelease
    Say("THE MAYOR OF ")
    lda plotCity
    jsr sayCity
    Say(" SERVES THE VAMPIRE! ")
    lda plotHunter
    jsr sayHunter
    Say(" IS IN JAIL FOR 4 TURNS. ANOTHER HUNTER CAN FREE HIM BY ARRIVING THERE.")
    Publish(NEWS_DANGER)
    rts

endLure:
    stx endLureHunter
    jsr isLured
    beq !done+
    lda #PLOT_NONE
    sta plotKind
    lda endLureHunter
    jsr sayHunter
    Say(" IS FREE FROM THE FALSE TRAIL.")
    Publish(NEWS_PLAIN)
!done:
    rts

endLureForBits:
    sta endLureBits
    ldx #0
!next:
    lda endLureBits
    and combatantBit,x
    beq !skip+
    stx endLureIndex
    jsr endLure
    ldx endLureIndex
!skip:
    inx
    cpx #HUNTER_COUNT
    bne !next-
    rts

pointToVampireMoves:
    lda turnOfDay
    cmp #DAY_TURNS
    bne !one+
    PointToCitySet(setWithin2, vampireCity)
    rts
!one:
    PointToCitySet(setWithin1, vampireCity)
    rts

vampireCanFeed:
    jsr isNight
    bcc !no+
    lda fedTonight
    bne !no+
    ldx vampireCity
    lda turnedTurn,x
    cmp #NONE
    bne !no+
    lda vampireCity
    jsr hunterBitsInCity
    bne !no+
    sec
    rts
!no:
    clc
    rts

playVampireNight:
    lda actionFeeds
    beq !move+
    jmp feed
!move:
    lda actionCity
    cmp vampireCity
    beq !stay+
    lda actionLeavesGuard
    beq !noGuard+
    jsr canLeaveGuard
    bcc !noGuard+
    jsr leaveGuard
!noGuard:
    lda actionCity
    sta vampireCity
    jsr takeGuardBack
    lda vampireCity
    jsr hunterBitsInCity
    beq !done+
    lda #1
    jmp startEncounter
!stay:
    jsr takeGuardBack
!done:
    rts

canLeaveGuard:
    lda zombieCount
    beq !no+
    ldx vampireCity
    lda guardHp,x
    bne !no+
    lda vampireCity
    jsr hunterBitsInCity
    bne !no+
    sec
    rts
!no:
    clc
    rts

leaveGuard:
    dec zombieCount
    ldx vampireCity
    lda #GUARD_MAX_HP
    sta guardHp,x
    rts

takeGuardBack:
    ldx vampireCity
    lda guardHp,x
    beq !done+
    lda #0
    sta guardHp,x
    inc zombieCount
!done:
    rts

feed:
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !secret+
    PlaySfx(SFX_BITE)
!secret:
    lda #1
    sta fedTonight
    ldx vampireCity
    lda turn
    sta turnedTurn,x
    inc turnedCount
    lda turnedCount
    cmp #CITIES_TO_TURN
    bcc !done+
    lda #RESULT_CITIES_TURNED
    jmp finish
!done:
    rts

submitMoves:
    jsr moverBits
    jsr moveHunters
    jmp resolveMeetings

resolveMeetings:
    jsr activeHunterBits
    sta newcomerBits
    lda foughtThisTurn
    eor #$ff
    and newcomerBits
    sta newcomerBits
    ldx #0
!forget:
    lda newcomerBits
    and combatantBit,x
    beq !nextForget+
    ldy hunterCity,x
    lda guardHp,y
    bne !nextForget+
    lda #0
    sta knownGuard,y
!nextForget:
    inx
    cpx #HUNTER_COUNT
    bne !forget-
    ldx #0
!guard:
    lda newcomerBits
    and combatantBit,x
    beq !nextGuard+
    ldy hunterCity,x
    lda guardHp,y
    beq !nextGuard+
    tya
    jmp startGuardEncounter
!nextGuard:
    inx
    cpx #HUNTER_COUNT
    bne !guard-
    lda vampireCity
    jsr hunterBitsInCity
    beq !quiet+
    lda #0
    jmp startEncounter
!quiet:
    jmp finishTurn

startGuardEncounter:
    sta encounterCity
    tax
    lda #1
    sta knownGuard,x
    lda #PHASE_FIGHTING
    sta phase
    lda #ENCOUNTER_GUARD
    sta encounterKind
    lda #0
    sta encounterAmbush
    lda encounterCity
    jsr hunterBitsInCity
    sta encounterHunters
    lda foughtThisTurn
    eor #$ff
    and encounterHunters
    sta encounterHunters
    jsr endLureForBits
    Say("A ZOMBIE GUARDS ")
    lda encounterCity
    jsr sayCity
    Say("! ")
    lda encounterHunters
    jsr sayHunterList
    Say(" MUST FIGHT IT.")
    Publish(NEWS_DANGER)
    rts

moveHunters:
    sta movingBits
    ldx #0
!move:
    stx movingHunter
    lda movingBits
    and combatantBit,x
    beq !nextMove+
    lda moveTarget,x
    cmp hunterCity,x
    sta hunterCity,x
    beq !stayed+
    jsr freePrisonerIn
!stayed:
    ldx movingHunter
    jsr isLured
    beq !nextMove+
    ldx movingHunter
    lda hunterCity,x
    cmp plotCity
    bne !nextMove+
    jsr endLure
!nextMove:
    ldx movingHunter
    inx
    cpx #HUNTER_COUNT
    bne !move-
    ldx #0
!trail:
    stx movingHunter
    lda movingBits
    and combatantBit,x
    beq !nextTrail+
    jsr lookForTrail
!nextTrail:
    ldx movingHunter
    inx
    cpx #HUNTER_COUNT
    bne !trail-
    jmp spotGuards

freePrisonerIn:
    lda plotKind
    cmp #PLOT_MAYOR
    bne !done+
    ldx movingHunter
    lda hunterCity,x
    cmp plotCity
    bne !done+
    txa
    jsr sayHunter
    Say(" FREES ")
    lda plotHunter
    jsr sayHunter
    Say(" FROM JAIL IN ")
    lda plotCity
    jsr sayCity
    Say(".")
    Publish(NEWS_CLUE)
    ldx plotHunter
    lda combatantBit,x
    ora foughtThisTurn
    sta foughtThisTurn
    lda #PLOT_NONE
    sta plotKind
!done:
    rts

lookForTrail:
    ldx movingHunter
    lda hunterCity,x
    sta trailCity
    cmp vampireCity
    bne *+5
    jmp !done+
    tax
    lda visit,x
    cmp #NONE
    bne *+5
    jmp !done+
    sta trailVisit
    cmp sighting,x
    bne *+5
    jmp !done+
    lda turn
    sec
    sbc trailVisit
    cmp #TRAIL_MEMORY + 1
    bcc *+5
    jmp !done+
    sta trailAge
    lda trailVisit
    sta sighting,x
    lda #1
    sta messageSecret
    lda movingHunter
    jsr sayHunter
    Say(" FINDS A TRAIL IN ")
    lda trailCity
    jsr sayCity
    Say(": THE VAMPIRE WAS HERE ")
    lda trailAge
    bne !ago+
    Say("THIS VERY TURN.")
    jmp !said+
!ago:
    jsr sayNumber
    lda trailAge
    cmp #1
    bne !turns+
    Say(" TURN AGO.")
    jmp !said+
!turns:
    Say(" TURNS AGO.")
!said:
    lda #1
    sta messageSecret
    Publish(NEWS_CLUE)
!done:
    rts

startEncounter:
    sta encounterAmbush
    lda #PHASE_FIGHTING
    sta phase
    lda #ENCOUNTER_VAMPIRE
    sta encounterKind
    lda vampireCity
    sta encounterCity
    sta lastEncounterCity
    jsr hunterBitsInCity
    sta encounterHunters
    jsr endLureForBits
    ldx vampireCity
    lda turn
    sta sighting,x
    sta lastEncounterTurn
    lda encounterAmbush
    beq !found+
    Say("THE VAMPIRE ATTACKS ")
    lda encounterHunters
    jsr sayHunterList
    Say(" IN ")
    jmp !where+
!found:
    lda encounterHunters
    jsr sayHunterList
    Say(" FOUND THE VAMPIRE IN ")
!where:
    lda vampireCity
    jsr sayCity
    Say("!")
    Publish(NEWS_DANGER)
    rts

finishFight:
    lda encounterKind
    cmp #ENCOUNTER_GUARD
    bne !vampireFight+
    jsr settleGuard
    jmp !hunters+
!vampireFight:
    lda fightZombies
    sta zombieCount
    lda #HEALING_AFTER_FIGHT
    sta combatantHealingLeft + VAMPIRE
    lda foughtToday
    ora #%00001000
    sta foughtToday
    jsr spendScare
!hunters:
    ldx #0
!hunter:
    lda encounterHunters
    and combatantBit,x
    beq !nextHunter+
    lda foughtThisTurn
    ora combatantBit,x
    sta foughtThisTurn
    lda foughtToday
    ora combatantBit,x
    sta foughtToday
    lda #HEALING_AFTER_FIGHT
    sta combatantHealingLeft,x
!nextHunter:
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    jsr woundBitten
    lda combatantHp + VAMPIRE
    bne !vampireLives+
    lda #RESULT_VAMPIRE_KILLED
    jmp finish
!vampireLives:
    ldx #0
!dead:
    stx deadIndex
    lda encounterHunters
    and combatantBit,x
    beq !nextDead+
    lda combatantHp,x
    bne !nextDead+
    txa
    jsr sayHunter
    Say(" IS DEAD.")
    Publish(NEWS_DANGER)
!nextDead:
    ldx deadIndex
    inx
    cpx #HUNTER_COUNT
    bne !dead-
    jsr livingHunterBits
    bne !someoneLives+
    lda #RESULT_HUNTERS_DEAD
    jmp finish
!someoneLives:
    jsr livingHunterBits
    and encounterHunters
    sta fleeingBits
    lda fightPresent
    eor #$ff
    and fleeingBits
    sta fleeingBits
    beq !settle+
    lda #PHASE_FLEEING
    sta phase
    rts
!settle:
    jmp settleFight

spendScare:
    lda fightScared
    bne !scared+
    rts
!scared:
    dec scareFightsLeft
    Say("THE VAMPIRE SCARED ")
    lda fightScared
    jsr sayHunterList
    Say(" OUT OF THE FIGHT. HE CAN SCARE IN ")
    lda scareFightsLeft
    jsr sayNumber
    Say(" MORE FIGHT")
    lda scareFightsLeft
    cmp #1
    beq !one+
    Say("S")
!one:
    Say(".")
    Publish(NEWS_DANGER)
    rts

settleGuard:
    ldx encounterCity
    lda fightFoeHp
    beq !destroyed+
    sta guardHp,x
    Say("THE ZOMBIE STILL GUARDS ")
    lda encounterCity
    jsr sayCity
    Say(".")
    Publish(NEWS_PLAIN)
    rts
!destroyed:
    lda #0
    sta guardHp,x
    sta knownGuard,x
    Say("THE ZOMBIE IN ")
    lda encounterCity
    jsr sayCity
    Say(" IS DESTROYED.")
    Publish(NEWS_CLUE)
    rts

submitFlight:
    lda fleeingBits
    jsr moveHunters
    jmp settleFight

settleFight:
    lda #0
    sta fleeingBits
    lda encounterKind
    cmp #ENCOUNTER_GUARD
    bne !vampire+
    jmp resolveMeetings
!vampire:
    lda encounterAmbush
    sta retreatsAfterAmbush
    lda #PHASE_RETREATING
    sta phase
    rts

fillRetreatOptions:
    PointToCitySet(setWithin2, vampireCity)
    jsr copyToDestinations
    lda #0
    sta retreatCity
!next:
    lda retreatCity
    cmp vampireCity
    beq !remove+
    jsr hunterBitsInCity
    beq !keep+
!remove:
    ldx retreatCity
    lda cityByteIndex,x
    tay
    lda cityBitMask,x
    eor #$ff
    and destinationSet,y
    sta destinationSet,y
!keep:
    inc retreatCity
    lda retreatCity
    cmp #CITY_COUNT
    bne !next-
    rts

retreatTo:
    sta vampireCity
    jsr takeGuardBack
    ldx vampireCity
    lda turn
    sta visit,x
    Say("THE VAMPIRE SLIPS AWAY TO A CITY 1 OR 2 ROADS FROM THERE.")
    Publish(NEWS_PLAIN)
    jsr spotGuards
    lda retreatsAfterAmbush
    beq !finish+
    lda #PHASE_MOVING
    sta phase
    rts
!finish:
    jmp finishTurn

finishTurn:
    ldx turn
    lda #1
    sta chronicleValid,x
    lda #NONE
    sta chronicleRegion,x
    lda chronicleOffset,x
    sta chronicleSlot
    jsr activeHunterBits
    sta chronicleActive
    ldx #0
!hunter:
    lda #NONE
    ldy chronicleSlot
    sta chronicleCities,y
    lda chronicleActive
    and combatantBit,x
    beq !inactive+
    lda hunterCity,x
    sta chronicleCities,y
!inactive:
    inc chronicleSlot
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    lda turn
    cmp #LAST_TURN
    bne !goOn+
    lda #RESULT_TIME_UP
    jmp finish
!goOn:
    lda turn
!modulo:
    cmp #ZOMBIE_INTERVAL
    bcc !remainder+
    sbc #ZOMBIE_INTERVAL
    jmp !modulo-
!remainder:
    cmp #0
    bne !noZombie+
    jsr raiseZombie
!noZombie:
    jsr isLastTurnOfNight
    bne !noDawn+
    jsr breakDawn
!noDawn:
    jmp nextTurn

raiseZombie:
    jsr servantCount
    cmp #MAX_ZOMBIES
    bcs !done+
    lda rules
    beq !rise+
    lda turn
    sec
    sbc #ZOMBIE_INTERVAL
    sta zombieSince
    ldx #CITY_COUNT - 1
!fed:
    lda turnedTurn,x
    cmp #NONE
    beq !nextFed+
    cmp zombieSince
    beq !nextFed+
    bcs !rise+
!nextFed:
    dex
    bpl !fed-
!done:
    rts
!rise:
    inc zombieCount
    Say("A ZOMBIE RISES TO SERVE THE VAMPIRE. HE NOW HAS ")
    jsr servantCount
    jsr sayNumber
    Say(".")
    Publish(NEWS_DANGER)
    rts

breakDawn:
    PlaySfx(SFX_DAWN)
    jsr reportVictims
    jsr spreadRumour
    lda rules
    bne !slow+
    ldx #0
!regenerate:
    lda combatantHp,x
    beq !skip+
    stx regenerateIndex
    jsr regenerate
    ldx regenerateIndex
!skip:
    inx
    cpx #VAMPIRE + 1
    bne !regenerate-
    jmp !rested+
!slow:
    lda dayNumber
!dayModulo:
    cmp #HEALING_EVERY_DAYS
    bcc !dayRemainder+
    sbc #HEALING_EVERY_DAYS
    jmp !dayModulo-
!dayRemainder:
    cmp #0
    bne !rested+
    jsr healWounds
!rested:
    lda #0
    sta foughtToday
    sta fedTonight
    rts

reportVictims:
    lda #0
    sta victimCity
!next:
    ldx victimCity
    lda turnedTurn,x
    cmp #NONE
    bne *+5
    jmp !skip+
    lda knownVictim,x
    beq *+5
    jmp !skip+
    lda #1
    sta knownVictim,x
    lda sighting,x
    cmp #NONE
    beq !newer+
    cmp turnedTurn,x
    bcs !keep+
!newer:
    lda turnedTurn,x
    sta sighting,x
!keep:
    Say("DAWN. A VICTIM IS FOUND IN ")
    lda victimCity
    jsr sayCity
    Say(". THE VAMPIRE FED THERE ON THE ")
    ldx victimCity
    lda turnedTurn,x
    sec
    sbc #1
!modulo:
    cmp #TURNS_PER_DAY
    bcc !remainder+
    sbc #TURNS_PER_DAY
    jmp !modulo-
!remainder:
    sec
    sbc #DAY_TURNS
    tax
    lda ordinalLo,x
    sta zpPointer
    lda ordinalHi,x
    sta zpPointer + 1
    jsr sayString
    Say(" TURN OF THE NIGHT.")
    Publish(NEWS_DANGER)
!skip:
    inc victimCity
    lda victimCity
    cmp #CITY_COUNT
    beq *+5
    jmp !next-
    rts

ordinalLo:
    .byte <ordinalFirst, <ordinalSecond, <ordinalThird
ordinalHi:
    .byte >ordinalFirst, >ordinalSecond, >ordinalThird
ordinalFirst:
    .text "1ST"
    .byte $ff
ordinalSecond:
    .text "2ND"
    .byte $ff
ordinalThird:
    .text "3RD"
    .byte $ff

spreadRumour:
    ldx vampireCity
    lda cityRegion,x
    ldx turn
    sta chronicleRegion,x
    tax
    Say("DAWN. RUMOURS SAY THE VAMPIRE IS IN ")
    ldx vampireCity
    lda cityRegion,x
    tax
    lda regionNameLo,x
    sta zpPointer
    lda regionNameHi,x
    sta zpPointer + 1
    jsr sayString
    Say(".")
    Publish(NEWS_CLUE)
    rts

regenerate:
    lda foughtToday
    and combatantBit,x
    bne !done+
    lda combatantInfected,x
    beq !heal+
    lda #0
    sta combatantInfected,x
    rts
!heal:
    lda combatantMaxHp,x
    sta zpDividend
    lda #0
    sta zpDividend + 1
    stx regenerateCombatant
    lda #10
    jsr divide
    ldx regenerateCombatant
    lda combatantHp,x
    clc
    adc zpDividend
    cmp combatantMaxHp,x
    bcc !store+
    lda combatantMaxHp,x
!store:
    sta combatantHp,x
!done:
    rts

healingRoom:
    lda combatantHp,x
    beq !none+
    lda combatantMaxHp,x
    sec
    sbc #1
    sec
    sbc combatantHp,x
    bcc !none+
    cmp combatantHealingLeft,x
    bcc !done+
    lda combatantHealingLeft,x
!done:
    rts
!none:
    lda #0
    rts

healOne:
    jsr healingRoom
    beq !done+
    inc combatantHp,x
    dec combatantHealingLeft,x
!done:
    rts

healWounds:
    lda #NONE
    sta patient
    lda #0
    sta patientNeed
    ldx #0
!next:
    lda combatantHp,x
    beq !skip+
    lda combatantInfected,x
    bne !cure+
    jsr healingRoom
    beq !cure+
    lda combatantMaxHp,x
    sec
    sbc combatantHp,x
    ldy patient
    cpy #NONE
    beq !worse+
    cmp patientNeed
    bcc !cure+
    beq !cure+
!worse:
    sta patientNeed
    stx patient
!cure:
    lda #0
    sta combatantInfected,x
!skip:
    inx
    cpx #HUNTER_COUNT
    bne !next-
    ldx patient
    cpx #NONE
    beq !vampire+
    jsr healOne
    lda patient
    jsr sayHunter
    Say(", THE MOST HURT, HEALS 1 HP.")
    Publish(NEWS_PLAIN)
!vampire:
    ldx #VAMPIRE
    jmp healOne

finish:
    sta result
    lda #PHASE_OVER
    sta phase
    ldx #CITY_COUNT - 1
!reveal:
    lda turnedTurn,x
    cmp #NONE
    beq !skip+
    lda #1
    sta knownVictim,x
!skip:
    dex
    bpl !reveal-
    ldx result
    lda endingLo - 1,x
    sta zpPointer
    lda endingHi - 1,x
    sta zpPointer + 1
    jsr sayString
    lda result
    cmp #RESULT_VAMPIRE_KILLED
    bne !lost+
    Publish(NEWS_CLUE)
    rts
!lost:
    Publish(NEWS_DANGER)
    rts

endingLo:
    .byte <endingKilled, <endingTurned, <endingDead, <endingTime
endingHi:
    .byte >endingKilled, >endingTurned, >endingDead, >endingTime
endingKilled:
    .text "THE VAMPIRE IS DEAD. THE HUNTERS WIN!"
    .byte $ff
endingTurned:
    .text "THE VAMPIRE HAS TURNED 6 CITIES. HE WINS!"
    .byte $ff
endingDead:
    .text "ALL THREE HUNTERS ARE DEAD. THE VAMPIRE WINS!"
    .byte $ff
endingTime:
    .text "THE VAMPIRE SURVIVED ALL 10 DAYS. HE WINS!"
    .byte $ff

chronicleOffset:
    .fill LAST_TURN + 1, i * 3

rules:
    .byte RULES_NEW
humanSide:
    .byte SIDE_HUNTERS

huntStateStart:
turn:
    .byte 0
turnOfDay:
    .byte 0
dayNumber:
    .byte 0
phase:
    .byte 0
result:
    .byte 0
combatantHp:
    .fill 4, 0
combatantMaxHp:
    .fill 4, 0
combatantInfected:
    .fill 4, 0
combatantHealingLeft:
    .fill 4, 0
woundCount:
    .fill HUNTER_COUNT, 0
hunterCity:
    .fill HUNTER_COUNT, 0
vampireCity:
    .byte 0
zombieCount:
    .byte 0
turnedCount:
    .byte 0
foughtThisTurn:
    .byte 0
foughtToday:
    .byte 0
fleeingBits:
    .byte 0
fedTonight:
    .byte 0
plotKind:
    .byte 0
plotHunter:
    .byte 0
plotCity:
    .byte 0
plotRelease:
    .byte 0
plotPointsSpent:
    .byte 0
nextPlotTurn:
    .byte 0
lastPlotVictim:
    .byte 0
thievesHired:
    .byte 0
scareFightsLeft:
    .byte 0
lastEncounterCity:
    .byte 0
lastEncounterTurn:
    .byte 0
retreatsAfterAmbush:
    .byte 0
encounterKind:
    .byte 0
encounterCity:
    .byte 0
encounterHunters:
    .byte 0
encounterAmbush:
    .byte 0
huntStateEnd:

woundTurns:
    .fill HUNTER_COUNT * MAX_WOUNDS, 0
stolenChips:
    .fill HUNTER_COUNT * HUNTER_CHIP_KINDS, 0
turnedTurn:
    .fill CITY_COUNT, 0
knownVictim:
    .fill CITY_COUNT, 0
sighting:
    .fill CITY_COUNT, 0
visit:
    .fill CITY_COUNT, 0
guardHp:
    .fill CITY_COUNT, 0
knownGuard:
    .fill CITY_COUNT, 0
chronicleValid:
    .fill LAST_TURN + 1, 0
chronicleRegion:
    .fill LAST_TURN + 1, 0
chronicleCities:
    .fill (LAST_TURN + 1) * HUNTER_COUNT, 0
moveTarget:
    .fill HUNTER_COUNT, 0
destinationSet:
    .fill 5, 0

actionFeeds:
    .byte 0
actionCity:
    .byte 0
actionLeavesGuard:
    .byte 0

bitsResult:
    .byte 0
bitsCity:
    .byte 0
bitsActive:
    .byte 0
sightDistance:
    .byte 0
sightRange:
    .byte 0
visibleActive:
    .byte 0
visibleResult:
    .byte 0
visibleIndex:
    .byte 0
watchersActive:
    .byte 0
watchersResult:
    .byte 0
watchersIndex:
    .byte 0
spotCity:
    .byte 0
spotWatchers:
    .byte 0
destinationHunter:
    .byte 0
destinationOrigin:
    .byte 0
closestGoal:
    .byte 0
closestDistance:
    .byte 0
closestCity:
    .byte 0
firstDestinationCity:
    .byte 0
defaultHunter:
    .byte 0
bleedHunter:
    .byte 0
bleedLoss:
    .byte 0
woundsLeft:
    .byte 0
woundsKept:
    .byte 0
woundReadIndex:
    .byte 0
newWoundTurns:
    .byte 0
biteHunter:
    .byte 0
biteTurns:
    .byte 0
canPlotKind:
    .byte 0
canPlotHunter:
    .byte 0
copiesHunter:
    .byte 0
copiesChip:
    .byte 0
valuablesHunter:
    .byte 0
valuablesCount:
    .byte 0
valuablesIndex:
    .byte 0
valuablesList:
    .fill VALUABLE_CHIP_KINDS, 0
thiefVictim:
    .byte 0
thiefPick:
    .byte 0
thiefChip:
    .byte 0
plotStartHunter:
    .byte 0
plotStartCity:
    .byte 0
plotStartKind:
    .byte 0
endLureHunter:
    .byte 0
endLureBits:
    .byte 0
endLureIndex:
    .byte 0
newcomerBits:
    .byte 0
movingBits:
    .byte 0
movingHunter:
    .byte 0
trailCity:
    .byte 0
trailVisit:
    .byte 0
trailAge:
    .byte 0
deadIndex:
    .byte 0
retreatCity:
    .byte 0
chronicleSlot:
    .byte 0
chronicleActive:
    .byte 0
zombieSince:
    .byte 0
regenerateIndex:
    .byte 0
regenerateCombatant:
    .byte 0
victimCity:
    .byte 0
patient:
    .byte 0
patientNeed:
    .byte 0
