.const TITLE_D018 = (((ALPHABET_SCREEN - TITLE_BANK) / $400) << 4) | (((ALPHABET_BITMAP - TITLE_BANK) / $2000) << 3)
.const D011_BITMAP_SCREEN_ON = %00111011
.const D011_BITMAP_SCREEN_OFF = %00101011
.const D016_HIRES_40_COLUMNS = %00001000
.const BITMAP_PAGES = 32
.const SCREEN_PAGES = 4
.const INK_ON_PAPER = (BLACK << 4) | ALPHABET_PAPER
.const TITLE_CAPTION = @"PIX\nQUEST"
.const WIN_CAPTION = "YOU WIN"
.const SCORE_PREFIX = "SCORE "
.const SCORE_DIGITS = 4
.const WIN_CAPTION_ROW = floor((ALPHABET_SCREEN_ROWS - 2 * ALPHABET_GLYPH_CELL_ROWS) / 2)
.const TITLE_CAPTION_ROW = 5
.const SMALL_TEXT_END = $ff
.const DEATHS_PREFIX = "YOU DIED "
.const DEATHS_SUFFIX = " TIMES"
.const DEATHS_ROW = 20
.const PLURAL_ENDING = hudText("S").get(0)
.const DEATHS_TEXT_INK = (BLACK << 4) | ALPHABET_PAPER
.const DEATHS_COUNT_INK = (BLUE << 4) | ALPHABET_PAPER
.const WIN_SKIP_FRAMES = 50
.const WIN_SHOW_FRAMES = 250

showTitleScreen:
    jsr prepareBitmapScreen
    DrawAlphabetCaption(titleCaption, TITLE_CAPTION_ROW)
    lda #<titleTexts
    sta zpText
    lda #>titleTexts
    sta zpText + 1
    jsr drawSmallTexts
    jsr revealBitmapScreen
!wait:
    jsr waitForFrame
    jsr readInput
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    rts

showWinScreen:
    jsr prepareBitmapScreen
    DrawAlphabetCaption(winCaption, WIN_CAPTION_ROW)
    jsr buildScoreCaption
    DrawAlphabetCaption(scoreCaption, WIN_CAPTION_ROW + ALPHABET_GLYPH_CELL_ROWS)
    jsr buildDeathsText
    lda #<deathsText
    sta zpText
    lda #>deathsText
    sta zpText + 1
    jsr drawSmallTexts
    jsr revealBitmapScreen
    lda #0
    sta winFrames
!wait:
    jsr waitForFrame
    jsr readInput
    inc winFrames
    lda winFrames
    cmp #WIN_SHOW_FRAMES
    beq !done+
    cmp #WIN_SKIP_FRAMES
    bcc !wait-
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
!done:
    rts

prepareBitmapScreen:
    jsr waitForFrame
    lda #D011_BITMAP_SCREEN_OFF
    sta $d011
    lda #0
    sta $d015
    lda #ALPHABET_PAPER
    sta $d020
    lda #<ALPHABET_BITMAP
    sta zpTile
    lda #>ALPHABET_BITMAP
    sta zpTile + 1
    ldx #BITMAP_PAGES
    lda #0
    jsr fillPages
    lda #<ALPHABET_SCREEN
    sta zpTile
    lda #>ALPHABET_SCREEN
    sta zpTile + 1
    ldx #SCREEN_PAGES
    lda #INK_ON_PAPER
    jsr fillPages
    lda $dd00
    and #~DD00_BANK_BITS
    ora #DD00_BANK_1
    sta $dd00
    lda #TITLE_D018
    sta $d018
    lda #D016_HIRES_40_COLUMNS
    sta $d016
    rts

revealBitmapScreen:
    jsr waitForFrame
    lda #D011_BITMAP_SCREEN_ON
    sta $d011
    rts

fillPages:
    ldy #0
!fill:
    sta (zpTile),y
    iny
    bne !fill-
    inc zpTile + 1
    dex
    bne !fill-
    rts

drawSmallTexts:
    ldy #0
    lda (zpText),y
    cmp #SMALL_TEXT_END
    bne !line+
    rts
