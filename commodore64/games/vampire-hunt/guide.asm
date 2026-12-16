.const ODDS_START = 32768
.const NORMALIZED_MID = $40
.const NO_DISTANCE = 99

countSetMembers:
    lda #0
    sta setMemberCount
    sta setScanCity
!next:
    lda setScanCity
    jsr isCityInSet
    beq !skip+
    inc setMemberCount
!skip:
    inc setScanCity
    lda setScanCity
    cmp #CITY_COUNT
    bne !next-
    lda setMemberCount
    rts

setMemberAt:
    sta setMemberWanted
    lda #0
    sta setScanCity
!next:
    lda setScanCity
    jsr isCityInSet
    beq !skip+
    lda setMemberWanted
    beq !found+
    dec setMemberWanted
!skip:
    inc setScanCity
    lda setScanCity
    cmp #CITY_COUNT
    bne !next-
!found:
    lda setScanCity
    rts

pickRandomMember:
    jsr countSetMembers
    jsr randomBelow
    jmp setMemberAt

pointToDestinations:
    lda #<destinationSet
    sta zpPointer
    lda #>destinationSet
    sta zpPointer + 1
    rts

chooseLair:
    lda #<setLairs
    sta zpPointer
    lda #>setLairs
    sta zpPointer + 1
    jmp pickRandomMember

roadsToHunters:
    sta zpTemp
    lda #NO_DISTANCE
    sta roadsResult
    ldx #HUNTER_COUNT - 1
!next:
    lda guideVisible
    and combatantBit,x
    beq !skip+
    stx roadsIndex
    lda hunterCity,x
    jsr roadDistanceBetween
    ldx roadsIndex
    cmp roadsResult
    bcs !skip+
    sta roadsResult
!skip:
    dex
    bpl !next-
    lda roadsResult
    rts

isReachableByDay:
    sta reachCity
    ldx #HUNTER_COUNT - 1
!next:
    lda guideVisible
    and combatantBit,x
    beq !skip+
    stx reachIndex
    lda hunterCity,x
    sta setOrigin
    PointToCitySet(setDayMoves, setOrigin)
    lda reachCity
    jsr isCityInSet
    bne !yes+
    ldx reachIndex
!skip:
    dex
    bpl !next-
    clc
    rts
!yes:
    sec
    rts

vampireAppeal:
    sta appealCity
    lda #96
    jsr randomBelow
    sta appealLo
    lda #0
    sta appealHi
    lda appealCity
    jsr hunterBitsInCity
    beq !empty+
    jsr countBits
    cmp #1
    bne !crowd+
    lda combatantHp + VAMPIRE
    cmp #20
    bcc !crowd+
    lda appealLo
    clc
    adc #192
    sta appealLo
    bcc !done+
    inc appealHi
!done:
    rts
!crowd:
    lda appealLo
    sec
    sbc #<640
    sta appealLo
    lda appealHi
    sbc #>640
    sta appealHi
    rts
!empty:
    lda appealCity
    jsr roadsToHunters
    cmp #4
    bcc !near+
    lda #4
!near:
    lsr
    ror zpTemp
    lsr
    ror zpTemp
    sta appealDistanceHi
    lda zpTemp
    and #%11000000
    clc
    adc appealLo
    sta appealLo
    lda appealHi
    adc appealDistanceHi
    sta appealHi
    ldx appealCity
    lda turnedTurn,x
    cmp #NONE
    bne !fed+
    lda appealLo
    clc
    adc #51
    sta appealLo
    bcc !fed+
    inc appealHi
!fed:
    jsr isLastTurnOfNight
    bne !safe+
    lda appealCity
    jsr isReachableByDay
    bcc !safe+
    lda appealLo
    sec
    sbc #96
    sta appealLo
    bcs !safe+
    dec appealHi
!safe:
    rts

pickBestDestination:
    jsr visibleHunterBits
    sta guideVisible
    lda #NONE
    sta bestCity
    lda #0
    sta bestScanCity
