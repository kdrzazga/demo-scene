.const MESSAGE_CAPACITY = 200
.const SPACE = 32

.macro At(column, row) {
    ldx #column
    ldy #row
    jsr setCursor
}

.macro Ink(color) {
    lda #color
    sta textColor
}

.macro Print(text) {
    jsr printInline
    .text text
    .byte $ff
}

.macro Say(text) {
    jsr sayInline
    .text text
    .byte $ff
}

.macro Publish(color) {
    lda #color
    jsr publish
}

.macro PrintTo(label) {
    lda #<label
    sta zpPointer
    lda #>label
    sta zpPointer + 1
    jsr printString
}

setCursor:
    clc
    txa
    adc screenRowLo,y
    sta zpScreen
    sta zpColor
    lda screenRowHi,y
    adc #0
    sta zpScreen + 1
    clc
    adc #(>COLOR_RAM) - (>SCREEN)
    sta zpColor + 1
    rts

printChar:
    sty printCharY
    ldy textInverse
    beq !plain+
    cmp #64
    bcs !plain+
    ora #FIRST_INVERSE_CHAR
!plain:
    ldy #0
    sta (zpScreen),y
    lda textColor
    sta (zpColor),y
    inc zpScreen
    inc zpColor
    bne !done+
    inc zpScreen + 1
    inc zpColor + 1
!done:
    ldy printCharY
    rts

textInverse:
    .byte 0
printCharY:
    .byte 0

printString:
    ldy #0
!next:
    lda (zpPointer),y
    cmp #$ff
    beq !done+
    jsr printChar
    iny
    bne !next-
!done:
    rts

printInline:
    pla
    sta zpInline
    pla
    sta zpInline + 1
!next:
    inc zpInline
    bne !read+
    inc zpInline + 1
!read:
    ldy #0
    lda (zpInline),y
    cmp #$ff
    beq !done+
    jsr printChar
    jmp !next-
!done:
    lda zpInline + 1
    pha
    lda zpInline
    pha
    rts

printSpaces:
    tax
    beq !done+
!next:
    lda #SPACE
    jsr printChar
    dex
    bne !next-
!done:
    rts

printNumber:
    jsr toDecimal
    ldx #0
!next:
    lda decimalDigits,x
    jsr printChar
    inx
    cpx decimalLength
    bne !next-
    rts

toDecimal:
    ldy #0
    ldx #0
!hundreds:
    cmp #100
    bcc !tens+
    sbc #100
    inx
    bne !hundreds-
!tens:
    pha
    txa
    beq !noHundreds+
    ora #$30
    sta decimalDigits,y
    iny
!noHundreds:
    pla
    ldx #0
!tensLoop:
    cmp #10
    bcc !ones+
    sbc #10
    inx
    bne !tensLoop-
!ones:
    pha
    txa
    bne !printTens+
    cpy #0
    beq !skipTens+
!printTens:
    ora #$30
    sta decimalDigits,y
    iny
!skipTens:
    pla
    ora #$30
    sta decimalDigits,y
    iny
    sty decimalLength
    rts

decimalDigits:
    .fill 3, 0
decimalLength:
    .byte 0

printCityName:
    tax
    lda cityNameLo,x
    sta zpPointer
    lda cityNameHi,x
    sta zpPointer + 1
    jmp printString

printHunterName:
    tax
    lda combatantNameLo,x
    sta zpPointer
    lda combatantNameHi,x
    sta zpPointer + 1
    jmp printString

clearRows:
    stx clearFirstRow
    sty clearRowCount
    ldx #0
    ldy clearFirstRow
    jsr setCursor
!row:
    ldy #39
!column:
    lda #SPACE
    sta (zpScreen),y
    lda textColor
    sta (zpColor),y
    dey
    bpl !column-
    lda zpScreen
    clc
    adc #40
    sta zpScreen
    sta zpColor
    bcc !same+
    inc zpScreen + 1
    inc zpColor + 1