!line:
    tax
    iny
    lda (zpText),y
    tay
    clc
    lda alphabetBitmapRowsLow,x
    adc alphabetBitmapColumnOffsetsLow,y
    sta zpColorTarget
    lda alphabetBitmapRowsHigh,x
    adc alphabetBitmapColumnOffsetsHigh,y
    sta zpColorTarget + 1
    tya
    clc
    adc alphabetScreenRowsLow,x
    sta ALPHABET_SCREEN_POINTER
    lda alphabetScreenRowsHigh,x
    adc #0
    sta ALPHABET_SCREEN_POINTER + 1
    ldy #2
    lda (zpText),y
    sta smallTextInk
    iny
    lda (zpText),y
    sta smallTextOtherInk
    lda zpText
    clc
    adc #4
    sta zpText
    bcc !character+
    inc zpText + 1
!character:
    ldy #0
    lda (zpText),y
    bne !glyph+
    inc zpText
    bne drawSmallTexts
    inc zpText + 1
    jmp drawSmallTexts
!glyph:
    sta zpTile
    cmp #HUD_SPACE
    beq !keepInk+
    lda smallTextInk
    ldx smallTextOtherInk
    sta smallTextOtherInk
    stx smallTextInk
    lda zpTile
!keepInk:
    lda #0
    sta zpTile + 1
    asl zpTile
    rol zpTile + 1
    asl zpTile
    rol zpTile + 1
    asl zpTile
    rol zpTile + 1
    lda zpTile + 1
    clc
    adc #>CHARSET
    sta zpTile + 1
    ldy #7
!copy:
    lda (zpTile),y
    sta (zpColorTarget),y
    dey
    bpl !copy-
    lda smallTextInk
    ldy #0
    sta (ALPHABET_SCREEN_POINTER),y
    inc ALPHABET_SCREEN_POINTER
    bne !nextBitmapCell+
    inc ALPHABET_SCREEN_POINTER + 1
!nextBitmapCell:
    lda zpColorTarget
    clc
    adc #8
    sta zpColorTarget
    bcc !nextCharacter+
    inc zpColorTarget + 1
!nextCharacter:
    inc zpText
    bne !character-
    inc zpText + 1
    jmp !character-

buildScoreCaption:
    ldx #0
    lda scoreHigh
    jsr splitBcdPair
    lda scoreLow
    jsr splitBcdPair
    ldx #0
!skipLeadingZero:
    lda scoreDigitValues,x
    bne !copyDigits+
    inx
    cpx #SCORE_DIGITS - 1
    bne !skipLeadingZero-
!copyDigits:
    lda #alphabetLineCellWidth(SCORE_PREFIX)
    sta scoreCaptionWidth
    ldy #0
!copy:
    stx scoreDigitIndex
    lda scoreDigitValues,x
    tax
    lda alphabetDigitCodes,x
    sta scoreCaptionDigits,y
    tax
    lda alphabetGlyphCellWidths - 1,x
    clc
    adc scoreCaptionWidth
    sta scoreCaptionWidth
    iny
    ldx scoreDigitIndex
    inx
    cpx #SCORE_DIGITS
    bne !copy-
    lda #ALPHABET_TEXT_END
    sta scoreCaptionDigits,y
    lda #ALPHABET_SCREEN_COLUMNS
    sec
    sbc scoreCaptionWidth
    lsr
    sta scoreCaption
    rts

buildDeathsText:
    lda #PLURAL_ENDING
    sta deathsPluralEnding
    lda #DEATHS_PREFIX.size() + DEATHS_SUFFIX.size()
    sta deathsTextLength
    lda deathsHigh
    bne !plural+
    lda deathsLow
    cmp #1
    bne !plural+
    lda #0
    sta deathsPluralEnding
    dec deathsTextLength
!plural:
    ldx #0
    lda deathsHigh
    jsr splitBcdPair
    lda deathsLow
    jsr splitBcdPair
    ldx #0
!skipLeadingZero:
    lda scoreDigitValues,x
    bne !copyDigits+
    inx
    cpx #SCORE_DIGITS - 1
    bne !skipLeadingZero-
!copyDigits:
    ldy #0
