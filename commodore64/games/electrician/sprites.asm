.function spritePixelBits(pattern, column) {
    .var symbol = pattern.charAt(column)
    .if (symbol == 's') .return 1
    .if (symbol == 'b') .return 2
    .if (symbol == 'h') .return 3
    .return 0
}

.function joinRows(upperRows, lowerRows) {
    .var rows = List()
    .for (var i = 0; i < upperRows.size(); i++) .eval rows.add(upperRows.get(i))
    .for (var i = 0; i < lowerRows.size(); i++) .eval rows.add(lowerRows.get(i))
    .return rows
}

.macro SpriteFrame(rows, mirrored) {
    .for (var row = 0; row < 21; row++) {
        .var pattern = rows.get(row)
        .for (var byteIndex = 0; byteIndex < 3; byteIndex++) {
            .var value = 0
            .for (var pixel = 0; pixel < 4; pixel++) {
                .var column = byteIndex * 4 + pixel
                .if (mirrored) .eval column = 11 - column
                .eval value = value * 4 + spritePixelBits(pattern, column)
            }
            .byte value
        }
    }
    .byte 0
}

.var electricianUpperBody = List().add(
    "....bbbb....",
    "...bbbbbbbb.",
    "....ssss....",
    "....s.ss....",
    "....ssss....",
    ".....ss.....",
    "...hbbbbh...",
    "..bbbbbbbb..",
    "..bbbbbbbb..",
    "..s.bbbb.s..",
    "....hhhh....",
    "....bbbb....",
    "....bbbb....").lock()

.var standingLegs = List().add(
    "....bbbb....",
    "....bb.bb...",
    "....bb.bb...",
    "....bb.bb...",
    "....bb.bb...",
    "....bb.bb...",
    "....bb.bb...",
    "....hh.hhh..").lock()

.var strideLegs = List().add(
    "....bbbb....",
    "...bb..bb...",
    "...bb..bb...",
    "..bb....bb..",
    "..bb....bb..",
    ".bb......bb.",
    ".bb......bb.",
    ".hh......hhh").lock()

.var passingLegs = List().add(
    "....bbbb....",
    ".....bbb....",
    ".....bb.b...",
    ".....bb.bb..",
    ".....bb..b..",
    ".....bb.....",
    ".....bb.....",
    ".....hhh....").lock()

.var jumpingLegs = List().add(
    "....bbbb....",
    "....bbbbbbb.",
    "...bb...bb..",
    "..bb....bb..",
    ".bb.....hh..",
    ".hhh........",
    "............",
    "............").lock()

.var climbingRows = List().add(
    "s...bbbb....",
    "b..bbbbbb...",
    "b...bbbb...s",
    "b...ssss...b",
    "bb...ss...bb",
    ".bbbbbbbbbb.",
    "..bbbbbbbb..",
    "..bbbbbbbb..",
    "...bbbbbb...",
    "....hhhh....",
    "....bbbb....",
    "....bbbb....",
    "...bb..bb...",
    "...bb..bb...",
    "...bb..bb...",
    "...bb..bb...",
    "...bb..bb...",
    "...bb..bb...",
    "...bb..bb...",
    "...bb..hh...",
    "...hh.......").lock()

.var reachingUpperBody = List().add(
    "....bbbb..s.",
    "...bbbbbb.b.",
    "....ssss..b.",
    "....s.ss..b.",
    "....ssss..b.",
    ".....ss...b.",
    "...hbbbbhbb.",
    "..bbbbbbbb..",
    "..bbbbbbbb..",
    "..s.bbbb....",
    "....hhhh....",
    "....bbbb....",
    "....bbbb....").lock()

.var duckingRows = List().add(
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "....bbbb....",
    "...bbbbbbbb.",
    "....ssss....",
    "....s.ss....",
    "....ssss....",
    "...hbbbbh...",
    "..bbbbbbbb..",
    "..bbbbbbbbb.",
    "...bbbbb.bb.",
    "...hhhh...b.",
    "..bbbbbb..b.",
    ".bb....bb.b.",
    ".bb....bb.s.",
    ".bb....bb...",
    ".hhh...hhh..").lock()


.function placedRows(firstRow, art) {
    .var rows = List()
    .for (var row = 0; row < 21; row++) {
        .var artRow = row - firstRow
        .if (artRow >= 0 && artRow < art.size()) {
            .eval rows.add(art.get(artRow))
        } else {
            .eval rows.add("............")
        }
    }
    .return rows
}

.macro BugFrame(rows, mirrored, flipped) {
    .for (var row = 0; row < 21; row++) {
        .var sourceRow = row
        .if (flipped) .eval sourceRow = 20 - row
        .var pattern = rows.get(sourceRow)
        .for (var byteIndex = 0; byteIndex < 3; byteIndex++) {
            .var value = 0
            .for (var pixel = 0; pixel < 4; pixel++) {
                .var column = byteIndex * 4 + pixel
                .if (mirrored) .eval column = 11 - column
                .eval value = value * 4 + spritePixelBits(pattern, column)
            }
            .byte value
        }
    }
    .byte 0
}

.var bugStretched = placedRows(7, List().add(
    "............",
    "............",
    "...bbbbb.hb.",
    "..bbbbbbbbbb",
    ".bbhbbhbbhb.",
    ".bbbbbbbbb..",
    "..s.s.s.s...",
    ".s.s.s.s.s..")).lock()

.var bugArched = placedRows(7, List().add(
    "............",
    "....bbb.....",
    "...bbbbb.hb.",
    "..bb.bbbbbbb",
    ".bb..hbbhbb.",
    ".bb...bbbb..",
    "..s...s.s...",
    ".s...s.s.s..")).lock()

