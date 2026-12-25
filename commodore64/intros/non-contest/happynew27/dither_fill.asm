.const CELL_LEVELS = DRAWING_CHARS
.const MIDDLE_FIRST_ROW = 9
.const MIDDLE_END_ROW = 14
.const AMIGA_BORDER_FIRST_ROW = 11
.const KOMODA_DITHER_COLORS = LIGHT_BLUE << 4 | WHITE
.const AMIGA_DITHER_COLORS = LIGHT_RED << 4 | WHITE

.const cellLevelPointer = $02
.const sourcePointer = $04
.const targetPointer = $06
.const cellColumn = $08
.const cellRow = $09
.const fillStep = $0a
.const startBeat = $0b
.const borderCell = $0c
.const levelMasks = $10
.const LEVEL_WAITS = $80

.function ditherLevelRow(row) {
    .if (row < 9) .return DITHER_LEVELS_0 + row * SCREEN_COLUMNS / 2
    .if (row < 18) .return DITHER_LEVELS_1 + (row - 9) * SCREEN_COLUMNS / 2
    .return DITHER_LEVELS_2 + (row - 18) * SCREEN_COLUMNS / 2
}

*=DITHER_LEVEL_ROW_TABLES "Dither level rows"
ditherLevelRowsLow:
    .fill SCREEN_ROWS, <ditherLevelRow(i)
ditherLevelRowsHigh:
    .fill SCREEN_ROWS, >ditherLevelRow(i)

*=DITHER_LEVELS_0 "Dither levels 0"
    :DitherLevels0()
*=DITHER_LEVELS_1 "Dither levels 1"
    :DitherLevels1()
*=DITHER_LEVELS_2 "Dither levels 2"
    :DitherLevels2()
.assert "Dither levels must end below the champagne screen", * <= CHAMPAGNE_BANK + SCREEN_IN_BANK, true

*=DITHER_PATTERNS "Dither patterns"
ditherPatterns:
    :DitherPatterns()

*=BORDER_CELLS "Smooth border cells"
borderCells:
    :BorderCells()
.assert "Smooth border cells must end below the anniversary code", * <= ANNIVERSARY_CODE, true

*=FILL_CODE "Dither fill"
prepareTypedCells:
    ldx #SCREEN_ROWS - 1
prepareCellRow:
    lda drawingRowsLow,x
    sta cellLevelPointer
    lda drawingRowsHigh,x
    sta cellLevelPointer + 1
    lda screenRowsLow,x
    sta targetPointer
    lda screenRowsHigh,x
    clc
    adc #>(TYPED_SCREEN - SCREEN)
    sta targetPointer + 1
    lda ditherLevelRowsLow,x
    sta sourcePointer
    lda ditherLevelRowsHigh,x
    sta sourcePointer + 1
    ldy #SCREEN_COLUMNS - 1
prepareCell:
    sty cellColumn
    tya
    lsr
    tay
    lda (sourcePointer),y
    bcs levelInLowNibble
    lsr
    lsr
    lsr
    lsr
levelInLowNibble:
    and #$0f
    ldy cellColumn
    sta (cellLevelPointer),y
    cmp #0
    beq colorLetterCell
    cmp #BORDER_CELL_LEVEL
    beq colorBorderCell
    cpx #MIDDLE_FIRST_ROW
    bcc colorKomodaDither
    cpx #MIDDLE_END_ROW
    bcs colorAmigaDither
    txa
    eor cellColumn
    lsr
    bcc colorAmigaDither
colorKomodaDither:
    lda #KOMODA_DITHER_COLORS
    bne colorCell
colorAmigaDither:
    lda #AMIGA_DITHER_COLORS
    bne colorCell
colorBorderCell:
    cpx #AMIGA_BORDER_FIRST_ROW
    bcc colorKomodaDither
    bcs colorAmigaDither
colorLetterCell:
    lda #KOMODA_COLORS
    cpx #TYPED_LINE_ROWS.get(1)
    bcc colorCell
    lda #AND_COLORS
    cpx #TYPED_LINE_ROWS.get(2)
    bcc colorCell
    lda #AMIGA_COLORS
colorCell:
    sta (targetPointer),y
    dey
    bpl prepareCell
    dex
    bpl prepareCellRow
    rts

fillBackground:
    lda musicCalls
    and #MUSIC_BEAT_MASK
    sta startBeat
waitForBeat:
    lda musicCalls
    and #MUSIC_BEAT_MASK
    cmp startBeat
    beq waitForBeat
    lda #0
    sta fillStep
nextFillStep:
    ldx #BORDER_CELL_LEVEL
chooseLevelMask:
    lda fillStep
    sec
    sbc levelFirstSteps,x
    bcc levelWaits
    cmp levelStepCounts,x
    bcs levelWaits
    asl
    asl
    asl
    bpl levelMaskChosen
levelWaits:
    lda #LEVEL_WAITS
levelMaskChosen:
    sta levelMasks,x
    dex
    bne chooseLevelMask
    lda #<borderCells
    sta borderCell
    lda #>borderCells
    sta borderCell + 1
    ldx #SCREEN_ROWS - 1
fillRow:
    stx cellRow
    lda drawingRowsLow,x
    sta cellLevelPointer
    lda drawingRowsHigh,x
    sta cellLevelPointer + 1
    ldy #SCREEN_COLUMNS - 1
fillRowCell:
    lda (cellLevelPointer),y
    beq rowCellDone
    tax
    lda levelMasks,x
    bmi rowCellDone
    sty cellColumn
    jsr fillCell
    ldy cellColumn
rowCellDone:
    dey
    bpl fillRowCell
    ldx cellRow
    dex
    bpl fillRow
    inc fillStep
    lda fillStep
    cmp #FILL_STEP_COUNT
    bne nextFillStep
    rts

fillCell:
    clc
    adc #<ditherMasks
    sta patternMask
    sta borderMask
    txa
    pha
    ldx cellRow
    jsr pointAtCell
    ldy #7
    pla
    cmp #BORDER_CELL_LEVEL
    beq drawBorderLine
    asl
    asl
    asl
    ora #7
    tax
drawDitherLine:
    lda ditherPatterns - 8,x
    and patternMask: ditherMasks,y
    sta (sourcePointer),y
    dex
    dey
    bpl drawDitherLine
    rts
drawBorderLine:
    lda (borderCell),y
    and borderMask: ditherMasks,y
    sta (sourcePointer),y
    dey
    bpl drawBorderLine
    clc
    lda borderCell
    adc #8
    sta borderCell
    bcc borderCellDrawn
    inc borderCell + 1
borderCellDrawn:
    rts

pointAtCell:
    lda #0
    sta sourcePointer + 1
    tya
    asl
    asl
    asl
    rol sourcePointer + 1
    adc bitmapRowsLow,x
    sta sourcePointer
    lda sourcePointer + 1
    adc bitmapRowsHigh,x
    sta sourcePointer + 1
    rts

levelFirstSteps:
    :LevelFirstSteps()
levelStepCounts:
    :LevelStepCounts()
ditherMasks:
    :DitherMasks()
.assert "Dither masks must stay within one page", >(* - 1), >ditherMasks
typedLetterIntervals:
    .fill TYPED_LETTER_COUNT, typedLetterFrame(i + 1) - typedLetterFrame(i)
    .byte FILL_DELAY_AFTER_TYPING_FRAMES
.assert "Dither fill must end below the champagne bitmap", * <= CHAMPAGNE_BANK + BITMAP_IN_BANK, true
