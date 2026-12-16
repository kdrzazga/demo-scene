.const FACE_ROWS = 9
.const FACE_WIDTH = 8
.const STATUS_ROW = 20
.const HEALTH_ROW = 21
.const PROMPT_ROW = 22
.const NEWS_ROW = 23
.const CURSOR_SPRITE = 0
.const VAMPIRE_SPRITE = 4
.const FLASH_COLOR = YELLOW

copyBlock:
    ldy #0
    ldx copyLength + 1
    beq !rest+
!page:
    lda (zpCopySource),y
    sta (zpCopyTarget),y
    iny
    bne !page-
    inc zpCopySource + 1
    inc zpCopyTarget + 1
    dex
    bne !page-
!rest:
    ldx copyLength
    beq !done+
!byte:
    lda (zpCopySource),y
    sta (zpCopyTarget),y
    iny
    dex
    bne !byte-
!done:
    rts

fillBlock:
    sta fillValue
    ldy #0
    ldx copyLength + 1
    beq !rest+
!page:
    lda fillValue
    sta (zpCopyTarget),y
    iny
    bne !page-
    inc zpCopyTarget + 1
    dex
    bne !page-
!rest:
    ldx copyLength
    beq !done+
!byte:
    lda fillValue
    sta (zpCopyTarget),y
    iny
    dex
    bne !byte-
!done:
    rts

.macro Copy(source, target, length) {
    lda #<source
    sta zpCopySource
    lda #>source
    sta zpCopySource + 1
    lda #<target
    sta zpCopyTarget
    lda #>target
    sta zpCopyTarget + 1
    lda #<length
    sta copyLength
    lda #>length
    sta copyLength + 1
    jsr copyBlock
}

.macro Fill(target, length, value) {
    lda #<target
    sta zpCopyTarget
    lda #>target
    sta zpCopyTarget + 1
    lda #<length
    sta copyLength
    lda #>length
    sta copyLength + 1
    lda #value
    jsr fillBlock
}

storeMap:
    Copy(BITMAP, MAP_STORE, FACE_ROWS * 320)
    Copy(MAP_COLORS_SOURCE, MAP_STORE_SCREEN, MAP_ROWS * 80)
    rts

installFont:
    lda #$33
    sta $01
    Copy($d000, CHARSET, 512)
    lda #$35
    sta $01
    ldx #0
!invert:
    lda CHARSET,x
    eor #$ff
    sta CHARSET + FIRST_INVERSE_CHAR * 8,x
    lda CHARSET + $100,x
    eor #$ff
    sta CHARSET + FIRST_INVERSE_CHAR * 8 + $100,x
    inx
    bne !invert-
    rts

initVideo:
    lda $dd02
    ora #%00000011
    sta $dd02
    lda $dd00
    and #%11111100
    ora #VIC_BANK_BITS
    sta $dd00
    lda #D016_MULTICOLOR
    sta $d016
    lda #BLACK
    sta $d020
    sta $d021
    lda #ORANGE
    sta $d022
    lda #BLUE
    sta $d023
    lda #0
    sta $d015
    sta $d017
    sta $d01d
    sta $d01b
    lda #%00011110
    sta $d01c
    lda #BLACK
    sta $d025
    lda #WHITE
    sta $d026
    ldx #4
!sprite:
    txa
    clc
    adc #FIRST_SPRITE_POINTER
    sta SPRITE_POINTERS,x
    lda spriteColor,x
    sta $d027,x
    dex
    bpl !sprite-
    rts

spriteColor:
    .byte WHITE, YELLOW, CYAN, LIGHT_GREEN, RED

clearScreen:
    Fill(SCREEN, 1000, SPACE)
    Fill(COLOR_RAM, 1000, WHITE)
    lda #0
    sta $d015
    rts

clearFaceArea:
    Fill(BITMAP, FACE_ROWS * 320, 0)
    rts

drawFace:
    stx faceColumn
    tax
    lda faceDataLo,x
    sta zpCopySource
    lda faceDataHi,x
    sta zpCopySource + 1
    lda #0
    sta faceRow
