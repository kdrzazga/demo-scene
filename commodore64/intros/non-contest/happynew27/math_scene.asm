.filenamespace anniversary

.const CHARACTER_ROM_AND_KERNAL = $33
.const LOWERCASE_CHARACTER_ROM = $d800
.const BITMAP_25_ROWS_MODE = $3b
.const DELAY_BEFORE_MATH_FRAMES = 1 * FRAMES_PER_SECOND
.const FRAMES_PER_MATH_CHARACTER = 4
.const FRAMES_PER_BIG_DIGIT = 10
.const FLASHES_PER_NUMBER = 2
.const FLASH_FRAMES = 6
.const HOLD_AFTER_FORMULA_FRAMES = 1 * FRAMES_PER_SECOND
.const MATH_TEXT_COLORS = BLACK << 4 | WHITE
.const MATH_HIGHLIGHT_COLORS = RED << 4 | WHITE
.const BIG_YEAR_HIGHLIGHT_COLORS = BLACK << 4 | WHITE
.const MATH_TITLE = "Some math of 2027:"
.const MATH_TITLE_ROW = 1
.const BIG_YEAR = "2027"
.const BIG_YEAR_ROW = 3
.const BIG_YEAR_CELL_ROWS = ALPHABET_GLYPH_CELL_ROWS * 2
.const BIG_YEAR_COLUMN = floor((ALPHABET_SCREEN_COLUMNS - alphabetLineCellWidth(BIG_YEAR) * 2) / 2)
.const FORMULA_COUNT = 3
.const FIRST_FORMULA_ROW = 17
.const ROWS_PER_FORMULA = 3
.const RAISED = $80
.const NUMBER_COMPLETE = $7f
.const CHARACTER_MASK = $7f

.function mathScreenCode(character) {
    .if (character >= 'a' && character <= 'z') .return character - 'a' + 1
    .return character
}

.function isMathDigit(text, index) {
    .if (index >= text.size()) .return false
    .return text.charAt(index) >= '0' && text.charAt(index) <= '9'
}

.function mathTextWidth(text) {
    .var width = 0
    .for (var index = 0; index < text.size(); index++) {
        .if (text.charAt(index) != '[' && text.charAt(index) != ']') .eval width++
    }
    .return width
}

.macro MathTitle() {
    .byte MATH_TITLE_ROW, floor((ALPHABET_SCREEN_COLUMNS - MATH_TITLE.size()) / 2)
    .encoding "screencode_mixed"
    .text MATH_TITLE
    .byte 0
}

.macro MathFormula(formulaIndex, text, yearDigitsOfNumbers) {
    .var width = mathTextWidth(text)
    .assert "Formula '" + text + "' must fit the screen width", width <= ALPHABET_SCREEN_COLUMNS, true
    .byte FIRST_FORMULA_ROW + formulaIndex * ROWS_PER_FORMULA
    .byte floor((ALPHABET_SCREEN_COLUMNS - width) / 2)
    .var raisedFlag = 0
    .var numberLength = 0
    .var numberIndex = 0
    .for (var index = 0; index < text.size(); index++) {
        .var character = text.charAt(index)
        .if (character == '[') {
            .eval raisedFlag = RAISED
        } else .if (character == ']') {
            .eval raisedFlag = 0
        } else .if (!isMathDigit(text, index)) {
            .byte mathScreenCode(character) | raisedFlag
        } else {
            .eval numberLength++
            .if (isMathDigit(text, index + 1)) {
                .byte character | raisedFlag
            } else {
                .var yearDigits = yearDigitsOfNumbers.get(numberIndex)
                .var yearDigitMask = 0
                .for (var used = 0; used < yearDigits.size(); used++) {
                    .eval yearDigitMask = yearDigitMask | (1 << yearDigits.charAt(used) - '0')
                }
                .byte character | raisedFlag, NUMBER_COMPLETE, numberLength << 4 | yearDigitMask
                .eval numberLength = 0
                .eval numberIndex++
            }
        }
    }
    .assert "Every number of '" + text + "' must have its year digits", numberIndex, yearDigitsOfNumbers.size()
    .byte 0
}

showMath:
    ldx #DELAY_BEFORE_MATH_FRAMES
    jsr waitFrames
    lda #BITMAP_25_ROWS_MODE
    sta SCREEN_CONTROL
    lda visibleBuffer
    beq !bufferChosen+
    lda #SECOND_BUFFER_OFFSET
!bufferChosen:
    sta alphabetBufferOffset
    lda #<mathText
    sta ALPHABET_TEXT_POINTER
    lda #>mathText
    sta ALPHABET_TEXT_POINTER + 1
    jsr typeMathLine
    lda #0
    sta yearDigit
!nextYearDigit:
    jsr drawBigYearDigit
    ldx #FRAMES_PER_BIG_DIGIT
    jsr waitFrames
    inc yearDigit
    lda yearDigit
    cmp #BIG_YEAR.size()
    bne !nextYearDigit-
    lda #FORMULA_COUNT
    sta formulasLeft
