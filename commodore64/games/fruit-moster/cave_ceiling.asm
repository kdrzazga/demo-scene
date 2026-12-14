.const CEILING_ROWS = 4
.const CEILING_PATTERN_COLUMNS = 20
.var stalactiteDepths = List().add(
    12, 11, 11, 20, 25, 29, 32, 14, 11, 8, 7, 6, 5, 5, 7, 9, 10, 9, 9, 9,
    13, 15, 20, 23, 25, 26, 25, 24, 27, 27, 22, 19, 15, 14, 12, 11, 10, 9, 9, 9,
    9, 20, 19, 16, 12, 11, 9, 7, 6, 5, 4, 4, 4, 5, 6, 11, 15, 23, 26, 19,
    10, 7, 6, 4, 3, 3, 2, 2, 3, 18, 15, 12, 13, 16, 15, 11, 8, 7, 6, 5,
    4, 4, 6, 10, 8, 8, 9, 10, 11, 13, 18, 19, 22, 23, 19, 16, 16, 16, 17, 19,
    20, 21, 21, 19, 17, 16, 16, 17, 19, 19, 15, 15, 16, 17, 18, 20, 22, 24, 27, 28,
    20, 11, 9, 7, 6, 5, 5, 5, 6, 4, 4, 4, 6, 7, 9, 11, 13, 15, 18, 11,
    8, 8, 9, 12, 14, 16, 18, 20, 14, 12, 11, 11, 12, 14, 16, 19, 21, 11, 13, 19).lock()
.errorif stalactiteDepths.size() != CEILING_PATTERN_COLUMNS * 8, "the ceiling pattern needs one depth per pixel column"

.var ceilingCharacters = List()
.var ceilingCells = List()
.var ceilingCharacterNumbers = Hashtable()
.for (var row = 0; row < CEILING_ROWS; row++) {
    .for (var column = 0; column < CEILING_PATTERN_COLUMNS; column++) {
        .var lines = List()
        .var key = ""
        .var ink = 0
        .for (var line = 0; line < 8; line++) {
            .var value = 0
            .for (var pixel = 0; pixel < 8; pixel++) {
                .eval value = value * 2
                .if (stalactiteDepths.get(column * 8 + pixel) > row * 8 + line) .eval value = value + 1
            }
            .eval lines.add(value)
            .eval key = key + value + ","
            .eval ink = ink + value
        }
        .if (ink == 0) {
            .eval ceilingCells.add(-1)
        } else {
            .if (!ceilingCharacterNumbers.containsKey(key)) {
                .eval ceilingCharacterNumbers.put(key, ceilingCharacters.size())
                .eval ceilingCharacters.add(lines)
            }
            .eval ceilingCells.add(ceilingCharacterNumbers.get(key))
        }
    }
}
