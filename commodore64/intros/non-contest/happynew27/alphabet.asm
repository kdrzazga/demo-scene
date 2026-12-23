#importonce
#import "alphabet_glyph_sizes.asm"

.const ALPHABET_TEXT_END = 0
.const ALPHABET_NEW_LINE = $fe
.const ALPHABET_SPACE = $ff
.const ALPHABET_SPACE_CELLS = 2
.const ALPHABET_SCREEN_COLUMNS = 40
.const ALPHABET_SCREEN_ROWS = 25
.const ALPHABET_BITMAP_ROW_BYTES = ALPHABET_SCREEN_COLUMNS * 8
.const ALPHABET_TEXT_POINTER = $f7
.const ALPHABET_GLYPH_POINTER = $f9
.const ALPHABET_BITMAP_POINTER = $fb
.const ALPHABET_SCREEN_POINTER = $fd

.function alphabetCode(character) {
    .if (character == ' ') .return ALPHABET_SPACE
    .for (var index = 0; index < ALPHABET_CHARACTERS.size(); index++) {
        .if (ALPHABET_CHARACTERS.charAt(index) == character) .return index + 1
    }
    .error "No glyph for '" + character + "' in alfabet(1).art"
}

.function alphabetCaptionLines(caption) {
    .var lines = List()
    .var line = ""
    .for (var index = 0; index < caption.size(); index++) {
        .var character = caption.charAt(index)
        .if (character == @"\n") {
            .eval lines.add(line)
            .eval line = ""
        } else {
            .eval line = line + character
        }
    }
    .eval lines.add(line)
    .return lines
}

.function alphabetLineCellWidth(line) {
    .var cells = 0
    .for (var index = 0; index < line.size(); index++) {
        .var code = alphabetCode(line.charAt(index))
        .if (code == ALPHABET_SPACE) .eval cells = cells + ALPHABET_SPACE_CELLS
        .if (code != ALPHABET_SPACE) .eval cells = cells + ALPHABET_GLYPH_CELL_WIDTHS.get(code - 1)
    }
    .return cells
}

.function alphabetCaptionCellHeight(caption) {
    .return alphabetCaptionLines(caption).size() * ALPHABET_GLYPH_CELL_ROWS
}

.function alphabetCenteredRow(caption) {
    .var height = alphabetCaptionCellHeight(caption)
    .if (height > ALPHABET_SCREEN_ROWS) .error "Caption is " + height + " cell rows tall, the screen has " + ALPHABET_SCREEN_ROWS
    .return floor((ALPHABET_SCREEN_ROWS - height) / 2)
}

.macro AlphabetCaptionText(caption) {
    .var lines = alphabetCaptionLines(caption)
    .for (var lineIndex = 0; lineIndex < lines.size(); lineIndex++) {
        .var line = lines.get(lineIndex)
        .var width = alphabetLineCellWidth(line)
        .assert "Caption line '" + line + "' must fit the screen width", width <= ALPHABET_SCREEN_COLUMNS, true
        .if (lineIndex > 0) .byte ALPHABET_NEW_LINE
        .byte floor((ALPHABET_SCREEN_COLUMNS - width) / 2)
        .for (var index = 0; index < line.size(); index++) {
            .byte alphabetCode(line.charAt(index))
        }
    }
    .byte ALPHABET_TEXT_END
}

.macro DrawAlphabetCaption(captionText, row) {
    lda #<captionText
    sta ALPHABET_TEXT_POINTER
    lda #>captionText
    sta ALPHABET_TEXT_POINTER + 1
    lda #row
    sta alphabetCursorRow
    jsr drawAlphabetCaption
}


drawAlphabetCaption:
    lda #0
    sta alphabetGlyphSlice
!drawSlice:
    lda ALPHABET_TEXT_POINTER
    sta alphabetLineStart
    lda ALPHABET_TEXT_POINTER + 1
    sta alphabetLineStart + 1
    lda alphabetCursorRow
    clc
    adc alphabetGlyphSlice
    sta alphabetSliceScreenRow
    jsr drawAlphabetLineSlice
    inc alphabetGlyphSlice
    lda alphabetGlyphSlice
    cmp #ALPHABET_GLYPH_CELL_ROWS
    beq !lineDone+
    lda alphabetLineStart
    sta ALPHABET_TEXT_POINTER
    lda alphabetLineStart + 1
    sta ALPHABET_TEXT_POINTER + 1
    jmp !drawSlice-
!lineDone:
    ldy #0
    lda (ALPHABET_TEXT_POINTER),y
    bne !nextLine+
    rts
