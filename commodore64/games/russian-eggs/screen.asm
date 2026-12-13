.encoding "screencode_mixed"

.var playfieldChars = List()
.var playfieldColors = List()
.for (var i = 0; i < 1000; i++) {
    .eval playfieldChars.add(CH_SPACE)
    .eval playfieldColors.add(WHITE)
}

.macro @PlaceChar(row, column, character, color) {
    .eval playfieldChars.set(row * SCREEN_COLUMNS + column, character)
    .eval playfieldColors.set(row * SCREEN_COLUMNS + column, color)
}

.var henColors = List().add(WHITE, YELLOW, WHITE, YELLOW, WHITE).lock()

.for (var i = 0; i < 14; i++) PlaceChar(1 + mod(i * 7, 2) + 7 * mod(i, 2), mod(i * 17 + 3, 40), CH_STAR, CYAN)

.for (var lane = 0; lane < HEN_COUNT; lane++) {
    .for (var row = 0; row < 3; row++) {
        .for (var column = 0; column < 4; column++) {
            PlaceChar(HEN_ROW + row, 2 + lane * 6 + column, CH_HEN + row * 4 + column, MULTICOLOR + henColors.get(lane))
        }
    }
}
.for (var column = 1; column < 31; column++) PlaceChar(PERCH_ROW, column, CH_PERCH, YELLOW)
.for (var row = PERCH_ROW + 1; row < GRASS_ROW; row++) PlaceChar(row, 0, CH_POST, YELLOW)
.for (var row = PERCH_ROW + 1; row < GRASS_ROW; row++) PlaceChar(row, 31, CH_POST, YELLOW)
PlaceChar(PERCH_ROW, 0, CH_PERCH, YELLOW)
PlaceChar(PERCH_ROW, 31, CH_PERCH, YELLOW)

.for (var row = 0; row < 4; row++) {
    .var roofTop = 14
    .var leftEdge = 10 - row
    .var rightEdge = 11 + row
    .var leftChar = CH_ROOF_LEFT
    .var middleChar = CH_ROOF
    .var rightChar = CH_ROOF_RIGHT
    .if (row == 3) {
        .eval leftChar = CH_EAVES_LEFT
        .eval middleChar = CH_EAVES
        .eval rightChar = CH_EAVES_RIGHT
    }
    PlaceChar(roofTop + row, leftEdge, leftChar, MULTICOLOR + PURPLE)
    PlaceChar(roofTop + row, rightEdge, rightChar, MULTICOLOR + PURPLE)
    .for (var column = leftEdge + 1; column < rightEdge; column++) {
        PlaceChar(roofTop + row, column, middleChar, MULTICOLOR + PURPLE)
    }
}
.for (var row = 18; row < GRASS_ROW; row++) {
    PlaceChar(row, 8, CH_LOG_LEFT, MULTICOLOR + YELLOW)
    PlaceChar(row, 13, CH_LOG_RIGHT, MULTICOLOR + YELLOW)
    .for (var column = 9; column < 13; column++) PlaceChar(row, column, CH_LOG, MULTICOLOR + YELLOW)
}
PlaceChar(19, 9, CH_WINDOW, MULTICOLOR + YELLOW)
PlaceChar(20, 9, CH_WINDOW, MULTICOLOR + YELLOW)
PlaceChar(19, 12, CH_WINDOW, MULTICOLOR + YELLOW)
PlaceChar(20, 12, CH_WINDOW, MULTICOLOR + YELLOW)

.for (var tree = 0; tree < 2; tree++) {
    .var trunkColumn = 21 + tree * 6
    .for (var row = 14 + tree; row < GRASS_ROW; row++) PlaceChar(row, trunkColumn, CH_TRUNK, MULTICOLOR + WHITE)
    .for (var row = 0; row < 4; row++) {
        .var spread = 1
        .if (row == 0) .eval spread = 0
        .for (var column = trunkColumn - spread; column <= trunkColumn + spread; column++) {
            PlaceChar(12 + tree + row, column, CH_LEAVES, GREEN)
        }
    }
}

.for (var row = 0; row < 4; row++) {
    .for (var column = 0; column < 6; column++) {
        PlaceChar(CART_ROW + row, CART_COLUMN + column, CH_CART + row * 6 + column, MULTICOLOR + YELLOW)
    }
}
.for (var column = 0; column < SCREEN_COLUMNS; column++) {
    PlaceChar(GRASS_ROW, column, CH_GRASS, GREEN)
    PlaceChar(GRASS_ROW + 1, column, CH_SOIL, GREEN)
}

.macro PrintAt(text, row, column, color) {
    lda #<text
    ldx #>text
    ldy #color
    sty textColor
    jsr setText
    lda #<(SCREEN + row * SCREEN_COLUMNS + column)
    ldx #>(SCREEN + row * SCREEN_COLUMNS + column)
    jsr printText
}

setText:
    sta zpText
    stx zpText + 1
    rts

printText:
    sta zpScreen
    sta zpColor
    stx zpScreen + 1
    txa
    clc
    adc #>(COLOR_RAM - SCREEN)
    sta zpColor + 1
    ldy #0
!next:
    lda (zpText),y
    cmp #TEXT_END
    beq !done+
    sta (zpScreen),y
    lda textColor
    sta (zpColor),y
    iny
    bne !next-
!done:
    rts

drawPlayfield:
    ldx #0