!bitmapRow:
    ldx faceRow
    lda bitmapRowLo,x
    sta zpCopyTarget
    lda bitmapRowHi,x
    sta zpCopyTarget + 1
    lda faceColumn
    asl
    asl
    asl
    clc
    adc zpCopyTarget
    sta zpCopyTarget
    bcc !same+
    inc zpCopyTarget + 1
!same:
    ldy #FACE_WIDTH * 8 - 1
!copy:
    lda (zpCopySource),y
    sta (zpCopyTarget),y
    dey
    bpl !copy-
    lda zpCopySource
    clc
    adc #FACE_WIDTH * 8
    sta zpCopySource
    bcc !next+
    inc zpCopySource + 1
!next:
    inc faceRow
    lda faceRow
    cmp #FACE_ROWS
    bne !bitmapRow-
    lda #0
    sta faceRow
!screenRow:
    ldx faceColumn
    ldy faceRow
    jsr setCursor
    ldy #FACE_WIDTH - 1
!colors:
    lda (zpCopySource),y
    sta (zpScreen),y
    dey
    bpl !colors-
    lda zpCopySource
    clc
    adc #FACE_WIDTH
    sta zpCopySource
    bcc !next2+
    inc zpCopySource + 1
!next2:
    inc faceRow
    lda faceRow
    cmp #FACE_ROWS
    bne !screenRow-
    lda #0
    sta faceRow
!colorRow:
    ldx faceColumn
    ldy faceRow
    jsr setCursor
    ldy #FACE_WIDTH - 1
!ram:
    lda (zpCopySource),y
    sta (zpColor),y
    dey
    bpl !ram-
    lda zpCopySource
    clc
    adc #FACE_WIDTH
    sta zpCopySource
    bcc !next3+
    inc zpCopySource + 1
!next3:
    inc faceRow
    lda faceRow
    cmp #FACE_ROWS
    bne !colorRow-
    rts

greyFace:
    stx faceColumn
    lda #0
    sta faceRow
!row:
    ldx faceColumn
    ldy faceRow
    jsr setCursor
    ldy #FACE_WIDTH - 1
!cell:
    lda (zpScreen),y
    pha
    lsr
    lsr
    lsr
    lsr
    tax
    lda greyShade,x
    asl
    asl
    asl
    asl
    sta greyUpper
    pla
    and #$0f
    tax
    lda greyShade,x
    ora greyUpper
    sta (zpScreen),y
    lda (zpColor),y
    and #$0f
    tax
    lda greyShade,x
    sta (zpColor),y
    dey
    bpl !cell-
    inc faceRow
    lda faceRow
    cmp #FACE_ROWS
    bne !row-
    rts

greyShade:
    .byte BLACK, LIGHT_GREY, DARK_GREY, GREY, DARK_GREY, DARK_GREY, DARK_GREY, LIGHT_GREY
    .byte GREY, DARK_GREY, GREY, DARK_GREY, GREY, LIGHT_GREY, GREY, LIGHT_GREY

drawPortraitRow:
    jsr clearFaceArea
    lda #0
    ldx #1
    jsr drawFace
    lda #1
    ldx #11
    jsr drawFace
    lda #2
    ldx #21
    jsr drawFace
    lda #3
    ldx #31
    jmp drawFace

setSpritePosition:
    stx spriteNumber
    txa
    asl
    tay
    lda spriteXLo
    sta $d000,y
    lda spriteY
    sta $d001,y
    ldx spriteNumber
    lda combatantBitWide,x
    eor #$ff
    and $d010
    ldy spriteXHi
    beq !low+
    ora combatantBitWide,x
!low:
    sta $d010
    rts

showSprite:
    lda combatantBitWide,x
    ora $d015
    sta $d015
    rts

hideSprite:
    lda combatantBitWide,x
    eor #$ff
    and $d015
    sta $d015
    rts

combatantBitWide:
    .byte 1, 2, 4, 8, 16, 32, 64, 128

placeSpriteAtCity:
    stx placeSprite
    tax
    lda citySpriteXLo,x
    clc
    adc placeOffsetX
    sta spriteXLo
    lda citySpriteXHi,x
    adc placeOffsetXHi
    sta spriteXHi
    lda citySpriteY,x
    clc
    adc placeOffsetY
    sta spriteY
    ldx placeSprite
    jsr setSpritePosition
    ldx placeSprite
    jmp showSprite