!next:
    lda bestScanCity
    jsr isDestination
    beq !skip+
    lda bestScanCity
    jsr vampireAppeal
    lda bestCity
    cmp #NONE
    beq !better+
    lda bestAppealLo
    cmp appealLo
    lda bestAppealHi
    sbc appealHi
    bvc !noOverflow+
    eor #$80
!noOverflow:
    bpl !skip+
!better:
    lda appealLo
    sta bestAppealLo
    lda appealHi
    sta bestAppealHi
    lda bestScanCity
    sta bestCity
!skip:
    inc bestScanCity
    lda bestScanCity
    cmp #CITY_COUNT
    bne !next-
    lda bestCity
    rts

chooseNightAction:
    lda #0
    sta actionFeeds
    sta actionLeavesGuard
    jsr wantsToFeed
    bcc !move+
    lda #1
    sta actionFeeds
    rts
!move:
    jsr pointToVampireMoves
    jsr copyToDestinations
    jsr pickBestDestination
    sta actionCity
    jsr canLeaveGuard
    bcc !done+
    ldx vampireCity
    lda turnedTurn,x
    cmp #NONE
    beq !done+
    jsr random
    cmp #154
    bcs !done+
    lda #1
    sta actionLeavesGuard
!done:
    rts

wantsToFeed:
    jsr vampireCanFeed
    bcc !no+
    lda turnedCount
    cmp #CITIES_TO_TURN - 1
    beq !yes+
    jsr visibleHunterBits
    sta guideVisible
    lda vampireCity
    jsr roadsToHunters
    cmp #2
    bcc !no+
    ldx #205
    jsr isLastTurnOfNight
    bne !chance+
    ldx #51
!chance:
    stx feedChance
    jsr random
    cmp feedChance
    bcs !no+
!yes:
    sec
    rts
!no:
    clc
    rts

chooseRetreat:
    jsr fillRetreatOptions
    jsr pickBestDestination
    cmp #NONE
    bne !done+
    lda vampireCity
!done:
    rts

threatOf:
    stx threatHunter
    lda hunterCity,x
    sta threatCity
    sta zpTemp
    lda vampireCity
    jsr roadDistanceBetween
    sta threatDistance
    lda #0
    sta threatValue
    lda threatDistance
    cmp #4
    bcs !far+
    lda #4
    sec
    sbc threatDistance
    asl
    sta threatValue
!far:
    ldx #HUNTER_COUNT - 1
!other:
    cpx threatHunter
    beq !skip+
    lda guideVisible
    and combatantBit,x
    beq !skip+
    stx threatIndex
    lda threatCity
    sta zpTemp
    lda hunterCity,x
    jsr roadDistanceBetween
    ldx threatIndex
    cmp #2
    bcs !skip+
    lda threatValue
    clc
    adc #3
    sta threatValue
!skip:
    dex
    bpl !other-
    lda threatValue
    rts

choosePlot:
    jsr visibleHunterBits
    sta guideVisible
    lda #NONE
    sta plotChoiceHunter
    lda #0
    sta plotChoiceThreat
    ldx #0
!victim:
    stx plotScanHunter
    lda #PLOT_TRAIL
    jsr canPlot
    bcc !nextVictim+
    ldx plotScanHunter
    jsr threatOf
    ldx plotChoiceHunter
    cpx #NONE
    beq !worse+
    cmp plotChoiceThreat
    bcc !nextVictim+
    beq !nextVictim+
!worse:
    sta plotChoiceThreat
    lda plotScanHunter
    sta plotChoiceHunter
!nextVictim:
    ldx plotScanHunter
    inx
    cpx #HUNTER_COUNT
    bne !victim-
    lda plotChoiceHunter
    cmp #NONE
    bne *+5
    jmp chooseTheft
    lda plotChoiceThreat
    cmp #4
    bcc chooseTheft
    ldx plotChoiceHunter
    lda #PLOT_MAYOR
    jsr canPlot
    bcc !trail+
    lda #PLOT_MAYOR
    ldx plotChoiceHunter
    ldy #NONE
    rts
