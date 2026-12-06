#importonce
#import "typed-text.asm"

.const SANTA_PICTURE_FILE = "santa(2).kla"

.const SANTA_START_DELAY_FRAMES = TYPED_START_DELAY_FRAMES
.const SANTA_CHAR_DELAY_FRAMES = TYPED_CHAR_DELAY_FRAMES
.const SANTA_END_DELAY_FRAMES = 5 * TYPED_FRAMES_PER_SECOND

.const SANTA_MONITOR_LEFT = 114
.const SANTA_MONITOR_RIGHT = 147
.const SANTA_MONITOR_TOP_LEFT = 58
.const SANTA_MONITOR_TOP_RIGHT = 68
.const SANTA_MONITOR_BOTTOM_LEFT = 139
.const SANTA_MONITOR_BOTTOM_RIGHT = 160

.const SANTA_TEXT_TOP = 0.26
.const SANTA_TEXT_BOTTOM = 0.74
.const SANTA_TEXT_LEFT = 118
.const SANTA_GLYPH_GAP = 2

.var santaPicture = LoadBinary(SANTA_PICTURE_FILE)

.function santaMonitorTop(u) {
    .return SANTA_MONITOR_TOP_LEFT + (SANTA_MONITOR_TOP_RIGHT - SANTA_MONITOR_TOP_LEFT) * u
}

.function santaMonitorBottom(u) {
    .return SANTA_MONITOR_BOTTOM_LEFT + (SANTA_MONITOR_BOTTOM_RIGHT - SANTA_MONITOR_BOTTOM_LEFT) * u
}

.var santaColumnTops = List()
.var santaColumnBottoms = List()
.for (var column = 0; column < typedTextWidth(SANTA_GLYPH_GAP); column++) {
    .var u = (SANTA_TEXT_LEFT + column + 0.5 - SANTA_MONITOR_LEFT) / (SANTA_MONITOR_RIGHT - SANTA_MONITOR_LEFT)
    .var top = santaMonitorTop(u)
    .var height = santaMonitorBottom(u) - top
    .eval santaColumnTops.add(top + SANTA_TEXT_TOP * height)
    .eval santaColumnBottoms.add(top + SANTA_TEXT_BOTTOM * height)
}

.var santaText = buildTypedText(santaPicture, SANTA_TEXT_LEFT, SANTA_GLYPH_GAP, santaColumnTops, santaColumnBottoms)

.assert "Santa text must only cover plain background cells", typedTextCoversOnlyPlainCells(santaText), true
.assert "Santa text must stay left of the monitor edge", SANTA_TEXT_LEFT + typedTextWidth(SANTA_GLYPH_GAP) <= SANTA_MONITOR_RIGHT, true