placeCursor:
    ldx #0
    stx placeOffsetX
    stx placeOffsetXHi
    stx placeOffsetY
    ldx #CURSOR_SPRITE
    jmp placeSpriteAtCity

placeTokens:
    ldx #0
!hunter:
    stx tokenIndex
    lda combatantHp,x
    beq !hide+
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !shown+
    lda phase
    cmp #PHASE_OVER
    beq !shown+
    ldx tokenIndex
    jsr seesHunter
    bcc !hide+
!shown:
    ldx tokenIndex
    lda tokenOffsetX,x
    sta placeOffsetX
    lda tokenOffsetXHi,x
    sta placeOffsetXHi
    lda #$fd
    sta placeOffsetY
    lda hunterCity,x
    inx
    jsr placeSpriteAtCity
    jmp !next+
!hide:
    ldx tokenIndex
    inx
    jsr hideSprite
!next:
    ldx tokenIndex
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    lda humanSide
    cmp #SIDE_VAMPIRE
    beq !vampire+
    lda phase
    cmp #PHASE_OVER
    beq !vampire+
    ldx #VAMPIRE_SPRITE
    jmp hideSprite
!vampire:
    lda vampireCity
    cmp #NONE
    bne !place+
    ldx #VAMPIRE_SPRITE
    jmp hideSprite
!place:
    lda #0
    sta placeOffsetX
    sta placeOffsetXHi
    lda #$fd
    sta placeOffsetY
    lda vampireCity
    ldx #VAMPIRE_SPRITE
    jmp placeSpriteAtCity

tokenOffsetX:
    .byte $fa, 0, 6
tokenOffsetXHi:
    .byte $ff, 0, 0

cityStateColor:
    tax
    lda humanSide
    cmp #SIDE_VAMPIRE
    beq !vampireView+
    lda knownVictim,x
    bne !victim+
    lda knownGuard,x
    bne !guard+
    jmp !plot+
!vampireView:
    lda turnedTurn,x
    cmp #NONE
    bne !victim+
    lda guardHp,x
    bne !guard+
!plot:
    lda plotKind
    beq !trail+
    cmp #PLOT_THIEF
    beq !trail+
    cpx plotCity
    bne !trail+
    lda #ORANGE
    rts
!trail:
    lda humanSide
    cmp #SIDE_VAMPIRE
    beq !plain+
    lda sighting,x
    cmp #NONE
    beq !plain+
    sta zpTemp
    lda turn
    sec
    sbc zpTemp
    cmp #TRAIL_MEMORY + 1
    bcs !plain+
    lda #CYAN
    rts
!plain:
    lda #WHITE
    rts
!victim:
    lda #BLACK
    rts
!guard:
    lda #PURPLE
    rts

colourCities:
    lda #0
    sta colourCity
!next:
    lda colourCity
    jsr cityStateColor
    jsr paintCity
    inc colourCity
    lda colourCity
    cmp #CITY_COUNT
    bne !next-
    rts

paintCity:
    ldx colourCity
    ldy cityColorLo,x
    sty zpPointer3
    ldy cityColorHi,x
    sty zpPointer3 + 1
    ldy #0
    sta (zpPointer3),y
    rts

flashCandidates:
    lda #0
    sta colourCity
!next:
    lda colourCity
    jsr isDestination
    beq !skip+
    lda colourCity
    jsr cityStateColor
    ldx flashPhase
    beq !paint+
    lda #FLASH_COLOR
!paint:
    jsr paintCity
!skip:
    inc colourCity
    lda colourCity
    cmp #CITY_COUNT
    bne !next-
    rts

mapBackground:
    jsr isNight
    lda #LIGHT_BLUE
    bcc !day+
    lda #BLUE
!day:
    sta bitmapBackground
    rts

showMapScreen:
    jsr mapBackground
    lda #0
    sta $d015
    Copy(MAP_STORE, BITMAP, FACE_ROWS * 320)
    Copy(MAP_STORE_SCREEN, SCREEN, MAP_ROWS * 40)
    Copy(MAP_STORE_COLOR, COLOR_RAM, MAP_ROWS * 40)
    Ink(WHITE)
    ldx #STATUS_ROW
    ldy #5
    jsr clearRows
    lda #STATUS_ROW
    jsr setSplitLayout
    jmp refreshMap

