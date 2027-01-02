#importonce

.const CORNER_LOGO_COLUMNS = 5
.const CORNER_LOGO_ROWS = 4
.const CORNER_LOGO_CELLS = CORNER_LOGO_COLUMNS * CORNER_LOGO_ROWS
.const CORNER_COUNT = 4
.const NO_LOGO = 4
.const EMPTY_CELL = 32
.const LOGO_CHARS_START = 192
.const SINGLE_LOGO_ROUNDS = 3
.const SINGLE_LOGO_STEPS = SINGLE_LOGO_ROUNDS * CORNER_COUNT

.var cornerLogoCodes = List().add(
    List().add(224, 233, 244, 223,  32,
               224, 105, 244, 244,  32,
               224, 223, 166, 224, 219,
               234, 224, 244, 244,  32),
    List().add(224, 233, 244, 223,  32,
               224, 105, 244, 244,  32,
               224, 223, 166, 224,  32,
               234, 224, 244, 244,  32),
    List().add(224, 233, 244, 223,  32,
               224, 105, 244, 244,  32,
               224, 223, 166, 224, 171,
               234, 224, 244, 244,  32),
    List().add(224, 233, 244, 223,  32,
               224, 105, 244, 244,  32,
               224, 223, 224, 224,  32,
               234, 224, 244, 244,  32),
    List().add( 32,  32,  32,  32,  32,
                32,  32,  32,  32,  32,
                32,  32,  32,  32,  32,
                32,  32,  32,  32,  32)).lock()
.var cornerLogoTopColors = List().add(BLUE, LIGHT_GREEN, DARK_GRAY, ORANGE, WHITE).lock()
.var cornerLogoBottomColors = List().add(RED, GREEN, BLACK, BROWN, WHITE).lock()
.var cornerRowList = List().add(0, 0, 21, 21).lock()
.var cornerColumnList = List().add(0, 35, 0, 35).lock()

.var shuffledLogos = List().add(
    List().add(0, 1, 2, 3),
    List().add(1, 0, 3, 2),
    List().add(3, 2, 1, 0),
    List().add(2, 3, 0, 1),
    List().add(0, 1, 2, 3),
    List().add(2, 0, 3, 1),
    List().add(3, 2, 1, 0),
    List().add(1, 3, 0, 2),
    List().add(0, 1, 2, 3),
    List().add(3, 1, 2, 0),
    List().add(3, 2, 1, 0),
    List().add(0, 2, 1, 3)).lock()

.var logoCharList = List()
.for (var logo = 0; logo < cornerLogoCodes.size(); logo++) {
    .for (var cell = 0; cell < CORNER_LOGO_CELLS; cell++) {
        .var code = cornerLogoCodes.get(logo).get(cell)
        .if (code != EMPTY_CELL && logoCharIndex(code) < 0) {
            .eval logoCharList.add(code)
        }
    }
}
.assert "Logo characters must fit the charset", LOGO_CHARS_START + logoCharList.size() <= 256, true

.function logoCharIndex(code) {
    .for (var index = 0; index < logoCharList.size(); index++) {
        .if (logoCharList.get(index) == code) {
            .return index
        }
    }
    .return -1
}

.macro CornerLogoChars() {
    .for (var logo = 0; logo < cornerLogoCodes.size(); logo++) {
        .for (var cell = 0; cell < CORNER_LOGO_CELLS; cell++) {
            .var code = cornerLogoCodes.get(logo).get(cell)
            .byte code == EMPTY_CELL ? EMPTY_CELL : LOGO_CHARS_START + logoCharIndex(code)
        }
    }
}

.macro CornerLogoColors() {
    .for (var logo = 0; logo < cornerLogoCodes.size(); logo++) {
        .for (var cell = 0; cell < CORNER_LOGO_CELLS; cell++) {
            .var color = cell < CORNER_LOGO_CELLS / 2 ? cornerLogoTopColors.get(logo) : cornerLogoBottomColors.get(logo)
            .byte cornerLogoCodes.get(logo).get(cell) == EMPTY_CELL ? WHITE : color
        }
    }
}

.macro CornerLogoArrangements() {
    .for (var step = 0; step < SINGLE_LOGO_STEPS; step++) {
        .fill CORNER_COUNT, i == mod(step, CORNER_COUNT) ? i : NO_LOGO
    }
    .fill CORNER_COUNT, NO_LOGO
    .for (var step = 0; step < shuffledLogos.size(); step++) {
        .fill CORNER_COUNT, shuffledLogos.get(step).get(i)
    }
}
