.const CREDITS_FONT_SIZE = 64 * 8
.var creditsFontFile = LoadBinary("comic_sans.bin")
.const POLISH_L = "@"
.var polishLRows = List().add($20, $20, $28, $30, $60, $26, $38, $00).lock()
.var creditNames = List().add(
    "KOMEK", "TOMXX", "KD", "TECT", "LEON", "VOID", "PHOWIEC", "PIANA",
    "DON RAFITO", "ARI", "RETRO CH" + POLISH_L + "OP", "ERIK", "BESZCZA", "LOUIE", "SLEEVA",
    "RETRO BAJTEL", "JACKAL", "BOBER8BIT", "EDIMAN", "ZSOMBOR", "HERY",
    "ENEY666", "JACKMF", "DRAKON", "M.SOBCZYK", "DEADMAN").lock()
.var creditColorList = List().add(RED, BLUE, PURPLE, GREEN).lock()
.const CREDITS_CAPTION = "BEST WISHES FROM:"
.const CREDITS_CAPTION_ROW = 1
.const CREDITS_CAPTION_COLOR = BLACK
.const CREDITS_LEFT = 14
.const CREDITS_WIDTH = 40 - CREDITS_LEFT
.const ROWS_BETWEEN_NAMES = 2
.const GLYPH_FIRST_CHAR = 64
.const GLYPH_CHARS = 2
.const GLYPH_SIZE = GLYPH_CHARS * 8

.function creditsColumn(text) {
    .return CREDITS_LEFT + floor((CREDITS_WIDTH - text.size()) / 2)
}

.function glyphIndex(glyphs, character) {
    .for (var index = 0; index < glyphs.size(); index++) {
        .if (glyphs.get(index) == character) {
            .return index
        }
    }
    .return -1
}

.var glyphList = List()
.var creditCharList = List()
.var creditStartList = List()
.for (var nameIndex = 0; nameIndex < creditNames.size(); nameIndex++) {
    .var name = creditNames.get(nameIndex)
    .eval creditStartList.add(creditCharList.size())
    .for (var position = 0; position < name.size(); position++) {
        .var character = name.substring(position, position + 1)
        .if (glyphIndex(glyphList, character) < 0) {
            .eval glyphList.add(character)
        }
        .eval creditCharList.add(GLYPH_FIRST_CHAR + glyphIndex(glyphList, character) * GLYPH_CHARS)
    }
    .assert "Credit name " + name + " must fit its columns", name.size() <= CREDITS_WIDTH, true
}
.assert "Credit characters must fit one byte index", creditCharList.size() <= 256, true
.assert "Glyphs must fit two rotated pages", glyphList.size() <= 32, true
