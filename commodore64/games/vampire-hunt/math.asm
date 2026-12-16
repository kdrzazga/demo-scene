random:
    lda zpRandom + 1
    lsr
    lda zpRandom
    ror
    eor zpRandom + 1
    sta zpRandom + 1
    ror
    eor zpRandom
    sta zpRandom
    eor zpRandom + 1
    sta zpRandom + 1
    rts

randomBelow:
    sta zpMultiplier
    jsr random
    jsr multiply
    lda zpProduct + 1
    rts

multiply:
    sta zpMultiplicand
    lda #0
    ldx #8
    lsr zpMultiplier
!step:
    bcc !skip+
    clc
    adc zpMultiplicand
!skip:
    ror
    ror zpMultiplier
    dex
    bne !step-
    sta zpProduct + 1
    lda zpMultiplier
    sta zpProduct
    rts

divide:
    sta zpDivisor
    lda #0
    ldx #16
!step:
    asl zpDividend
    rol zpDividend + 1
    rol
    bcs !subtract+
    cmp zpDivisor
    bcc !next+
!subtract:
    sbc zpDivisor
    inc zpDividend
!next:
    dex
    bne !step-
    sta zpRemainder
    rts

cityBit:
    tax
    lda cityByteIndex,x
    tay
    lda cityBitMask,x
    rts

isCityInSet:
    jsr cityBit
    and (zpPointer),y
    rts

addCityToSet:
    jsr cityBit
    ora (zpPointer),y
    sta (zpPointer),y
    rts

pointToSet:
    tax
    lda setOffset,x
    clc
    adc zpPointer
    sta zpPointer
    bcc !done+
    inc zpPointer + 1
!done:
    rts

.macro PointToCitySet(table, city) {
    lda #<table
    sta zpPointer
    lda #>table
    sta zpPointer + 1
    lda city
    jsr pointToSet
}

roadDistanceBetween:
    tax
    lda distanceRowLo,x
    sta zpPointer2
    lda distanceRowHi,x
    sta zpPointer2 + 1
    ldy zpTemp
    lda (zpPointer2),y
    rts

dayDistanceBetween:
    tax
    lda dayRowLo,x
    sta zpPointer2
    lda dayRowHi,x
    sta zpPointer2 + 1
    ldy zpTemp
    lda (zpPointer2),y
    rts

cityByteIndex:
    .fill CITY_COUNT, i / 8
cityBitMask:
    .fill CITY_COUNT, 1 << (i & 7)
setOffset:
    .fill CITY_COUNT + 1, i * 5
distanceRowLo:
    .fill CITY_COUNT, <(roadDistance + i * CITY_COUNT)
distanceRowHi:
    .fill CITY_COUNT, >(roadDistance + i * CITY_COUNT)
dayRowLo:
    .fill CITY_COUNT, <(dayDistance + i * CITY_COUNT)
dayRowHi:
    .fill CITY_COUNT, >(dayDistance + i * CITY_COUNT)
