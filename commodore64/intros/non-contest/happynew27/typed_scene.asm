.const TYPED_BANK = $c000
.const TYPED_BANK_BITS = %00
.const TYPED_SCREEN = $d000
.const TYPED_SPRITES = $d400
.const TYPED_BITMAP = $e000
.const TYPED_BITMAP_PAGES = 32
.const TYPED_SCREEN_AND_BITMAP = $48
.const KOMODA_COLORS = BLUE << 4 | WHITE
.const AND_COLORS = BLACK << 4 | WHITE
.const AMIGA_COLORS = RED << 4 | WHITE
.const PLUS_COLORS = BLACK << 4 | WHITE
.const TYPED_SPRITE_POINTER = (TYPED_SPRITES - TYPED_BANK) / 64
.const TYPED_SPRITE_PAGES = KNA_SPRITE_COUNT * 64 / 256
.const HIRES_MODE = $c8
.const ALL_RAM = $34
.const BASIC_KERNAL_AND_IO = $37
.const GLYPH_CELL_ROWS = 8
.const GLYPH_ROW_BYTES = 64
.const BITMAP_ROW_BYTES = 320

.function firstLetterOfLine(line) {
    .for (var letter = 0; letter < TYPED_LETTER_COUNT; letter++) {
        .if (TYPED_LETTER_ROWS.get(letter) == TYPED_LINE_ROWS.get(line)) .return letter
    }
    .error "No letters in caption line " + line
}

.const AND_LINE = 1
.const AND_LETTER = firstLetterOfLine(AND_LINE)
.const AMIGA_FIRST_LETTER = AND_LETTER + 1
.const MUSIC_CALLS_PER_BEAT = 64
.const MUSIC_BEAT_MASK = 256 - MUSIC_CALLS_PER_BEAT
.const LOGO_MIN_REST_FRAMES = 8
.const LOGO_GAP_BESIDE_AND = 8
.const LOGO_WIDTH = KNA_SPRITE_COLUMNS * SPRITE_WIDTH
.const LOGO_HEIGHT = KNA_SPRITE_ROWS * SPRITE_HEIGHT
.const LOGO_RIGHT_OF_AND = TYPED_AND_RIGHT + LOGO_GAP_BESIDE_AND
.const LOGO_LEFT_OF_AND = TYPED_AND_LEFT - LOGO_GAP_BESIDE_AND - LOGO_WIDTH
.const LOGO_BESIDE_AND_TOP = floor((TYPED_AND_TOP + TYPED_AND_BOTTOM - LOGO_HEIGHT) / 2)
.const LOGO_SIDE_RIGHT = 0

.function typedLetterFrame(letter) {
    .return round(letter * FRAMES_PER_SECOND / TYPED_LETTERS_PER_SECOND)
}

.function typedLetterBitmap(letter) {
    .return TYPED_BITMAP + TYPED_LETTER_ROWS.get(letter) * BITMAP_ROW_BYTES + TYPED_LETTER_COLUMNS.get(letter) * 8
}

.macro ColorTypedRows(firstRow, endRow, colors) {
    .const half = (endRow - firstRow) * SCREEN_COLUMNS / 2
    .const firstCell = TYPED_SCREEN + firstRow * SCREEN_COLUMNS
    ldx #half
    lda #colors
colorTypedCell:
    sta firstCell - 1,x
    sta firstCell + half - 1,x
    dex
    bne colorTypedCell
}

.const LOGO_FLIGHT_FRAMES = typedLetterFrame(AMIGA_FIRST_LETTER + 1) - typedLetterFrame(AND_LETTER + 1) - 1
.const LOGO_FLIGHT_START_LEFT = commodoreLeftAt(typedLetterFrame(AND_LETTER + 1) - 1, COMMODORE_SCENE_FRAMES)