!trail:
    ldx plotChoiceHunter
    lda hunterCity,x
    sta setOrigin
    PointToCitySet(setLure, setOrigin)
    lda #NONE
    sta plotChoiceCity
    lda #0
    sta plotChoiceDistance
    sta setScanCity
!lure:
    lda setScanCity
    jsr isCityInSet
    beq !nextLure+
    lda setScanCity
    sta zpTemp
    lda vampireCity
    jsr roadDistanceBetween
    ldx plotChoiceCity
    cpx #NONE
    beq !farther+
    cmp plotChoiceDistance
    bcc !nextLure+
    beq !nextLure+
!farther:
    sta plotChoiceDistance
    lda setScanCity
    sta plotChoiceCity
!nextLure:
    inc setScanCity
    lda setScanCity
    cmp #CITY_COUNT
    bne !lure-
    lda plotChoiceCity
    cmp #NONE
    beq chooseTheft
    lda #PLOT_TRAIL
    ldx plotChoiceHunter
    ldy plotChoiceCity
    rts

chooseTheft:
    lda #NONE
    sta plotChoiceHunter
    lda #0
    sta plotChoiceThreat
    ldx #0
!mark:
    stx plotScanHunter
    lda #PLOT_THIEF
    jsr canPlot
    bcc !nextMark+
    ldx plotScanHunter
    jsr countValuables
    ldx plotChoiceHunter
    cpx #NONE
    beq !richer+
    cmp plotChoiceThreat
    bcc !nextMark+
    beq !nextMark+
!richer:
    sta plotChoiceThreat
    lda plotScanHunter
    sta plotChoiceHunter
!nextMark:
    ldx plotScanHunter
    inx
    cpx #HUNTER_COUNT
    bne !mark-
    ldx plotChoiceHunter
    cpx #NONE
    beq !nothing+
    lda #PLOT_THIEF
    ldy #NONE
    rts
!nothing:
    lda #PLOT_NONE
    rts

clearOdds:
    ldx #CITY_COUNT - 1
    lda #0
!next:
    sta oddsLo,x
    sta oddsHi,x
    dex
    bpl !next-
    rts

spreadOdds:
    jsr countSetMembers
    beq !done+
    tax
    lda #<ODDS_START
    sta zpDividend
    lda #>ODDS_START
    sta zpDividend + 1
    txa
    jsr divide
    lda #0
    sta setScanCity
!next:
    lda setScanCity
    jsr isCityInSet
    beq !skip+
    ldx setScanCity
    lda zpDividend
    sta oddsLo,x
    lda zpDividend + 1
    sta oddsHi,x
!skip:
    inc setScanCity
    lda setScanCity
    cmp #CITY_COUNT
    bne !next-
!done:
    rts

estimateOdds:
    jsr clearOdds
    lda #NONE
    sta oddsSightCity
    lda #0
    sta oddsSightTurn
    ldx #CITY_COUNT - 1
!sighting:
    lda sighting,x
    cmp #NONE
    beq !nextSighting+
    ldy oddsSightCity
    cpy #NONE
    beq !newest+
    cmp oddsSightTurn
    bcc !nextSighting+
!newest:
    sta oddsSightTurn
    stx oddsSightCity
!nextSighting:
    dex
    bpl !sighting-
    lda oddsSightCity
    cmp #NONE
    bne !seen+
    lda #0
    sta oddsTurn
    lda #<setLairs
    sta zpPointer
    lda #>setLairs
    sta zpPointer + 1
    jsr spreadOdds
    jmp !replay+
!seen:
    lda oddsSightTurn
    sta oddsTurn
    lda lastEncounterCity
    cmp oddsSightCity
    bne !single+
    lda lastEncounterTurn
    cmp oddsSightTurn
    bne !single+
    PointToCitySet(setWithin2, oddsSightCity)
    jsr copyToDestinations
    ldx oddsSightCity
    lda cityByteIndex,x
    tay
    lda cityBitMask,x
    eor #$ff
    and destinationSet,y
    sta destinationSet,y
    jsr pointToDestinations
    jsr spreadOdds
    jmp !replay+
!single:
    ldx oddsSightCity
    lda #<ODDS_START
    sta oddsLo,x
    lda #>ODDS_START
    sta oddsHi,x
