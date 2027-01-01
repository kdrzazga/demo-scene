.const SNOW_CAPTION_COLOR = PURPLE
.const SNOW_LETTER_ROWS = 6
.const SNOW_LETTER_GAP = 2
.const SNOW_WORD_GAP = 2
.const NO_LANDING_ROW = $ff

.var snowLetters = Hashtable()
.eval snowLetters.put("M", List().add(
    " ******* ",
    "*   *   *",
    "*   *   *",
    "*       *",
    "*       *",
    "*       *"))
.eval snowLetters.put("E", List().add(
    "*****",
    "*    ",
    "**** ",
    "*    ",
    "*    ",
    "*****"))
.eval snowLetters.put("R", List().add(
    "**** ",
    "*   *",
    "*   *",
    "**** ",
    "*   *",
    "*   *"))
.eval snowLetters.put("Y", List().add(
    "*   *",
    "*   *",
    "*   *",
    " ****",
    "    *",
    "**** "))
.eval snowLetters.put("X", List().add(
    "*   *",
    "*   *",
    " *** ",
    " * * ",
    "*   *",
    "*   *"))
.eval snowLetters.put("-", List().add(
    "     ",
    "     ",
    "     ",
    "*****",
    "     ",
    "     "))
.eval snowLetters.put("A", List().add(
    " *** ",
    "*   *",
    "*   *",
    "*****",
    "*   *",
    "*   *"))
.eval snowLetters.put("S", List().add(
    " ****",
    "*    ",
    " *** ",
    "    *",
    "    *",
    "**** "))

.var snowWords = List().add("MERRY", "X-MAS").lock()

.function snowWordWidth(word) {
    .var width = SNOW_LETTER_GAP * (word.size() - 1)
    .for (var index = 0; index < word.size(); index++) {
        .eval width = width + snowLetters.get(word.substring(index, index + 1)).get(0).size()
    }
    .return width
}

.var landingRowsByColumn = List()
.for (var column = 0; column < 40; column++) {
    .eval landingRowsByColumn.add(List())
}
.for (var wordIndex = snowWords.size() - 1; wordIndex >= 0; wordIndex--) {
    .var word = snowWords.get(wordIndex)
    .var captionRows = snowWords.size() * SNOW_LETTER_ROWS + (snowWords.size() - 1) * SNOW_WORD_GAP
    .var wordTop = floor((25 - captionRows) / 2) + wordIndex * (SNOW_LETTER_ROWS + SNOW_WORD_GAP)
    .var letterLeft = floor((40 - snowWordWidth(word)) / 2)
    .for (var index = 0; index < word.size(); index++) {
        .var shape = snowLetters.get(word.substring(index, index + 1))
        .for (var x = 0; x < shape.get(0).size(); x++) {
            .for (var y = SNOW_LETTER_ROWS - 1; y >= 0; y--) {
                .if (shape.get(y).substring(x, x + 1) == "*") {
                    .eval landingRowsByColumn.get(letterLeft + x).add(wordTop + y)
                }
            }
        }
        .eval letterLeft = letterLeft + shape.get(0).size() + SNOW_LETTER_GAP
    }
}

.var landingRowList = List()
.var landingRowStarts = List()
.for (var column = 0; column < 40; column++) {
    .eval landingRowStarts.add(landingRowList.size())
    .for (var index = 0; index < landingRowsByColumn.get(column).size(); index++) {
        .eval landingRowList.add(landingRowsByColumn.get(column).get(index))
    }
    .eval landingRowList.add(NO_LANDING_ROW)
}
.var starRowList = List()
.var starColumnList = List()
.for (var row = 0; row < 25; row++) {
    .for (var column = 0; column < 40; column++) {
        .for (var index = 0; index < landingRowsByColumn.get(column).size(); index++) {
            .if (landingRowsByColumn.get(column).get(index) == row) {
                .eval starRowList.add(row)
                .eval starColumnList.add(column)
            }
        }
    }
}
.assert "Stars must fit one byte index", starRowList.size() <= 255, true
.assert "Landing rows must fit one byte index", landingRowList.size() <= 256, true
.for (var index = 0; index < snowWords.size(); index++) {
    .assert "Snow word " + snowWords.get(index) + " must fit the screen", snowWordWidth(snowWords.get(index)) <= 40, true
}