!same:
    dec clearRowCount
    bne !row-
    rts

clearFirstRow:
    .byte 0
clearRowCount:
    .byte 0

sayInline:
    pla
    sta zpInline
    pla
    sta zpInline + 1
!next:
    inc zpInline
    bne !read+
    inc zpInline + 1
!read:
    ldy #0
    lda (zpInline),y
    cmp #$ff
    beq !done+
    jsr sayChar
    jmp !next-
!done:
    lda zpInline + 1
    pha
    lda zpInline
    pha
    rts

sayChar:
    ldx messageLength
    cpx #MESSAGE_CAPACITY
    bcs !full+
    sta messageBuffer,x
    inc messageLength
!full:
    rts

sayString:
    ldy #0
!next:
    lda (zpPointer),y
    cmp #$ff
    beq !done+
    sty sayStringY
    jsr sayChar
    ldy sayStringY
    iny
    bne !next-
!done:
    rts

sayStringY:
    .byte 0

sayCity:
    tax
    lda cityNameLo,x
    sta zpPointer
    lda cityNameHi,x
    sta zpPointer + 1
    jmp sayString

sayHunter:
    tax
    lda combatantNameLo,x
    sta zpPointer
    lda combatantNameHi,x
    sta zpPointer + 1
    jmp sayString

sayShortName:
    tax
    lda shortNameLo,x
    sta zpPointer
    lda shortNameHi,x
    sta zpPointer + 1
    jmp sayString

printShortName:
    tax
    lda shortNameLo,x
    sta zpPointer
    lda shortNameHi,x
    sta zpPointer + 1
    jmp printString

shortNameLo:
    .byte <shortVanHelsing, <nameZdenek, <nameHolmwood, <shortVampire, <shortZombie
shortNameHi:
    .byte >shortVanHelsing, >nameZdenek, >nameHolmwood, >shortVampire, >shortZombie
shortVanHelsing:
    .text "HELSING"
    .byte $ff
shortVampire:
    .text "VAMPIRE"
    .byte $ff
shortZombie:
    .text "ZOMBIE"
    .byte $ff

sayChip:
    tax
    lda chipNameLo,x
    sta zpPointer
    lda chipNameHi,x
    sta zpPointer + 1
    jmp sayString

sayNumber:
    jsr toDecimal
    ldx #0
!next:
    stx sayNumberX
    lda decimalDigits,x
    jsr sayChar
    ldx sayNumberX
    inx
    cpx decimalLength
    bne !next-
    rts

sayNumberX:
    .byte 0

sayHunterList:
    sta sayListBits
    lda #0
    sta sayListIndex
    sta sayListCount
!next:
    ldx sayListIndex
    lda sayListBits
    and combatantBit,x
    beq !skip+
    lda sayListCount
    beq !first+
    Say(" AND ")
!first:
    lda sayListIndex
    jsr sayHunter
    inc sayListCount
!skip:
    inc sayListIndex
    lda sayListIndex
    cmp #HUNTER_COUNT
    bne !next-
    lda sayListCount
    rts

sayListBits:
    .byte 0
sayListIndex:
    .byte 0
sayListCount:
    .byte 0

publish:
    sta publishColor
    lda messageSecret
    beq !shown+
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !shown+
    jmp !finish+
!shown:
    lda #0
    sta wrapStart
!line:
    lda messageLength
    sec
    sbc wrapStart
    beq !finish+
    cmp #41
    bcc !lastLine+
    lda wrapStart
    clc
    adc #40
    tax
!findSpace:
    lda messageBuffer,x
    cmp #SPACE
    beq !found+
    dex
    cpx wrapStart
    bne !findSpace-
    lda wrapStart
    clc
    adc #40
    tax
!found:
    stx wrapEnd
    jsr emitJournalLine
    ldx wrapEnd
    lda messageBuffer,x
    cmp #SPACE
    bne !noSkip+
    inx
!noSkip:
    stx wrapStart
    jmp !line-
