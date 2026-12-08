.function multicolorRow(pattern) {
    .if (pattern.size() != 4) .error "char row must be 4 columns: " + pattern
    .var value = 0
    .for (var i = 0; i < 4; i++) {
        .var symbol = pattern.charAt(i)
        .var bits = 0
        .if (symbol == 'a') .eval bits = 1
        .if (symbol == 'b') .eval bits = 2
        .if (symbol == 'c') .eval bits = 3
        .eval value = value * 4 + bits
    }
    .return value
}

.macro MulticolorChar(rows) {
    .for (var row = 0; row < 8; row++) .byte multicolorRow(rows.get(row))
}

* = CHARSET "Charset"
    .fill 8, 0
    MulticolorChar(List().add(
        "cbbb",
        "caab",
        "caab",
        "caab",
        "caab",
        "caab",
        "caab",
        "cccc"))

.function hiresRow(pattern) {
    .if (pattern.size() != 8) .error "hires char row must be 8 columns: " + pattern
    .var value = 0
    .for (var i = 0; i < 8; i++) {
        .eval value = value * 2
        .if (pattern.charAt(i) == '#') .eval value = value + 1
    }
    .return value
}

.macro HiresChar(rows) {
    .for (var row = 0; row < 8; row++) .byte hiresRow(rows.get(row))
}

.var gemRows = List().add(
    "........",
    "...##...",
    "..#.##..",
    "..#.##..",
    ".##.###.",
    ".##.###.",
    "##.#####",
    "........").lock()

    HiresChar(gemRows)
    HiresChar(gemRows)
    HiresChar(gemRows)
    HiresChar(List().add(
        "........",
        ".##.....",
        "#..#....",
        "#..#####",
        "#..#.#.#",
        ".##.....",
        "........",
        "........"))
    HiresChar(List().add(
        "...##...",
        "...##...",
        "########",
        ".######.",
        "..####..",
        ".##..##.",
        "##....##",
        "........"))
    MulticolorChar(List().add(
        "cccc",
        "cbac",
        "cbac",
        "cccc",
        "cbac",
        "cbac",
        "cbac",
        "cbac"))
    MulticolorChar(List().add(
        "cbac",
        "cbac",
        "c..c",
        "c..c",
        "cb.c",
        "cb.c",
        "cbac",
        "cbac"))
    MulticolorChar(List().add(
        "cbac",
        "cbac",
        "cbac",
        "cbac",
        "cccc",
        "cbac",
        "cbac",
        "cccc"))