refreshMap:
    jsr mapBackground
    lda bitmapBackground
    sta topBackground
    jsr colourCities
    jsr placeTokens
    jsr drawStatus
    jmp drawLatestNews

drawStatus:
    Ink(WHITE)
    ldx #STATUS_ROW
    ldy #2
    jsr clearRows
    At(0, STATUS_ROW)
    Ink(WHITE)
    Print("DAY ")
    lda dayNumber
    jsr printNumber
    jsr isNight
    bcs !night+
    Ink(YELLOW)
    Print(" DAYTIME ")
    lda turnOfDay
    jmp !partNumber+
!night:
    Ink(YELLOW)
    Print(" NIGHT ")
    lda turnOfDay
    sec
    sbc #DAY_TURNS
!partNumber:
    clc
    adc #1
    jsr printNumber
    Ink(WHITE)
    Print("  TURN ")
    lda turn
    jsr printNumber
    Print("/60  ")
    Ink(YELLOW)
    Print("VICTIMS ")
    jsr visibleVictimCount
    jsr printNumber
    Print("/6")
    At(0, HEALTH_ROW)
    ldx #0
!hunter:
    stx statusHunter
    lda hunterInk,x
    sta textColor
    lda hunterInitialsLo,x
    sta zpPointer
    lda hunterInitialsHi,x
    sta zpPointer + 1
    jsr printString
    ldx statusHunter
    lda combatantHp,x
    bne !alive+
    Print("--")
    jmp !spacing+
!alive:
    jsr printNumber
!spacing:
    lda #SPACE
    jsr printChar
    ldx statusHunter
    lda woundCount,x
    beq !notBleeding+
    lda #RED
    sta textColor
    lda #PIP_CHAR
    jsr printChar
    jmp !nextHunter+
!notBleeding:
    lda #SPACE
    jsr printChar
!nextHunter:
    ldx statusHunter
    inx
    cpx #HUNTER_COUNT
    bne !hunter-
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !done+
    Ink(RED)
    Print("YOU ")
    lda combatantHp + VAMPIRE
    jsr printNumber
    Ink(GREEN)
    Print(" ZOMBIES ")
    jsr servantCount
    jsr printNumber
!done:
    rts

hunterInk:
    .byte YELLOW, CYAN, YELLOW
hunterInitialsLo:
    .byte <initialsVanHelsing, <initialsZdenek, <initialsHolmwood
hunterInitialsHi:
    .byte >initialsVanHelsing, >initialsZdenek, >initialsHolmwood
initialsVanHelsing:
    .text "VH "
    .byte $ff
initialsZdenek:
    .text "ZD "
    .byte $ff
initialsHolmwood:
    .text "HW "
    .byte $ff

visibleVictimCount:
    lda humanSide
    cmp #SIDE_VAMPIRE
    bne !known+
    lda turnedCount
    rts
!known:
    lda #0
    ldx #CITY_COUNT - 1
!next:
    ldy knownVictim,x
    beq !skip+
    clc
    adc #1
!skip:
    dex
    bpl !next-
    rts

clearPrompt:
    Ink(WHITE)
    ldx #PROMPT_ROW
    ldy #1
    jsr clearRows
    At(0, PROMPT_ROW)
    rts

drawLatestNews:
    Ink(WHITE)
    ldx #NEWS_ROW
    ldy #2
    jsr clearRows
    lda journalTotal + 1
    bne !two+
    lda journalTotal
    beq !done+
    cmp #1
    beq !one+
!two:
    lda journalTotal
    sec
    sbc #2
    sta newsLine
    jsr drawNewsLineAtTop
    lda journalTotal
    sec
    sbc #1
    jmp drawNewsLineAtBottom
!one:
    lda #0
    jmp drawNewsLineAtTop
!done:
    rts

drawNewsLineAtTop:
    pha
    ldx #0
    ldy #NEWS_ROW
    jsr setCursor
    pla
    jmp drawJournalLine

