#importonce
.const TYPED_FRAMES_PER_SECOND = 50
.const TYPED_START_DELAY_FRAMES = 2 * TYPED_FRAMES_PER_SECOND
.const TYPED_CHAR_DELAY_FRAMES = TYPED_FRAMES_PER_SECOND / 2

.const TYPED_GLYPH_WIDTH = 5
.const TYPED_GLYPH_HEIGHT = 7

.var typedGlyphs = List().add(
    List().add(
        "#...#",
        "#..#.",
        "#.#..",
        "##...",
        "#.#..",
        "#..#.",
        "#...#"),
    List().add(
        ".##..",
        "#..#.",
        "#.#..",
        ".#...",
        "#.#.#",
        "#..#.",
        ".##.#"),
    List().add(
        ".###.",
        "#...#",
        "#...#",
        "#####",
        "#...#",
        "#...#",
        "#...#"),
    List().add(
        ".....",
        "..#..",
        "..#..",
        "#####",
        "..#..",
        "..#..",
        ".....")).lock()
.const TYPED_GLYPH_COUNT = typedGlyphs.size()

.const TYPED_PAIR_SCREEN_HIGH = 1
.const TYPED_PAIR_SCREEN_LOW = 2
.const TYPED_PAIR_COLOR_RAM = 3
.var typedGlyphPairs = List().add(TYPED_PAIR_SCREEN_HIGH, TYPED_PAIR_SCREEN_LOW, TYPED_PAIR_COLOR_RAM, TYPED_PAIR_SCREEN_LOW).lock()
.const TYPED_TEXT_SCREEN_VALUE = (LIGHT_RED << 4) | BLACK
.const TYPED_TEXT_COLOR_RAM_VALUE = BLUE

.struct TypedText {picture, bitmapState, bytesPerGlyph, touchedCells}

.function typedOriginalBitmapByte(picture, offset) {
    .return picture.uget(2 + offset)
}

.function typedGlyphLeft(textLeft, glyphGap, index) {
    .return textLeft + index * (TYPED_GLYPH_WIDTH + glyphGap)
}

.function typedTextWidth(glyphGap) {
    .return TYPED_GLYPH_COUNT * TYPED_GLYPH_WIDTH + (TYPED_GLYPH_COUNT - 1) * glyphGap
}

.function buildTypedText(picture, textLeft, glyphGap, columnTops, columnBottoms) {
    .var bitmapState = Hashtable()
    .var bytesPerGlyph = List()
    .var touchedCells = Hashtable()
    .for (var index = 0; index < TYPED_GLYPH_COUNT; index++) {
        .var glyph = typedGlyphs.get(index)
        .var touched = Hashtable()
        .var pair = typedGlyphPairs.get(index)
        .for (var column = 0; column < TYPED_GLYPH_WIDTH; column++) {
            .var pixelX = typedGlyphLeft(textLeft, glyphGap, index) + column
            .var top = columnTops.get(pixelX - textLeft)
            .var bottom = columnBottoms.get(pixelX - textLeft)
            .for (var y = floor(top); y <= ceil(bottom); y++) {
                .var v = (y + 0.5 - top) / (bottom - top)
                .if (v >= 0 && v < 1) {
                    .var glyphRow = floor(v * TYPED_GLYPH_HEIGHT)
                    .if (glyph.get(glyphRow).charAt(column) == '#') {
                        .var cellColumn = floor(pixelX / 4)
                        .var cellRow = floor(y / 8)
                        .var offset = cellRow * 320 + cellColumn * 8 + mod(y, 8)
                        .var shift = (3 - mod(pixelX, 4)) * 2
                        .var current = typedOriginalBitmapByte(picture, offset)
                        .if (bitmapState.containsKey(offset)) {
                            .eval current = bitmapState.get(offset)
                        }
                        .eval bitmapState.put(offset, (current & ($ff ^ (3 << shift))) | (pair << shift))
                        .eval touched.put(offset, true)
                        .eval touchedCells.put(cellRow * 40 + cellColumn, true)
                    }
                }
            }
        }
        .var bytesAfterGlyph = Hashtable()
        .var offsets = touched.keys()
        .for (var i = 0; i < offsets.size(); i++) {
            .var offset = offsets.get(i).asNumber()
            .eval bytesAfterGlyph.put(offset, bitmapState.get(offset))
        }
        .eval bytesPerGlyph.add(bytesAfterGlyph)
    }
    .return TypedText(picture, bitmapState, bytesPerGlyph, touchedCells)
}

