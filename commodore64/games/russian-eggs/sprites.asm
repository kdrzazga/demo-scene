* = SPRITE_DATA "Sprites"

.function multicolorSpriteBits(symbol) {
    .if (symbol == "s") .return 1
    .if (symbol == "c") .return 2
    .if (symbol == "d") .return 3
    .return 0
}

.macro MulticolorSprite(rows, mirrored) {
    .errorif rows.size() != 21, "a sprite needs 21 rows"
    .for (var row = 0; row < 21; row++) {
        .errorif rows.get(row).size() != 12, "a multicolor sprite row needs 12 pixels"
        .for (var byteIndex = 0; byteIndex < 3; byteIndex++) {
            .var value = 0
            .for (var pixel = 0; pixel < 4; pixel++) {
                .var column = byteIndex * 4 + pixel
                .if (mirrored) .eval column = 11 - column
                .eval value = value * 4 + multicolorSpriteBits(rows.get(row).substring(column, column + 1))
            }
            .byte value
        }
    }
    .byte 0
}

.macro HiresSprite(rows) {
    .for (var row = 0; row < 21; row++) {
        .var pixels = "........................"
        .if (row < rows.size()) .eval pixels = rows.get(row)
        .errorif pixels.size() != 24, "a hires sprite row needs 24 pixels"
        .for (var byteIndex = 0; byteIndex < 3; byteIndex++) {
            .var value = 0
            .for (var pixel = 0; pixel < 8; pixel++) {
                .var column = byteIndex * 8 + pixel
                .eval value = value * 2
                .if (pixels.substring(column, column + 1) == "#") .eval value = value + 1
            }
            .byte value
        }
    }
    .byte 0
}

.var wicker = List().add(
    "cccccccccccc",
    "cccccccccccc",
    ".dcdcdcdcdc.",
    ".cdcdcdcdcd.",
    ".dcdcdcdcdc.",
    ".cdcdcdcdcd.",
    "..cdcdcdcd..",
    "..dcdcdcdc..",
    "..cdcdcdcd..",
    "..cccccccc..",
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "............").lock()

.function basketWith(eggRows) {
    .var rows = List()
    .for (var i = 0; i < eggRows.size(); i++) .eval rows.add(eggRows.get(i))
    .for (var i = 0; i < wicker.size(); i++) .eval rows.add(wicker.get(i))
    .return rows
}

.var noEggs = List().add(
    "............",
    "............",
    "............",
    "............").lock()

.var someEggs = List().add(
    "............",
    "............",
    "...ss..ss...",
    "..ssssssss..").lock()

.var manyEggs = List().add(
    "....ss.ss...",
    "...sssssss..",
    "..ssssssss..",
    ".ssssssssss.").lock()

.var lowArms = List().add(
    "....dddd....",
    "..ddccccdd..",
    ".dccccccccd.",
    ".dccccssssd.",
    ".dcccsssssd.",
    ".dcccsdsdsd.",
    ".dcccsdsdsd.",
    ".dcccssssssd",
    ".dccccssssd.",
    "..dcccsddsd.",
    "..dccccsssd.",
    "...dccccdd..",
    "..dccccccd..",
    ".dccccccccdd",
    ".dcccccccccc",
    ".dcccccccdss",
    ".dccccccccdd",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dddddddddd.").lock()

.var raisedArms = List().add(
    "ds..dddd..sd",
    "dsddccccddsd",
    "dsccccccccsd",
    "dsccccsssdsd",
    "dscccssssdsd",
    "dscccdsdsdsd",
    "dscccdsdsdsd",
    "dscccssssdsd",
    "dsccccsssdsd",
    "dsdcccddsdsd",
    "dsddccccddsd",
    "dccddccddccd",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dccccccccd.",
    ".dddddddddd.").lock()

.var skirt = List().add(
    ".dcccsssccd.",
    ".dcccsssccd.",
    ".dcccsssccd.",
    ".dcccsssccd.",
    "dccccssscccd",
    "dccccssscccd",
    "dccccssscccd",
    "dccccssscccd",
    "dccccssscccd",
    "dccccssscccd",
    "dccccssscccd",
    "dccccssscccd",
    "dccccssscccd",
    "dccccccccccd",
    "dddddddddddd").lock()

.var standingLegs = List().add(
    "..dssddssd..",
    "..dssddssd..",
    "..dssddssd..",
    "..dssddssd..",
    "..ddddddddd.",
    "..ddddddddd.").lock()

.var walkingLegs = List().add(
    ".dssd..dssd.",
    ".dssd..dssd.",
    "dssd....dssd",
    "dssd....dssd",
    "ddddd...dddd",
    "ddddd...dddd").lock()

.function joined(firstRows, secondRows) {
    .var rows = List()
    .for (var i = 0; i < firstRows.size(); i++) .eval rows.add(firstRows.get(i))
    .for (var i = 0; i < secondRows.size(); i++) .eval rows.add(secondRows.get(i))
    .return rows
}

.var plainEgg = List().add(
    "..........####..........",
    ".........######.........",
    "........########........",
    "........########........",
    ".......##########.......",
    ".......##########.......",
    ".......##########.......",
    ".......##########.......",
    ".......##########.......",
    ".......##########.......",
    "........########........",
    ".........######.........").lock()

.var paintedEgg = List().add(
    "..........####..........",
    ".........######.........",
    "........########........",
    "........########........",
    "........................",
    ".......##########.......",
    ".......#..##..##........",
    "........##..##..#.......",
    ".......##########.......",
    "........................",
    "........########........",
    ".........######.........").lock()

.var splat = List().add(
    "........................",
    "........................",
    "........................",
    "........................",
    "........................",
    "........................",
    "........................",
    "......#........#........",
    "...##.....##......##....",
    "..####..######...####...",
    "...##..########...##....",
    ".....############.......",
    "..####################..",
    "...##################...").lock()

    MulticolorSprite(basketWith(noEggs), false)
    MulticolorSprite(basketWith(someEggs), false)
    MulticolorSprite(basketWith(manyEggs), false)
    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(lowArms, side == 1)
        MulticolorSprite(raisedArms, side == 1)
        MulticolorSprite(joined(skirt, standingLegs), side == 1)
        MulticolorSprite(joined(skirt, walkingLegs), side == 1)
    }
    HiresSprite(plainEgg)
    HiresSprite(paintedEgg)
    HiresSprite(splat)