!nextFormula:
    jsr typeMathLine
    ldx #HOLD_AFTER_FORMULA_FRAMES
    jsr waitFrames
    dec formulasLeft
    bne !nextFormula-
    rts

waitFrames:
    lda framesShown
!sameFrame:
    cmp framesShown
    beq !sameFrame-
    dex
    bne waitFrames
    rts

readMathByte:
    ldy #0
    lda (ALPHABET_TEXT_POINTER),y
    pha
    jsr advanceAlphabetText
    pla
    rts

typeMathLine:
    jsr readMathByte
    sta mathLineRow
    jsr readMathByte
    sta mathColumn
!nextCharacter:
    jsr readMathByte
    cmp #0
    beq !lineTyped+
    cmp #NUMBER_COMPLETE
    beq !numberComplete+
    sta mathCharacter
    ldx mathLineRow
    cmp #RAISED
    bcc !rowChosen+
    dex
!rowChosen:
    stx mathRow
    jsr drawMathCharacter
    inc mathColumn
    ldx #FRAMES_PER_MATH_CHARACTER
    jsr waitFrames
    jmp !nextCharacter-
!numberComplete:
    jsr readMathByte
    jsr flashNumber
    jmp !nextCharacter-
!lineTyped:
    rts

drawMathCharacter:
    lda #LOWERCASE_CHARACTER_ROM / 256 / 8
    sta ALPHABET_GLYPH_POINTER + 1
    lda mathCharacter
    and #CHARACTER_MASK
    ldx #3
!timesEight:
    asl
    rol ALPHABET_GLYPH_POINTER + 1
    dex
    bne !timesEight-
    sta ALPHABET_GLYPH_POINTER
    ldx mathRow
    ldy mathColumn
    jsr pointAtCell
    sei
    lda #CHARACTER_ROM_AND_KERNAL
    sta PROCESSOR_PORT
    ldy #7
!copyRow:
    lda (ALPHABET_GLYPH_POINTER),y
    sta (ALPHABET_BITMAP_POINTER),y
    dey
    bpl !copyRow-
    lda #RAM_UNDER_BASIC_KERNAL_AND_IO
    sta PROCESSOR_PORT
    cli
    rts

flashNumber:
    pha
    and #$0f
    sta usedYearDigits
    pla
    lsr
    lsr
    lsr
    lsr
    sta mathNumberLength
    lda #FLASHES_PER_NUMBER * 2
    sta flashPhasesLeft
!nextPhase:
    lda flashPhasesLeft
    and #1
    eor #1
    sta highlighted
    jsr paintNumber
    jsr paintUsedYearDigits
    ldx #FLASH_FRAMES
    jsr waitFrames
    dec flashPhasesLeft
    bne !nextPhase-
    rts

paintNumber:
    lda mathColumn
    sec
    sbc mathNumberLength
    tay
    ldx mathRow
    jsr pointAtCell
    lda #MATH_TEXT_COLORS
    ldy highlighted
    beq !colorsChosen+
    lda #MATH_HIGHLIGHT_COLORS
!colorsChosen:
    ldy mathNumberLength
    dey
    jmp paintCells

paintUsedYearDigits:
    lda #BIG_YEAR.size() - 1
    sta yearDigit
!nextYearDigit:
    ldx yearDigit
    lda usedYearDigits
    and yearDigitBits,x
    beq !notUsed+
    jsr paintBigYearDigit
!notUsed:
    dec yearDigit
    bpl !nextYearDigit-
    rts

paintBigYearDigit:
    lda #BIG_YEAR_CELL_ROWS
    sta bigRowsLeft
!nextRow:
    ldx yearDigit
    ldy yearDigitColumns,x
    lda bigRowsLeft
    clc
    adc #BIG_YEAR_ROW - 1
    tax
    jsr pointAtCell
    ldx yearDigit
    lda highlighted
    beq !ownColors+
    lda #BIG_YEAR_HIGHLIGHT_COLORS
    bne !colorsChosen+
!ownColors:
    lda yearDigitColors,x
!colorsChosen:
    ldy yearDigitLastCells,x
    jsr paintCells
    dec bigRowsLeft
    bne !nextRow-
    rts

paintCells:
    sta (ALPHABET_SCREEN_POINTER),y
    dey
    bpl paintCells
    rts

drawBigYearDigit:
    jsr paintBigYearDigit
    ldx yearDigit
    lda yearDigitGlyphsLow,x
    sta ALPHABET_GLYPH_POINTER
    lda yearDigitGlyphsHigh,x
    sta ALPHABET_GLYPH_POINTER + 1
    lda #0
    sta bigRow
!nextRow:
    lda bigRow
    clc
    adc #BIG_YEAR_ROW
    sta mathRow
    ldx yearDigit
    lda yearDigitColumns,x
    sta mathColumn
    lda yearDigitWidths,x
    sta glyphCellsLeft
    lda bigRow
    and #1
    asl
    asl
    sta glyphByte