!nextLine:
    jsr advanceAlphabetText
    lda alphabetCursorRow
    clc
    adc #ALPHABET_GLYPH_CELL_ROWS
    sta alphabetCursorRow
    jmp drawAlphabetCaption

drawAlphabetLineSlice:
    ldy #0
    lda (ALPHABET_TEXT_POINTER),y
    sta alphabetCursorColumn
    jsr advanceAlphabetText
!character:
    ldy #0
    lda (ALPHABET_TEXT_POINTER),y
    bne !notEnd+
    rts
!notEnd:
    cmp #ALPHABET_NEW_LINE
    bne !notNewLine+
    rts
!notNewLine:
    cmp #ALPHABET_SPACE
    bne !letter+
    lda alphabetCursorColumn
    clc
    adc #ALPHABET_SPACE_CELLS
    sta alphabetCursorColumn
    jmp !nextCharacter+
!letter:
    tax
    dex
    lda alphabetGlyphsLow,x
    sta ALPHABET_GLYPH_POINTER
    lda alphabetGlyphsHigh,x
    sta ALPHABET_GLYPH_POINTER + 1
    lda alphabetGlyphColors,x
    sta alphabetGlyphColor
    lda alphabetGlyphCellWidths,x
    sta alphabetGlyphWidth
    asl
    asl
    asl
    sta alphabetGlyphRowBytes

    ldy alphabetGlyphSlice
    beq !sliceFound+
!skipGlyphRow:
    lda ALPHABET_GLYPH_POINTER
    clc
    adc alphabetGlyphRowBytes
    sta ALPHABET_GLYPH_POINTER
    bcc !samePage+
    inc ALPHABET_GLYPH_POINTER + 1
!samePage:
    dey
    bne !skipGlyphRow-
!sliceFound:

    ldx alphabetSliceScreenRow
    ldy alphabetCursorColumn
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

    ldy #0
!copyBitmap:
    lda (ALPHABET_GLYPH_POINTER),y
    sta (ALPHABET_BITMAP_POINTER),y
    iny
    cpy alphabetGlyphRowBytes
    bne !copyBitmap-

    ldy alphabetGlyphWidth
    dey
    lda alphabetGlyphColor
!paintColors:
    sta (ALPHABET_SCREEN_POINTER),y
    dey
    bpl !paintColors-

    lda alphabetCursorColumn
    clc
    adc alphabetGlyphWidth
    sta alphabetCursorColumn
!nextCharacter:
    jsr advanceAlphabetText
    jmp !character-

advanceAlphabetText:
    inc ALPHABET_TEXT_POINTER
    bne !samePage+
    inc ALPHABET_TEXT_POINTER + 1
!samePage:
    rts

alphabetBufferOffset:     .byte 0
alphabetGlyphSlice:       .byte 0
alphabetSliceScreenRow:   .byte 0
alphabetLineStart:        .word 0
alphabetCursorColumn:     .byte 0
alphabetCursorRow:        .byte 0
alphabetGlyphWidth:       .byte 0
alphabetGlyphRowBytes:    .byte 0
alphabetGlyphColor:       .byte 0

alphabetBitmapRowsLow:          .fill ALPHABET_SCREEN_ROWS, <(ALPHABET_BITMAP + i * ALPHABET_BITMAP_ROW_BYTES)
alphabetBitmapRowsHigh:         .fill ALPHABET_SCREEN_ROWS, >(ALPHABET_BITMAP + i * ALPHABET_BITMAP_ROW_BYTES)
alphabetBitmapColumnOffsetsLow: .fill ALPHABET_SCREEN_COLUMNS, <(i * 8)
alphabetBitmapColumnOffsetsHigh:.fill ALPHABET_SCREEN_COLUMNS, >(i * 8)
alphabetScreenRowsLow:          .fill ALPHABET_SCREEN_ROWS, <(ALPHABET_SCREEN + i * ALPHABET_SCREEN_COLUMNS)
alphabetScreenRowsHigh:         .fill ALPHABET_SCREEN_ROWS, >(ALPHABET_SCREEN + i * ALPHABET_SCREEN_COLUMNS)

#if SINGLE_FILE
.label alphabetCodeEnd = *
*=ALPHABET_GLYPHS "Alphabet glyphs"
#import "alphabet_glyphs.asm"
.assert "Alphabet glyphs must end below the champagne bank", * <= CHAMPAGNE_BANK, true
*=alphabetCodeEnd "Anniversary scroller"
#else
#import "alphabet_glyphs.asm"
#endif