!replay:
    lda oddsTurn
    jsr applyChronicle
!later:
    lda oddsTurn
    cmp turn
    bcs !now+
    inc oddsTurn
    lda oddsTurn
    jsr letVampireMove
    lda oddsTurn
    jsr applyChronicle
    jmp !later-
!now:
    jsr activeHunterBits
    sta knowledgeActive
    ldx #HUNTER_COUNT - 1
!current:
    lda #NONE
    sta knowledgeCities,x
    lda knowledgeActive
    and combatantBit,x
    beq !inactive+
    lda hunterCity,x
    sta knowledgeCities,x
!inactive:
    dex
    bpl !current-
    lda #NONE
    sta knowledgeRegion
    jmp applyKnowledge

applyChronicle:
    tax
    lda chronicleValid,x
    bne !valid+
    rts
!valid:
    lda chronicleRegion,x
    sta knowledgeRegion
    lda chronicleOffset,x
    tay
    ldx #0
!copy:
    lda chronicleCities,y
    sta knowledgeCities,x
    iny
    inx
    cpx #HUNTER_COUNT
    bne !copy-
    jmp applyKnowledge

isKnowledgeAllowed:
    ldx knowledgeCity
    cpx knowledgeCities
    beq !no+
    cpx knowledgeCities + 1
    beq !no+
    cpx knowledgeCities + 2
    beq !no+
    lda knowledgeRegion
    cmp #NONE
    beq !yes+
    cmp cityRegion,x
    bne !no+
!yes:
    sec
    rts
!no:
    clc
    rts

applyKnowledge:
    lda #0
    sta oddsTotal
    sta oddsTotal + 1
    sta oddsTotal + 2
    sta knowledgeCity
!sum:
    jsr isKnowledgeAllowed
    bcc !skipSum+
    lda oddsTotal
    clc
    adc oddsLo,x
    sta oddsTotal
    lda oddsTotal + 1
    adc oddsHi,x
    sta oddsTotal + 1
    bcc !skipSum+
    inc oddsTotal + 2
!skipSum:
    inc knowledgeCity
    lda knowledgeCity
    cmp #CITY_COUNT
    bne !sum-
    lda oddsTotal
    ora oddsTotal + 1
    ora oddsTotal + 2
    bne !filter+
    rts
!filter:
    lda #0
    sta knowledgeCity
!zero:
    jsr isKnowledgeAllowed
    bcs !keep+
    lda #0
    sta oddsLo,x
    sta oddsHi,x
!keep:
    inc knowledgeCity
    lda knowledgeCity
    cmp #CITY_COUNT
    bne !zero-
!normalize:
    lda oddsTotal + 2
    bne !done+
    lda oddsTotal + 1
    cmp #NORMALIZED_MID
    bcs !done+
    asl oddsTotal
    rol oddsTotal + 1
    ldx #CITY_COUNT - 1
!double:
    asl oddsLo,x
    rol oddsHi,x
    dex
    bpl !double-
    jmp !normalize-
!done:
    rts

letVampireMove:
    sec
    sbc #1
!modulo:
    cmp #TURNS_PER_DAY
    bcc !remainder+
    sbc #TURNS_PER_DAY
    jmp !modulo-
!remainder:
    cmp #DAY_TURNS
    bcs !night+
    rts
!night:
    sta moveNightTurn
    ldx #CITY_COUNT - 1
    lda #0
!clear:
    sta movedLo,x
    sta movedHi,x
    dex
    bpl !clear-
    lda #0
    sta moveFrom
!from:
    ldx moveFrom
    lda oddsLo,x
    ora oddsHi,x
    beq !nextFrom+
    lda oddsLo,x
    sta zpDividend
    lda oddsHi,x
    sta zpDividend + 1
    lda moveNightTurn
    cmp #DAY_TURNS
    bne !oneRoad+
    lda within2Count,x
    jsr divide
    PointToCitySet(setWithin2, moveFrom)
    jmp !share+