!copy:
    lda scoreDigitValues,x
    clc
    adc #HUD_FONT_FIRST_CHAR + SCREEN_CODE_ZERO
    sta deathsDigits,y
    iny
    inx
    cpx #SCORE_DIGITS
    bne !copy-
    lda #0
    sta deathsDigits,y
    lda #SMALL_TEXT_END
    sta deathsDigits + 1,y
    sty deathsDigitCount
    tya
    clc
    adc deathsTextLength
    eor #$ff
    sec
    adc #ALPHABET_SCREEN_COLUMNS
    lsr
    sta deathsText + 1
    clc
    adc #DEATHS_PREFIX.size()
    sta deathsCountText + 1
    clc
    adc deathsDigitCount
    sta deathsSuffixText + 1
    rts

splitBcdPair:
    pha
    lsr
    lsr
    lsr
    lsr
    sta scoreDigitValues,x
    inx
    pla
    and #%00001111
    sta scoreDigitValues,x
    inx
    rts

titleCaption:
    AlphabetCaptionText(TITLE_CAPTION)
winCaption:
    AlphabetCaptionText(WIN_CAPTION)

.macro SmallTextLine(row, text, ink) {
    SmallTextLineAlternating(row, text, ink, ink)
}

.macro SmallTextLineAlternating(row, text, firstInk, secondInk) {
    .var codes = hudText(text)
    .if (codes.size() > ALPHABET_SCREEN_COLUMNS) .error "small text too wide: " + text
    .byte row, floor((ALPHABET_SCREEN_COLUMNS - codes.size()) / 2), (secondInk << 4) | ALPHABET_PAPER, (firstInk << 4) | ALPHABET_PAPER
    .fill codes.size(), codes.get(i)
    .byte 0
}

titleTexts:
    SmallTextLineAlternating(1, "KOMODA & AMIGA+", BLUE, RED)
    SmallTextLine(3, "PROUDLY PRESENTS", BLACK)
    SmallTextLine(18, "JOYSTICK IN PORT 1 OR 2", BLUE)
    SmallTextLine(19, "OR KEYS: A D MOVE, W / SHIFT JUMP", BLUE)
    SmallTextLine(20, "JUMP IN AIR TO DOUBLE JUMP", BLACK)
    SmallTextLine(21, "JUMP OFF WALLS, KEYS OPEN DOORS", BLACK)
    SmallTextLine(23, "PRESS FIRE OR SHIFT", RED)
    .byte SMALL_TEXT_END

alphabetDigitCodes:
    .fill 10, alphabetCode(toIntString(i).charAt(0))

scoreCaption:
    .byte 0
    .fill SCORE_PREFIX.size(), alphabetCode(SCORE_PREFIX.charAt(i))
scoreCaptionDigits:
    .fill SCORE_DIGITS + 1, ALPHABET_TEXT_END
.var deathsPrefixCodes = hudText(DEATHS_PREFIX)
.var deathsSuffixCodes = hudText(DEATHS_SUFFIX)
.if (deathsSuffixCodes.get(deathsSuffixCodes.size() - 1) != PLURAL_ENDING) .error "deaths suffix must end with S"
deathsText:
    .byte DEATHS_ROW, 0, DEATHS_TEXT_INK, DEATHS_TEXT_INK
    .fill deathsPrefixCodes.size(), deathsPrefixCodes.get(i)
    .byte 0
deathsSuffixText:
    .byte DEATHS_ROW, 0, DEATHS_TEXT_INK, DEATHS_TEXT_INK
    .fill deathsSuffixCodes.size() - 1, deathsSuffixCodes.get(i)
deathsPluralEnding:
    .byte PLURAL_ENDING
    .byte 0
deathsCountText:
    .byte DEATHS_ROW, 0, DEATHS_COUNT_INK, DEATHS_COUNT_INK
deathsDigits:
    .fill SCORE_DIGITS + 2, SMALL_TEXT_END

scoreDigitValues:
    .fill SCORE_DIGITS, 0
scoreDigitIndex:
    .byte 0

scoreCaptionWidth:
    .byte 0
winFrames:
    .byte 0
smallTextInk:
    .byte 0
deathsDigitCount:
    .byte 0
deathsTextLength:
    .byte 0
smallTextOtherInk:
    .byte 0