!lastLine:
    lda messageLength
    sta wrapEnd
    jsr emitJournalLine
!finish:
    lda #0
    sta messageLength
    sta messageSecret
    rts

showMessageAt:
    sta publishColor
    stx wrapRow
    sty wrapRowCount
    tya
    pha
    Ink(WHITE)
    pla
    tay
    jsr clearRows
    lda #1
    sta wrapToScreen
    lda #0
    sta messageSecret
    lda publishColor
    jsr publish
    lda #0
    sta wrapToScreen
    rts

emitScreenLine:
    lda wrapRowCount
    bne !room+
    rts
!room:
    ldx #0
    ldy wrapRow
    jsr setCursor
    lda publishColor
    sta textColor
    ldx wrapStart
!copy:
    cpx wrapEnd
    beq !done+
    lda messageBuffer,x
    jsr printChar
    inx
    bne !copy-
!done:
    inc wrapRow
    dec wrapRowCount
    rts

emitJournalLine:
    lda wrapToScreen
    bne emitScreenLine
    lda journalTotal
    and #JOURNAL_LINES - 1
    tax
    lda publishColor
    sta journalColor,x
    lda journalLineLo,x
    sta zpPointer3
    lda journalLineHi,x
    sta zpPointer3 + 1
    ldx wrapStart
    ldy #0
!copy:
    cpx wrapEnd
    beq !pad+
    lda messageBuffer,x
    sta (zpPointer3),y
    inx
    iny
    cpy #40
    bne !copy-
!pad:
    cpy #40
    beq !done+
    lda #SPACE
    sta (zpPointer3),y
    iny
    bne !pad-
!done:
    inc journalTotal
    bne !same+
    inc journalTotal + 1
!same:
    rts

drawJournalLine:
    and #JOURNAL_LINES - 1
    tax
    lda journalColor,x
    sta textColor
    lda journalLineLo,x
    sta zpPointer3
    lda journalLineHi,x
    sta zpPointer3 + 1
    ldy #39
!copy:
    lda (zpPointer3),y
    sta (zpScreen),y
    lda textColor
    sta (zpColor),y
    dey
    bpl !copy-
    rts

resetJournal:
    lda #0
    sta journalTotal
    sta journalTotal + 1
    sta journalShown
    sta journalShown + 1
    sta messageLength
    sta messageSecret
    rts

messageBuffer:
    .fill MESSAGE_CAPACITY + 1, 0
messageLength:
    .byte 0
messageSecret:
    .byte 0
publishColor:
    .byte 0
wrapStart:
    .byte 0
wrapEnd:
    .byte 0
wrapToScreen:
    .byte 0
wrapRow:
    .byte 0
wrapRowCount:
    .byte 0
textColor:
    .byte WHITE
journalTotal:
    .word 0
journalShown:
    .word 0
journalColor:
    .fill JOURNAL_LINES, 0
journalLineLo:
    .fill JOURNAL_LINES, <(JOURNAL + i * 40)
journalLineHi:
    .fill JOURNAL_LINES, >(JOURNAL + i * 40)
screenRowLo:
    .fill 25, <(SCREEN + i * 40)
screenRowHi:
    .fill 25, >(SCREEN + i * 40)
combatantNameLo:
    .byte <nameVanHelsing, <nameZdenek, <nameHolmwood, <nameVampire, <nameGuard
combatantNameHi:
    .byte >nameVanHelsing, >nameZdenek, >nameHolmwood, >nameVampire, >nameGuard
combatantBit:
    .byte 1, 2, 4, 8
nameVanHelsing:
    .text "VAN HELSING"
    .byte $ff
nameZdenek:
    .text "ZDENEK"
    .byte $ff
nameHolmwood:
    .text "HOLMWOOD"
    .byte $ff
nameVampire:
    .text "THE VAMPIRE"
    .byte $ff
nameGuard:
    .text "THE ZOMBIE"
    .byte $ff