!copy:
    .for (var page = 0; page < 3; page++) {
        lda playfieldCharData + page * $100,x
        sta SCREEN + page * $100,x
        lda playfieldColorData + page * $100,x
        sta COLOR_RAM + page * $100,x
    }
    lda playfieldCharData + $2e8,x
    sta SCREEN + $2e8,x
    lda playfieldColorData + $2e8,x
    sta COLOR_RAM + $2e8,x
    inx
    bne !copy-
    PrintAt(scoreText, 0, 0, WHITE)
    PrintAt(bestText, 0, 13, CYAN)
    PrintAt(basketText, 0, 25, YELLOW)
    rts

drawMessageBox:
    ldx #SCREEN_COLUMNS - 1
!column:
    lda #CH_SPACE
    .for (var row = MESSAGE_ROW; row < MESSAGE_ROW + MESSAGE_ROWS; row++) {
        sta SCREEN + row * SCREEN_COLUMNS,x
    }
    dex
    bpl !column-
    rts

drawTitle:
    jsr drawMessageBox
    PrintAt(presentsText, MESSAGE_ROW, 4, CYAN)
    PrintAt(titleText, MESSAGE_ROW + 2, 11, YELLOW)
    PrintAt(catchText, MESSAGE_ROW + 4, 1, WHITE)
    PrintAt(overheadText, MESSAGE_ROW + 5, 1, WHITE)
    PrintAt(rottenText, MESSAGE_ROW + 6, 1, GREEN)
    PrintAt(cartText, MESSAGE_ROW + 7, 1, WHITE)
    PrintAt(controlsText, MESSAGE_ROW + 9, 1, CYAN)
    PrintAt(startText, MESSAGE_ROW + 10, 5, YELLOW)
    rts

drawGameOver:
    jsr drawMessageBox
    PrintAt(gameOverText, MESSAGE_ROW + 4, 14, YELLOW)
    PrintAt(startText, MESSAGE_ROW + 7, 8, WHITE)
    rts

.macro PrintScore(digits, column) {
    ldx #0
    ldy #0
!pair:
    lda digits,x
    lsr
    lsr
    lsr
    lsr
    ora #$30
    sta SCREEN + column,y
    iny
    lda digits,x
    and #$0f
    ora #$30
    sta SCREEN + column,y
    iny
    inx
    cpx #3
    bne !pair-
}

drawStatus:
    PrintScore(score, 6)
    PrintScore(bestScore, 18)
    lda basketCount
    ora #$30
    sta SCREEN + 32
    ldx #MAXIMUM_LIVES - 1
!life:
    lda #CH_LIFE
    cpx lives
    bcc !owned+
    lda #CH_SPACE
!owned:
    sta SCREEN + 36,x
    lda #RED
    sta COLOR_RAM + 36,x
    dex
    bpl !life-
    ldy #YELLOW
    lda basketCount
    cmp #BASKET_CAPACITY
    bne !calm+
    lda frameCounter
    and #%00001000
    beq !calm+
    ldy #RED
!calm:
    tya
    ldx #8
!basketColor:
    sta COLOR_RAM + 25,x
    dex
    bpl !basketColor-
    rts

drawRestingHen:
    ldy #CH_HEN
    bne drawHen
drawCluckingHen:
    ldy #CH_CLUCKING_HEN
drawHen:
    sty henChar
    ldx cluckLane
    lda henColumns,x
    tax
    ldy #4
!column:
    lda henChar
    sta SCREEN + HEN_ROW * SCREEN_COLUMNS,x
    clc
    adc #4
    sta SCREEN + (HEN_ROW + 1) * SCREEN_COLUMNS,x
    clc
    adc #4
    sta SCREEN + (HEN_ROW + 2) * SCREEN_COLUMNS,x
    inc henChar
    inx
    dey
    bne !column-
    rts

copyRomCharacters:
    lda #$33
    sta $01
    ldx #0
!copy:
    .for (var page = 0; page < ROM_CHARSET_PAGES; page++) {
        lda ROM_MIXED_CASE_CHARSET + page * $100,x
        sta CHARSET + page * $100,x
    }
    inx
    bne !copy-
    lda #$37
    sta $01
    rts

scoreText:
    .text "Score 000000"
    .byte TEXT_END
bestText:
    .text "Best 000000"
    .byte TEXT_END
basketText:
    .text "Basket 0/8"
    .byte TEXT_END
presentsText:
    .text "Komoda & Amiga + presents:"
    .byte TEXT_END
titleText:
    .text "CHICKEN COOP"
    .byte TEXT_END
catchText:
    .text "Catch eggs: 1 point, golden 5"
    .byte TEXT_END
overheadText:
    .text "Basket overhead: double points"
    .byte TEXT_END
rottenText:
    .text "Let plain green eggs fall"
    .byte TEXT_END
cartText:
    .text "Take a full basket to the cart"
    .byte TEXT_END
controlsText:
    .text "Joystick 2 or W S A D + SHIFT"
    .byte TEXT_END
startText:
    .text "Press FIRE or SHIFT"
    .byte TEXT_END
gameOverText:
    .text "No more eggs"
    .byte TEXT_END

henColumns:
    .fill HEN_COUNT, 2 + i * 6
textColor:
    .byte 0
henChar:
    .byte 0

playfieldCharData:
    .fill 1000, playfieldChars.get(i)
playfieldColorData:
    .fill 1000, playfieldColors.get(i)