drawNewsLineAtBottom:
    pha
    ldx #0
    ldy #NEWS_ROW + 1
    jsr setCursor
    pla
    jmp drawJournalLine

showNews:
    lda journalTotal
    sec
    sbc journalShown
    sta newsRemaining
    lda journalTotal + 1
    sbc journalShown + 1
    bne !page+
    lda newsRemaining
    cmp #3
    bcs !page+
    lda journalTotal
    sta journalShown
    lda journalTotal + 1
    sta journalShown + 1
    jmp drawLatestNews
!page:
    Ink(WHITE)
    ldx #NEWS_ROW
    ldy #2
    jsr clearRows
    lda journalShown
    jsr drawNewsLineAtTop
    lda journalShown
    clc
    adc #1
    jsr drawNewsLineAtBottom
    lda journalShown
    clc
    adc #2
    sta journalShown
    bcc !same+
    inc journalShown + 1
!same:
    jsr clearPrompt
    Ink(YELLOW)
    Print("MORE NEWS - PRESS FIRE")
    jsr waitForFire
    jmp showNews

showJournal:
    lda #0
    sta $d015
    jsr setTextLayout
    jsr clearScreen
    lda #0
    sta journalScroll
!draw:
    Ink(WHITE)
    ldx #0
    ldy #24
    jsr clearRows
    lda #0
    sta journalRow
!row:
    lda journalTotal + 1
    bne !full+
    lda journalTotal
    cmp #JOURNAL_LINES
    bcs !full+
    sta journalAvailable
    jmp !counted+
!full:
    lda #JOURNAL_LINES
    sta journalAvailable
!counted:
    lda journalAvailable
    sec
    sbc #24
    bcs !enough+
    lda #0
!enough:
    sec
    sbc journalScroll
    bcs !first+
    lda #0
!first:
    clc
    adc journalRow
    cmp journalAvailable
    bcs !nextRow+
    sta journalLine
    lda journalTotal
    sec
    sbc journalAvailable
    clc
    adc journalLine
    pha
    ldx #0
    ldy journalRow
    jsr setCursor
    pla
    jsr drawJournalLine
!nextRow:
    inc journalRow
    lda journalRow
    cmp #24
    bne !row-
    At(0, 24)
    Ink(YELLOW)
    Print("JOURNAL  UP/DOWN SCROLL  FIRE TO RETURN ")
!wait:
    jsr pollInput
    lda inputPressed
    and #INPUT_FIRE
    bne !leave+
    lda keyPressed
    cmp #KEY_J
    beq !leave+
    lda inputPressed
    and #INPUT_UP
    beq !notUp+
    lda journalScroll
    cmp #JOURNAL_LINES - 24
    bcs !wait-
    inc journalScroll
    jmp !draw-
!notUp:
    lda inputPressed
    and #INPUT_DOWN
    beq !wait-
    lda journalScroll
    beq !wait-
    dec journalScroll
    jmp !draw-
!leave:
    jsr waitForRelease
    jmp showMapScreen

faceColumn:
    .byte 0
faceRow:
    .byte 0
greyUpper:
    .byte 0
fillValue:
    .byte 0
copyLength:
    .word 0
spriteNumber:
    .byte 0
spriteXLo:
    .byte 0
spriteXHi:
    .byte 0
spriteY:
    .byte 0
placeSprite:
    .byte 0
placeOffsetX:
    .byte 0
placeOffsetXHi:
    .byte 0
placeOffsetY:
    .byte 0
tokenIndex:
    .byte 0
colourCity:
    .byte 0
flashPhase:
    .byte 0
statusHunter:
    .byte 0
newsLine:
    .byte 0
newsRemaining:
    .byte 0
journalScroll:
    .byte 0
journalRow:
    .byte 0
journalAvailable:
    .byte 0
journalLine:
    .byte 0
bitmapRowLo:
    .fill 25, <(BITMAP + i * 320)
bitmapRowHi:
    .fill 25, >(BITMAP + i * 320)
faceDataLo:
    .fill 5, <(faces + i * FACE_BYTES)
faceDataHi:
    .fill 5, >(faces + i * FACE_BYTES)