.function typedTextCoversOnlyPlainCells(text) {
    .var cells = text.touchedCells.keys()
    .var plain = true
    .for (var i = 0; i < cells.size(); i++) {
        .var cell = cells.get(i).asNumber()
        .var row = floor(cell / 40)
        .var column = mod(cell, 40)
        .for (var line = 0; line < 8; line++) {
            .if (typedOriginalBitmapByte(text.picture, row * 320 + column * 8 + line) != 0) {
                .eval plain = false
            }
        }
    }
    .return plain
}

.struct TypedTextWriteGroup { value, offsets }

.function typedTextGroupByValue(offsets, valueAt) {
    .var offsetsByValue = Hashtable()
    .for (var i = 0; i < offsets.size(); i++) {
        .var offset = offsets.get(i)
        .var value = valueAt.get(i)
        .if (!offsetsByValue.containsKey(value)) {
            .eval offsetsByValue.put(value, List())
        }
        .eval offsetsByValue.get(value).add(offset)
    }
    .var groups = List()
    .var values = offsetsByValue.keys()
    .for (var i = 0; i < values.size(); i++) {
        .var value = values.get(i).asNumber()
        .eval groups.add(TypedTextWriteGroup(value, offsetsByValue.get(value).lock()))
    }
    .return groups.lock()
}

.function typedTextGlyphGroups(text, index) {
    .var bytesAfterGlyph = text.bytesPerGlyph.get(index)
    .var keys = bytesAfterGlyph.keys()
    .var offsets = List()
    .var values = List()
    .for (var i = 0; i < keys.size(); i++) {
        .var offset = keys.get(i).asNumber()
        .eval offsets.add(offset)
        .eval values.add(bytesAfterGlyph.get(offset))
    }
    .return typedTextGroupByValue(offsets, values)
}

.function typedTextEraseGroups(text) {
    .var keys = text.bitmapState.keys()
    .var offsets = List()
    .var values = List()
    .for (var i = 0; i < keys.size(); i++) {
        .var offset = keys.get(i).asNumber()
        .eval offsets.add(offset)
        .eval values.add(typedOriginalBitmapByte(text.picture, offset))
    }
    .return typedTextGroupByValue(offsets, values)
}

.macro TypedTextDrawGlyph(text, index, bitmap) {
    .var groups = typedTextGlyphGroups(text, index)
    .for (var i = 0; i < groups.size(); i++) {
        lda #groups.get(i).value
        .for (var j = 0; j < groups.get(i).offsets.size(); j++) {
            sta bitmap + groups.get(i).offsets.get(j)
        }
    }
}

.macro TypedTextErase(text, bitmap) {
    .var groups = typedTextEraseGroups(text)
    .for (var i = 0; i < groups.size(); i++) {
        lda #groups.get(i).value
        .for (var j = 0; j < groups.get(i).offsets.size(); j++) {
            sta bitmap + groups.get(i).offsets.get(j)
        }
    }
}

.macro TypedTextPrepareColors(text, screen, colorRam) {
    .var cells = text.touchedCells.keys()
    lda #TYPED_TEXT_SCREEN_VALUE
    .for (var i = 0; i < cells.size(); i++) {
        sta screen + cells.get(i).asNumber()
    }
    lda #TYPED_TEXT_COLOR_RAM_VALUE
    .for (var i = 0; i < cells.size(); i++) {
        sta colorRam + cells.get(i).asNumber()
    }
}