.var bugClimbingLegsOut = placedRows(3, List().add(
    ".....hh.....",
    "....bbbb....",
    "....bhhb....",
    "...sbbbbs...",
    "....bbbb....",
    "...sbhhbs...",
    "....bbbb....",
    "...sbbbbs...",
    "....bhhb....",
    "...sbbbbs...",
    "....bbbb....",
    "...sbhhbs...",
    "....bbbb....",
    ".....bb.....")).lock()

.var bugClimbingLegsIn = placedRows(3, List().add(
    ".....hh.....",
    "...sbbbbs...",
    "....bhhb....",
    "....bbbb....",
    "...sbbbbs...",
    "....bhhb....",
    "....bbbb....",
    "...sbbbbs...",
    "....bhhb....",
    "....bbbb....",
    "...sbbbbs...",
    "....bhhb....",
    "....bbbb....",
    ".....bb.....")).lock()

.macro HiresSpriteFrame(rows) {
    .for (var row = 0; row < 21; row++) {
        .var pattern = rows.get(row)
        .for (var byteIndex = 0; byteIndex < 3; byteIndex++) {
            .var value = 0
            .for (var pixel = 0; pixel < 8; pixel++) {
                .eval value = value * 2
                .if (pattern.charAt(byteIndex * 8 + pixel) == '#') .eval value = value + 1
            }
            .byte value
        }
    }
    .byte 0
}

.var zapSign = List().add(
    "........................",
    "........................",
    "........................",
    "........................",
    "........................",
    "........................",
    "########################",
    "#......................#",
    "#..#####..###..####....#",
    "#.....#..#...#.#...#...#",
    "#....#...#####.####....#",
    "#...#....#...#.#.......#",
    "#..#####.#...#.#.......#",
    "#......................#",
    "########################",
    "........................",
    "........................",
    "........................",
    "........................",
    "........................",
    "........................").lock()

.var ratLegsBack = placedRows(7, List().add(
    "............",
    "........bb..",
    "......bbbbb.",
    "s...bbbbbbhb",
    ".s.bbbbbbbbs",
    "..sbbbbbbbb.",
    "....b.b.b.b.",
    "...s.s.s.s..")).lock()

.var ratLegsForward = placedRows(7, List().add(
    "............",
    "........bb..",
    "......bbbbb.",
    "s...bbbbbbhb",
    ".s.bbbbbbbbs",
    "..sbbbbbbbb.",
    "...b.b.b.b..",
    "....s.s.s.s.")).lock()

.var spiderLegsSpread = List().add(
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "....bbbb....",
    "...bbbbbb...",
    "..bbhbbhbb..",
    "..bbbbbbbb..",
    "b.bbbssbbb.b",
    ".b.bbssbb.b.",
    "b.b.bbbb.b.b",
    ".b.b.bb.b.b.",
    "b..b.bb.b..b",
    "b.b..bb..b.b",
    "..b......b..",
    ".b........b.",
    "b..........b",
    "b..........b").lock()

.var spiderLegsTucked = List().add(
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "....bbbb....",
    "...bbbbbb...",
    "..bbhbbhbb..",
    "..bbbbbbbb..",
    ".bbbbssbbbb.",
    "b.bbbssbbb.b",
    ".b.bbbbbb.b.",
    "b.b.bbbb.b.b",
    ".b..b..b..b.",
    ".b.b....b.b.",
    "b..b....b..b",
    "b.b......b.b",
    "..b......b..",
    ".b........b.").lock()

* = SPRITE_DATA "Sprites"
    SpriteFrame(joinRows(electricianUpperBody, standingLegs), false)
    SpriteFrame(joinRows(electricianUpperBody, strideLegs), false)
    SpriteFrame(joinRows(electricianUpperBody, passingLegs), false)
    SpriteFrame(joinRows(electricianUpperBody, standingLegs), true)
    SpriteFrame(joinRows(electricianUpperBody, strideLegs), true)
    SpriteFrame(joinRows(electricianUpperBody, passingLegs), true)
    SpriteFrame(climbingRows, false)
    SpriteFrame(climbingRows, true)
    SpriteFrame(joinRows(electricianUpperBody, jumpingLegs), false)
    SpriteFrame(joinRows(electricianUpperBody, jumpingLegs), true)
    SpriteFrame(joinRows(reachingUpperBody, standingLegs), false)
    SpriteFrame(joinRows(reachingUpperBody, standingLegs), true)
    SpriteFrame(duckingRows, false)
    SpriteFrame(duckingRows, true)
    BugFrame(bugStretched, false, false)
    BugFrame(bugArched, false, false)
    BugFrame(bugStretched, true, false)
    BugFrame(bugArched, true, false)
    BugFrame(bugStretched, false, true)
    BugFrame(bugArched, false, true)
    BugFrame(bugStretched, true, true)
    BugFrame(bugArched, true, true)
    BugFrame(bugClimbingLegsOut, false, false)
    BugFrame(bugClimbingLegsIn, false, false)
    BugFrame(bugClimbingLegsOut, false, true)
    BugFrame(bugClimbingLegsIn, false, true)
    HiresSpriteFrame(zapSign)
    BugFrame(ratLegsBack, false, false)
    BugFrame(ratLegsForward, false, false)
    BugFrame(ratLegsBack, true, false)
    BugFrame(ratLegsForward, true, false)
    SpriteFrame(spiderLegsSpread, false)
    SpriteFrame(spiderLegsTucked, false)