!oneRoad:
    lda within1Count,x
    jsr divide
    PointToCitySet(setWithin1, moveFrom)
!share:
    lda #0
    sta moveTo
!to:
    lda moveTo
    jsr isCityInSet
    beq !nextTo+
    ldx moveTo
    lda movedLo,x
    clc
    adc zpDividend
    sta movedLo,x
    lda movedHi,x
    adc zpDividend + 1
    sta movedHi,x
!nextTo:
    inc moveTo
    lda moveTo
    cmp #CITY_COUNT
    bne !to-
!nextFrom:
    inc moveFrom
    lda moveFrom
    cmp #CITY_COUNT
    bne !from-
    ldx #CITY_COUNT - 1
!copy:
    lda movedLo,x
    sta oddsLo,x
    lda movedHi,x
    sta oddsHi,x
    dex
    bpl !copy-
    rts

hunterAppeal:
    sta huntAppealCity
    tax
    jsr isNight
    bcc !day+
    lda distanceRowLo,x
    sta zpPointer2
    lda distanceRowHi,x
    sta zpPointer2 + 1
    jmp !sum+
!day:
    lda dayRowLo,x
    sta zpPointer2
    lda dayRowHi,x
    sta zpPointer2 + 1
!sum:
    lda #0
    sta huntAppeal
    sta huntAppeal + 1
    sta huntAppeal + 2
    ldy #CITY_COUNT - 1
!target:
    lda oddsLo,y
    sta huntShareLo
    lda oddsHi,y
    sta huntShareHi
    ora huntShareLo
    beq !nextTarget+
    lda (zpPointer2),y
    cmp #16
    bcs !nextTarget+
    tax
    beq !add+
!shift:
    lsr huntShareHi
    ror huntShareLo
    dex
    bne !shift-
!add:
    lda huntAppeal
    clc
    adc huntShareLo
    sta huntAppeal
    lda huntAppeal + 1
    adc huntShareHi
    sta huntAppeal + 1
    bcc !nextTarget+
    inc huntAppeal + 2
!nextTarget:
    dey
    bpl !target-
    ldx huntAppealCity
    lda huntAppeal
    clc
    adc oddsLo,x
    sta huntAppeal
    lda huntAppeal + 1
    adc oddsHi,x
    sta huntAppeal + 1
    bcc !noCarry+
    inc huntAppeal + 2
!noCarry:
    lda knownGuard,x
    bne !done+
    lda huntAppeal
    clc
    adc guardPenalty
    sta huntAppeal
    lda huntAppeal + 1
    adc guardPenalty + 1
    sta huntAppeal + 1
    bcc !done+
    inc huntAppeal + 2
!done:
    rts

bestHuntingCity:
    stx bestHunter
    jsr estimateOdds
    ldx bestHunter
    jsr destinationsFor
    lda #0
    sta oddsTotal
    sta oddsTotal + 1
    ldx #CITY_COUNT - 1
!total:
    lda oddsTotal
    clc
    adc oddsLo,x
    sta oddsTotal
    lda oddsTotal + 1
    adc oddsHi,x
    sta oddsTotal + 1
    dex
    bpl !total-
    lda oddsTotal
    sta zpDividend
    lda oddsTotal + 1
    sta zpDividend + 1
    lda #10
    jsr divide
    lda zpDividend
    sta guardPenalty
    lda zpDividend + 1
    sta guardPenalty + 1
    lda #NONE
    sta bestCity
    lda #0
    sta bestScanCity
!next:
    lda bestScanCity
    jsr isDestination
    beq !skip+
    lda bestScanCity
    jsr hunterAppeal
    lda bestCity
    cmp #NONE
    beq !better+
    lda bestHuntAppeal
    cmp huntAppeal
    lda bestHuntAppeal + 1
    sbc huntAppeal + 1
    lda bestHuntAppeal + 2
    sbc huntAppeal + 2
    bcs !skip+
!better:
    lda huntAppeal
    sta bestHuntAppeal
    lda huntAppeal + 1
    sta bestHuntAppeal + 1
    lda huntAppeal + 2
    sta bestHuntAppeal + 2
    lda bestScanCity
    sta bestCity