!nextCell:
    ldx mathRow
    ldy mathColumn
    jsr pointAtCell
    lda #0
    sta bigCellByte
    lda #4
    sta glyphLinesLeft
!nextLine:
    ldy glyphByte
    lda (ALPHABET_GLYPH_POINTER),y
    pha
    lsr
    lsr
    lsr
    lsr
    tax
    ldy bigCellByte
    jsr drawDoubledNibble
    pla
    and #$0f
    tax
    tya
    clc
    adc #8
    tay
    jsr drawDoubledNibble
    inc glyphByte
    inc bigCellByte
    inc bigCellByte
    dec glyphLinesLeft
    bne !nextLine-
    lda glyphByte
    clc
    adc #4
    sta glyphByte
    inc mathColumn
    inc mathColumn
    dec glyphCellsLeft
    bne !nextCell-
    lda bigRow
    lsr
    bcc !sameGlyphRow+
    ldx yearDigit
    lda yearDigitWidths,x
    asl
    asl
    asl
    adc ALPHABET_GLYPH_POINTER
    sta ALPHABET_GLYPH_POINTER
    bcc !sameGlyphRow+
    inc ALPHABET_GLYPH_POINTER + 1
!sameGlyphRow:
    inc bigRow
    lda bigRow
    cmp #BIG_YEAR_CELL_ROWS
    beq !digitDrawn+
    jmp !nextRow-
!digitDrawn:
    rts

drawDoubledNibble:
    lda doubledNibbles,x
    sta (ALPHABET_BITMAP_POINTER),y
    iny
    sta (ALPHABET_BITMAP_POINTER),y
    dey
    rts

pointAtCell:
    clc
    lda alphabetBitmapRowsLow,x
    adc alphabetBitmapColumnOffsetsLow,y
    sta ALPHABET_BITMAP_POINTER
    lda alphabetBitmapRowsHigh,x
    adc alphabetBitmapColumnOffsetsHigh,y
    clc
    adc alphabetBufferOffset
    sta ALPHABET_BITMAP_POINTER + 1
    tya
    clc
    adc alphabetScreenRowsLow,x
    sta ALPHABET_SCREEN_POINTER
    lda alphabetScreenRowsHigh,x
    adc alphabetBufferOffset
    sta ALPHABET_SCREEN_POINTER + 1
    rts

.function yearDigitCode(index) {
    .return alphabetCode(BIG_YEAR.charAt(index)) - 1
}
.function yearDigitWidth(index) {
    .return ALPHABET_GLYPH_CELL_WIDTHS.get(yearDigitCode(index))
}
.function yearDigitColumn(index) {
    .return BIG_YEAR_COLUMN + alphabetLineCellWidth(BIG_YEAR.substring(0, index)) * 2
}

yearDigitGlyphsLow:  .byte <alphabetGlyph2, <alphabetGlyph0, <alphabetGlyph2, <alphabetGlyph7
yearDigitGlyphsHigh: .byte >alphabetGlyph2, >alphabetGlyph0, >alphabetGlyph2, >alphabetGlyph7
yearDigitColors:     .byte RED << 4 | WHITE, GREEN << 4 | WHITE, RED << 4 | WHITE, BLUE << 4 | WHITE
yearDigitWidths:     .fill BIG_YEAR.size(), yearDigitWidth(i)
yearDigitLastCells:  .fill BIG_YEAR.size(), yearDigitWidth(i) * 2 - 1
yearDigitColumns:    .fill BIG_YEAR.size(), yearDigitColumn(i)
yearDigitBits:       .fill BIG_YEAR.size(), 1 << i
doubledNibbles:      .fill 16, (i & 8) * 24 | (i & 4) * 12 | (i & 2) * 6 | (i & 1) * 3

yearDigit:         .byte 0
usedYearDigits:    .byte 0
highlighted:       .byte 0
flashPhasesLeft:   .byte 0
formulasLeft:      .byte 0
mathLineRow:       .byte 0
mathRow:           .byte 0
mathColumn:        .byte 0
mathCharacter:     .byte 0
mathNumberLength:  .byte 0
bigRow:            .byte 0
bigRowsLeft:       .byte 0
bigCellByte:       .byte 0
glyphByte:         .byte 0
glyphCellsLeft:    .byte 0
glyphLinesLeft:    .byte 0

mathText:
    MathTitle()
    MathFormula(0, "2[(2+0+2+7)] - 20 - 27[0] = 2027", List().add("0", "0", "1", "2", "3", "01", "23", "1", "0123"))
    MathFormula(1, "2[(2+0+2+7)] - 20 x 27[0] - 2027[0] = 2027", List().add("0", "0", "1", "2", "3", "01", "23", "1", "0123", "1", "0123"))
    MathFormula(2, "2[(2+0+2+7)] - (2[0]+2) x 7 = 2027", List().add("0", "0", "1", "2", "3", "0", "1", "2", "3", "0123"))
