.const SIMPLE_LOGO_LETTER_COUNT = 4
.const SIMPLE_LOGO_SPRITES_PER_LETTER = 2
.const SIMPLE_LOGO_SPRITE_COUNT = SIMPLE_LOGO_LETTER_COUNT * SIMPLE_LOGO_SPRITES_PER_LETTER
.const SIMPLE_LOGO_SCALE_X = 6
.const SIMPLE_LOGO_SCALE_Y = 3
.const SIMPLE_LOGO_GLYPH_ROWS = 7
.const SIMPLE_LOGO_LETTER_WIDTH = 8 * SIMPLE_LOGO_SCALE_X

.var simpleLogoGlyphK = List().add(
    ".##..##.",
    ".##.##..",
    ".####...",
    ".###....",
    ".####...",
    ".##.##..",
    ".##..##.").lock()

.var simpleLogoGlyphAmpersand = List().add(
    "..####..",
    ".##..##.",
    "..####..",
    "..###...",
    ".##..###",
    ".##..##.",
    "..######").lock()

.var simpleLogoGlyphA = List().add(
    "...##...",
    "..####..",
    ".##..##.",
    ".######.",
    ".##..##.",
    ".##..##.",
    ".##..##.").lock()

.var simpleLogoGlyphPlus = List().add(
    "........",
    "...##...",
    "...##...",
    ".######.",
    "...##...",
    "...##...",
    "........").lock()

.var simpleLogoGlyphs = List().add(
    simpleLogoGlyphK,
    simpleLogoGlyphAmpersand,
    simpleLogoGlyphA,
    simpleLogoGlyphPlus).lock()

.function simpleLogoPixel(glyph, spriteRow, spriteColumn) {
    .var glyphRow = glyph.get(floor(spriteRow / SIMPLE_LOGO_SCALE_Y))
    .var glyphColumn = floor(spriteColumn / SIMPLE_LOGO_SCALE_X)
    .return glyphRow.substring(glyphColumn, glyphColumn + 1) == "#"
}

.function simpleLogoByte(glyph, half, spriteRow, byteIndex) {
    .var value = 0
    .for (var bit = 0; bit < 8; bit++) {
        .var spriteColumn = half * 24 + byteIndex * 8 + bit
        .if (simpleLogoPixel(glyph, spriteRow, spriteColumn)) {
            .eval value = value | (128 >> bit)
        }
    }
    .return value
}

.macro SimpleLogoSprites() {
    .for (var letter = 0; letter < SIMPLE_LOGO_LETTER_COUNT; letter++) {
        .var glyph = simpleLogoGlyphs.get(letter)
        .for (var half = 0; half < SIMPLE_LOGO_SPRITES_PER_LETTER; half++) {
            .for (var spriteRow = 0; spriteRow < SIMPLE_LOGO_GLYPH_ROWS * SIMPLE_LOGO_SCALE_Y; spriteRow++) {
                .for (var byteIndex = 0; byteIndex < 3; byteIndex++) {
                    .byte simpleLogoByte(glyph, half, spriteRow, byteIndex)
                }
            }
            .byte 0
        }
    }
}