!skip:
    inc bestScanCity
    lda bestScanCity
    cmp #CITY_COUNT
    bne !next-
    lda bestCity
    rts

closestDestinationTo:
    sta zpTemp
    lda #NONE
    sta closestPick
    lda #NO_DISTANCE + 1
    sta closestPickDistance
    lda #0
    sta closestScan
!next:
    lda closestScan
    jsr isDestination
    beq !skip+
    lda closestScan
    jsr roadDistanceBetween
    cmp closestPickDistance
    bcs !skip+
    sta closestPickDistance
    lda closestScan
    sta closestPick
!skip:
    inc closestScan
    lda closestScan
    cmp #CITY_COUNT
    bne !next-
    lda closestPick
    rts

chooseMoves:
    jsr moverBits
    sta guideMovers
    lda #0
    sta guideFree
    ldx #0
!default:
    stx guideIndex
    lda guideMovers
    and combatantBit,x
    beq !nextDefault+
    jsr defaultDestination
    ldx guideIndex
    sta moveTarget,x
    jsr isLured
    bne !nextDefault+
    ldx guideIndex
    lda guideFree
    ora combatantBit,x
    sta guideFree
!nextDefault:
    ldx guideIndex
    inx
    cpx #HUNTER_COUNT
    bne !default-
    lda guideFree
    bne !someone+
    rts
!someone:
    lda #NONE
    sta guideLeader
    ldx #0
!leader:
    lda guideFree
    and combatantBit,x
    beq !nextLeader+
    ldy guideLeader
    cpy #NONE
    beq !stronger+
    lda combatantMaxHp,x
    cmp combatantMaxHp,y
    bcc !nextLeader+
    beq !nextLeader+
!stronger:
    stx guideLeader
!nextLeader:
    inx
    cpx #HUNTER_COUNT
    bne !leader-
    jsr findRescuer
    sta guideRescuer
    lda #0
    sta guideAssigned
    ldx guideRescuer
    cpx #NONE
    beq !noRescue+
    lda plotCity
    sta moveTarget,x
    lda combatantBit,x
    sta guideAssigned
!noRescue:
    lda guideLeader
    cmp guideRescuer
    beq !followers+
    ldx guideLeader
    jsr bestHuntingCity
    ldx guideLeader
    sta moveTarget,x
    lda guideAssigned
    ora combatantBit,x
    sta guideAssigned
!followers:
    ldx #0
!follower:
    stx guideIndex
    lda guideFree
    and combatantBit,x
    beq !nextFollower+
    lda guideAssigned
    and combatantBit,x
    bne !nextFollower+
    jsr destinationsFor
    ldx guideLeader
    lda moveTarget,x
    jsr closestDestinationTo
    ldx guideIndex
    sta moveTarget,x
!nextFollower:
    ldx guideIndex
    inx
    cpx #HUNTER_COUNT
    bne !follower-
    rts

findRescuer:
    lda plotKind
    cmp #PLOT_MAYOR
    beq !prison+
    lda #NONE
    rts
!prison:
    lda #NONE
    sta rescuerFirst
    sta rescuerOther
    ldx #0
!able:
    stx rescuerIndex
    lda guideFree
    and combatantBit,x
    beq !nextAble+
    lda hunterCity,x
    cmp plotCity
    beq !nextAble+
    jsr destinationsFor
    lda plotCity
    jsr isDestination
    beq !nextAble+
    ldx rescuerIndex
    lda rescuerFirst
    cmp #NONE
    bne !haveFirst+
    stx rescuerFirst
!haveFirst:
    cpx guideLeader
    beq !nextAble+
    lda rescuerOther
    cmp #NONE
    bne !nextAble+
    stx rescuerOther
!nextAble:
    ldx rescuerIndex
    inx
    cpx #HUNTER_COUNT
    bne !able-
    lda rescuerOther
    cmp #NONE
    bne !done+
    lda rescuerFirst
!done:
    rts

chooseFlight:
    ldx #0