.macro LogoFlight() {
    .for (var frame = 1; frame <= LOGO_FLIGHT_FRAMES; frame++) {
        .var angle = toRadians(90 * frame / LOGO_FLIGHT_FRAMES)
        .var left = LOGO_FLIGHT_START_LEFT + round((LOGO_RIGHT_OF_AND - LOGO_FLIGHT_START_LEFT) * sin(angle))
        .var top = LOGO_REST_TOP + round((LOGO_BESIDE_AND_TOP - LOGO_REST_TOP) * (1 - cos(angle)))
        :LogoRecord(left, top)
    }
}

prepareTypedScene:
    lda #ALL_RAM
    sta PROCESSOR_PORT
    :ColorTypedRows(TYPED_LINE_ROWS.get(0), TYPED_LINE_ROWS.get(1), KOMODA_COLORS)
    :ColorTypedRows(TYPED_LINE_ROWS.get(1), TYPED_LINE_ROWS.get(2), AND_COLORS)
    :ColorTypedRows(TYPED_LINE_ROWS.get(2), SCREEN_ROWS, AMIGA_COLORS)
    ldy #TYPED_PLUS_CELL_COUNT - 1
colorPlusCell:
    ldx typedPlusCells,y
    lda #PLUS_COLORS
    sta TYPED_SCREEN + TYPED_PLUS_FIRST_CELL,x
    dey
    bpl colorPlusCell
    ldx #0
prepareTypedPage:
    .for (var page = 0; page < TYPED_SPRITE_PAGES; page++) {
        lda COMMODORE_BANK + SPRITES_IN_BANK + page * 256,x
        sta TYPED_SPRITES + page * 256,x
    }
    inx
    bne prepareTypedPage
    ldx #KNA_SPRITE_COUNT - 1
prepareSpritePointer:
    txa
    clc
    adc #TYPED_SPRITE_POINTER
    sta TYPED_SCREEN + SPRITE_POINTERS_IN_SCREEN,x
    dex
    bpl prepareSpritePointer
    lda #BASIC_KERNAL_AND_IO
    sta PROCESSOR_PORT
    rts

showTyped:
    lda #0
    sta typedLettersShown
    lda typedLetterIntervals
    sta typedFramesLeft
    lda musicFramesLeft
    cmp #<TYPED_SCENE_FRAMES
    lda musicFramesLeft + 1
    sbc #>TYPED_SCENE_FRAMES
    bcs showTypedBank
drawReadyCaption:
    ldx typedLettersShown
    jsr drawTypedLetter
    inc typedLettersShown
    lda typedLettersShown
    cmp #TYPED_LETTER_COUNT
    bne drawReadyCaption
    jsr placeLogoRightOfAnd
showTypedBank:
    lda CIA2_BANK_SELECT
    and #VIC_BANK_MASK
    ora #TYPED_BANK_BITS
    sta CIA2_BANK_SELECT
    lda #TYPED_SCREEN_AND_BITMAP
    sta MEMORY_SETUP
    lda #HIRES_MODE
    sta HORIZONTAL_CONTROL
    rts

startTypedClearing:
    lda #TYPED_BITMAP_PAGES
    sta typedPagesToClear
    rts

clearTypedPage:
    lda typedPagesToClear
    beq typedCleared
    dec typedPagesToClear
    clc
    lda typedPagesToClear
    adc #>TYPED_BITMAP
    sta clearedPage + 1
    ldx #0
    txa
clearTypedByte:
    sta clearedPage: TYPED_BITMAP,x
    inx
    bne clearTypedByte
typedCleared:
    rts

startLogoFlight:
    lda #<logoFlight
    sta logoRecord
    lda #>logoFlight
    sta logoRecord + 1
    lda #LOGO_FLIGHT_FRAMES + LOGO_MIN_REST_FRAMES
    bne startLogoHops
placeLogoRightOfAnd:
    lda #<logoRightOfAnd
    sta logoRecord
    lda #>logoRightOfAnd
    sta logoRecord + 1
    lda #LOGO_MIN_REST_FRAMES
