.function multicolorRow(pattern) {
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

.function hiresRow(pattern) {
    .var value = 0
    .for (var i = 0; i < 8; i++) {
        .eval value = value * 2
        .if (pattern.charAt(i) == '#') .eval value = value + 1
    }
    .return value
}

.macro MulticolorChar(row0, row1, row2, row3, row4, row5, row6, row7) {
    .byte multicolorRow(row0), multicolorRow(row1), multicolorRow(row2), multicolorRow(row3)
    .byte multicolorRow(row4), multicolorRow(row5), multicolorRow(row6), multicolorRow(row7)
}

.function dialRow(row, needleDirection) {
    .var ring = List().add(
        "..####..",
        ".#....#.",
        "#......#",
        "#......#",
        "#......#",
        "#......#",
        ".#....#.",
        "..####..")
    .var value = hiresRow(ring.get(row))
    .var centreColumns = %00011000
    .if (needleDirection == 0 && row >= 1 && row <= 4) .eval value = value | centreColumns
    .if (needleDirection == 1 && (row == 3 || row == 4)) .eval value = value | %00011110
    .if (needleDirection == 2 && row >= 3 && row <= 6) .eval value = value | centreColumns
    .if (needleDirection == 3 && (row == 3 || row == 4)) .eval value = value | %01111000
    .return value
}

.function wireRow(row, links) {
    .var centreColumns = %00011000
    .var centreRow = row == 3 || row == 4
    .var value = 0
    .if (links != 0 && centreRow) .eval value = centreColumns
    .if ((links & 1) != 0 && row <= 4) .eval value = value | centreColumns
    .if ((links & 2) != 0 && centreRow) .eval value = value | %00011111
    .if ((links & 4) != 0 && row >= 3) .eval value = value | centreColumns
    .if ((links & 8) != 0 && centreRow) .eval value = value | %11111000
    .return value
}

* = CHARSET + CH_POWERLINE * 8 "Charset"
    MulticolorChar(
        "..c.",
        "..c.",
        "..c.",
        "..c.",
        "..c.",
        "..c.",
        "..c.",
        "..c.")
    MulticolorChar(
        "....",
        "....",
        "....",
        "cccc",
        "cccc",
        "....",
        "....",
        "....")
    MulticolorChar(
        "aaaa",
        "aaaa",
        "....",
        "....",
        "....",
        "....",
        "....",
        "....")
    MulticolorChar(
        "aaaa",
        "aaaa",
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "abbb")
    MulticolorChar(
        "aaaa",
        "aaaa",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb")
    MulticolorChar(
        "aaaa",
        "aaaa",
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "bbba")
    MulticolorChar(
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "abbb")
    MulticolorChar(
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb")
    MulticolorChar(
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "bbba")
    MulticolorChar(
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "abbb",
        "aaaa",
        "aaaa")
    MulticolorChar(
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "aaaa",
        "aaaa")
    MulticolorChar(
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "bbba",
        "aaaa",
        "aaaa")
    MulticolorChar(
        "acaa",
        "acaa",
        "bcbb",
        "bcbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb")
    MulticolorChar(
        "bbbb",
        "bbbb",
        "bbbb",
        "bbbb",
        "bcbb",
        "bcbb",
        "acaa",
        "acaa")
    MulticolorChar(
        "cccc",
        "cccc",
        "cccc",
        "cccc",
        "cccc",
        "cccc",
        "cccc",
        "cccc")

* = CHARSET + CH_DIAL * 8 "Dial chars"
    .for (var needleDirection = 0; needleDirection < 4; needleDirection++) {
        .for (var row = 0; row < 8; row++) .byte dialRow(row, needleDirection)
    }

* = CHARSET + CH_WIRE * 8 "Wire chars"
    .for (var links = 0; links < 16; links++) {
        .for (var row = 0; row < 8; row++) .byte wireRow(row, links)
    }

* = $3fff "Idle graphics byte"
    .byte 0