!hunter:
    stx guideIndex
    lda fleeingBits
    and combatantBit,x
    beq !nextHunter+
    jsr livingHunterBits
    ldx guideIndex
    eor combatantBit,x
    sta flightFriends
    jsr destinationsFor
    lda #NONE
    sta flightPick
    lda #NO_DISTANCE + 1
    sta flightPickDistance
    lda #0
    sta flightScan
!option:
    lda flightScan
    jsr isDestination
    beq !nextOption+
    jsr distanceToFriends
    cmp flightPickDistance
    bcs !nextOption+
    sta flightPickDistance
    lda flightScan
    sta flightPick
!nextOption:
    inc flightScan
    lda flightScan
    cmp #CITY_COUNT
    bne !option-
    ldx guideIndex
    lda flightPick
    sta moveTarget,x
!nextHunter:
    ldx guideIndex
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    rts

distanceToFriends:
    lda flightFriends
    bne !friends+
    lda #0
    rts
!friends:
    lda flightScan
    sta zpTemp
    lda #NO_DISTANCE
    sta flightDistance
    ldx #HUNTER_COUNT - 1
!friend:
    lda flightFriends
    and combatantBit,x
    beq !skip+
    stx flightFriendIndex
    lda hunterCity,x
    jsr roadDistanceBetween
    ldx flightFriendIndex
    cmp flightDistance
    bcs !skip+
    sta flightDistance
!skip:
    dex
    bpl !friend-
    lda flightDistance
    rts

setMemberCount:
    .byte 0
setOrigin:
    .byte 0
bestHunter:
    .byte 0
setScanCity:
    .byte 0
setMemberWanted:
    .byte 0
guideVisible:
    .byte 0
roadsResult:
    .byte 0
roadsIndex:
    .byte 0
reachCity:
    .byte 0
reachIndex:
    .byte 0
appealCity:
    .byte 0
appealLo:
    .byte 0
appealHi:
    .byte 0
appealDistanceHi:
    .byte 0
bestCity:
    .byte 0
bestScanCity:
    .byte 0
bestAppealLo:
    .byte 0
bestAppealHi:
    .byte 0
feedChance:
    .byte 0
threatHunter:
    .byte 0
threatCity:
    .byte 0
threatDistance:
    .byte 0
threatValue:
    .byte 0
threatIndex:
    .byte 0
plotChoiceHunter:
    .byte 0
plotChoiceThreat:
    .byte 0
plotChoiceCity:
    .byte 0
plotChoiceDistance:
    .byte 0
plotScanHunter:
    .byte 0
oddsSightCity:
    .byte 0
oddsSightTurn:
    .byte 0
oddsTurn:
    .byte 0
oddsTotal:
    .fill 3, 0
knowledgeCities:
    .fill HUNTER_COUNT, 0
knowledgeRegion:
    .byte 0
knowledgeCity:
    .byte 0
knowledgeActive:
    .byte 0
moveNightTurn:
    .byte 0
moveFrom:
    .byte 0
moveTo:
    .byte 0
huntAppealCity:
    .byte 0
huntAppeal:
    .fill 3, 0
huntShareLo:
    .byte 0
huntShareHi:
    .byte 0
guardPenalty:
    .word 0
bestHuntAppeal:
    .fill 3, 0
closestPick:
    .byte 0
closestPickDistance:
    .byte 0
closestScan:
    .byte 0
guideMovers:
    .byte 0
guideFree:
    .byte 0
guideIndex:
    .byte 0
guideLeader:
    .byte 0
guideRescuer:
    .byte 0
guideAssigned:
    .byte 0
rescuerFirst:
    .byte 0
rescuerOther:
    .byte 0
rescuerIndex:
    .byte 0
flightFriends:
    .byte 0
flightPick:
    .byte 0
flightPickDistance:
    .byte 0
flightScan:
    .byte 0
flightDistance:
    .byte 0
flightFriendIndex:
    .byte 0
oddsLo:
    .fill CITY_COUNT, 0
oddsHi:
    .fill CITY_COUNT, 0
movedLo:
    .fill CITY_COUNT, 0
movedHi:
    .fill CITY_COUNT, 0