startLogoHops:
    sta logoSettlingFrames
    sta logoHopping
    lda #<logoRightOfAnd
    sta logoLastRecord
    lda #>logoRightOfAnd
    sta logoLastRecord + 1
    lda #LOGO_SIDE_RIGHT
    sta logoSide
    rts

tickLogoHop:
    lda logoHopping
    beq logoStays
    lda logoSettlingFrames
    beq logoSettled
    dec logoSettlingFrames
logoSettled:
    lda musicCalls
    and #MUSIC_BEAT_MASK
    cmp lastMusicBeat
    beq logoStays
    sta lastMusicBeat
    lda logoSettlingFrames
    bne logoStays
    lda logoSide
    eor #1
    sta logoSide
    tax
    lda logoSidesLow,x
    sta logoRecord
    sta logoLastRecord
    lda logoSidesHigh,x
    sta logoRecord + 1
    sta logoLastRecord + 1
logoStays:
    rts

tickTyping:
    ldx typedLettersShown
    cpx #TYPED_LETTER_COUNT
    beq typingIdle
    dec typedFramesLeft
    bne typingIdle
    inc typedLettersShown
    lda typedLetterIntervals + 1,x
    sta typedFramesLeft
    cpx #AND_LETTER
    bne logoKeepsMoving
    jsr startLogoFlight
logoKeepsMoving:
    cli
    jmp drawTypedLetter
typingIdle:
    rts

drawTypedLetter:
    lda typedLetterBitmapsLow,x
    sta captionBitmapPointer
    lda typedLetterBitmapsHigh,x
    sta captionBitmapPointer + 1
    ldy typedLetterGlyphs,x
    lda typedGlyphsLow,y
    sta captionPointer
    clc
    adc #GLYPH_CELL_ROWS
    sta glyphByte
    lda typedGlyphsHigh,y
    sta captionPointer + 1
    adc #0
    sta glyphByte + 1
    lda #0
    sta glyphRow
drawGlyphRow:
    ldy glyphRow
    lda (captionPointer),y
    sta glyphRowMask
    ldy #0
drawGlyphCell:
    asl glyphRowMask
    bcs copyGlyphByte
    tya
    adc #8
    tay
    bne glyphCellDone
copyGlyphByte:
    lda glyphByte: $ffff
    sta (captionBitmapPointer),y
    inc glyphByte
    bne glyphByteAdvanced
    inc glyphByte + 1
glyphByteAdvanced:
    iny
    tya
    and #7
    bne copyGlyphByte
glyphCellDone:
    cpy #GLYPH_ROW_BYTES
    bne drawGlyphCell
    clc
    lda captionBitmapPointer
    adc #<BITMAP_ROW_BYTES
    sta captionBitmapPointer
    lda captionBitmapPointer + 1
    adc #>BITMAP_ROW_BYTES
    sta captionBitmapPointer + 1
    inc glyphRow
    lda glyphRow
    cmp #GLYPH_CELL_ROWS
    bne drawGlyphRow
    rts

typedPagesToClear: .byte 0
musicCalls: .byte 0
lastMusicBeat: .byte 0
logoHopping: .byte 0
logoSettlingFrames: .byte 0
logoSide: .byte LOGO_SIDE_RIGHT
logoSidesLow: .byte <logoRightOfAnd, <logoLeftOfAnd
logoSidesHigh: .byte >logoRightOfAnd, >logoLeftOfAnd
typedLettersShown: .byte 0
typedFramesLeft: .byte 0
glyphRow: .byte 0
glyphRowMask: .byte 0
typedLetterIntervals:
    .fill TYPED_LETTER_COUNT, typedLetterFrame(i + 1) - typedLetterFrame(i)
    .byte 0
typedLetterGlyphs:
    .fill TYPED_LETTER_COUNT, TYPED_LETTER_GLYPHS.get(i)
typedLetterBitmapsLow:
    .fill TYPED_LETTER_COUNT, <typedLetterBitmap(i)
typedLetterBitmapsHigh:
    .fill TYPED_LETTER_COUNT, >typedLetterBitmap(i)
