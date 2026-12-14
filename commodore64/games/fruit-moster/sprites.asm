* = SPRITE_DATA "Sprites"

.function multicolorSpriteBits(symbol) {
    .if (symbol == "k") .return 1
    .if (symbol == "g") .return 2
    .if (symbol == "y") .return 3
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

.function stacked(upper, lower) {
    .var rows = List()
    .for (var i = 0; i < upper.size(); i++) .eval rows.add(upper.get(i))
    .for (var i = 0; i < lower.size(); i++) .eval rows.add(lower.get(i))
    .return rows
}

.function padded(rowsAbove, picture) {
    .var rows = List()
    .for (var i = 0; i < rowsAbove; i++) .eval rows.add("............")
    .for (var i = 0; i < picture.size(); i++) .eval rows.add(picture.get(i))
    .for (var i = rows.size(); i < 21; i++) .eval rows.add("............")
    .return rows
}

.var closedMouth = List().add(
    ".....y.y....",
    ".....gggg...",
    "....gggggg..",
    "..y.ggykggg.",
    "...ggggggggg",
    "..yggggggkgg",
    "...ggggggggg",
    "..yggggkkkk.",
    "...gggggyy..",
    ".y.ggggg....").lock()
.var openMouth = List().add(
    ".....y.y....",
    ".....gggg...",
    "....gggggg..",
    "..y.ggykggg.",
    "...ggggggkgg",
    "..yggggggggg",
    "...gggkkkkk.",
    "..ygggkkk...",
    "...gggkkkk..",
    ".y.ggggggyy.").lock()
.var body = List().add(
    "..gggggyy...",
    "y.ggggyyyg..",
    ".gggggyyygg.",
    "yggggyyyy.g.",
    "gggggyyyy...",
    "gggggyyyyg..",
    "g.gggyyygg..",
    "gg.ggggggg..",
    ".ggggggggg..").lock()
.var leapingBody = List().add(
    "..gggggyy.g.",
    "y.ggggyyygg.",
    ".gggggyyyg..",
    "yggggyyyy...",
    "gggggyyyy...",
    "gggggyyyyg..",
    "g.gggyyyggg.",
    "gg.ggggggg..",
    ".gggggggg...").lock()
.var standingFeet = List().add(
    "..ggg..ggg..",
    "..gggg.gggg.").lock()
.var strideFeet = List().add(
    ".ggg....ggg.",
    ".gg.....ggg.").lock()
.var passingFeet = List().add(
    "...ggggg....",
    "...gggggg...").lock()
.var leapingFeet = List().add(
    ".ggg..ggg...",
    ".gg...gg....").lock()

.var beetleShell = List().add(
    "...gggg.....",
    "..gkggkg....",
    ".ggggggggk.k",
    ".gkggkggg.k.",
    "ggggggggkkk.",
    "gkggkgggkyk.",
    "ggggggggkkkk",
    "kkkkkkkkkkk.",
    ".kkkkkkkkk..").lock()
.var beetleLegs = List().add(
    ".k..k..k....",
    "k..k..k.....").lock()
.var beetleOtherLegs = List().add(
    "..k..k..k...",
    "..k..k..k...").lock()

.var beeWingsUp = List().add(
    "...ggg......",
    "..ggggg.....",
    "..gggggg....",
    "...ggggg....",
    "....ggg.....").lock()
.var beeWingsDown = List().add(
    "............",
    "............",
    "............",
    ".gggggg.....",
    "ggggggg.....").lock()
.var beeBody = List().add(
    ".ykyykyyy...",
    "kyykyykyyyy.",
    "kyykyykyyky.",
    "kyykyykyyyy.",
    ".ykyykyyyy..",
    "...k..k.....").lock()

.var ratBody = List().add(
    ".....kkk.g..",
    "...kkkkkkgg.",
    "..kkkkkkkkk.",
    "..kkkkkkkykk",
    "..kkkkkkkkkg",
    ".gkkkkkkkk..",
    "gg.kkkkkk...").lock()
.var ratFeet = List().add(
    "g..kk..kk...",
    "...g....g...",
    "...gg...gg..").lock()
.var ratOtherFeet = List().add(
    "g...kkkk....",
    "....g..g....",
    "....gg.gg...").lock()

.var snakeTongueOut = List().add(
    "....gyggy...",
    "...ggkkggy..",
    "...ggkyggg..",
    "...ggggggg..",
    "...gkkkkkyyy",
    "...gk.....y.",
    "...gg.......",
    "...ggy......",
    "....ggy.....",
    ".....ggy....",
    "......ggy...",
    ".......ggy..",
    ".y......ggy.",
    "gg......kgg.",
    "gggygyggyggg",
    "kggggggggggk",
    ".kkkkkkkkkk.").lock()
.var snakeTongueIn = List().add(
    "....yggyg...",
    "...ggkkggy..",
    "...ggkyggg..",
    "...ggggggg..",
    "...gkkkkkg..",
    "...gk.......",
    "...gg.......",
    "...ggy......",
    "....ggy.....",
    ".....ggy....",
    "......ggy...",
    ".......ggy..",
    "y.......ggy.",
    "gg......kgg.",
    "ggyggygggygg",
    "kggggggggggk",
    ".kkkkkkkkkk.").lock()

.var penguinBody = List().add(
    "....kkkk....",
    "...kkkkkk...",
    "...kkggkk...",
    "...kkgkkyyy.",
    "...kkggkyy..",
    "....kkkk....",
    "...kkkggg...",
    "..kkkgggg...",
    "..kkkggggk..",
    ".kkkkggggk..",
    ".kk.kggggkk.",
    ".kk.kggggkk.",
    ".k..kgggg.k.",
    "..kkkgggg...",
    "...kkgggk...").lock()
.var penguinFeet = List().add(
    "...yy..yy...",
    "...yyy.yyy..").lock()
.var penguinOtherFeet = List().add(
    "....yyyy....",
    "....yyyyy...").lock()

.var owlWingsUp = List().add(
    "gg..g..g..gg",
    "ggg.gggg.ggg",
    ".ggykggkygg.",
    ".gggggggggg.",
    "..gggyyggg..",
    "...gkggkg...",
    "...ggkkgg...",
    "....gggg....",
    "....y..y....").lock()
.var owlWingsDown = List().add(
    "....g..g....",
    "....gggg....",
    "...ykggky...",
    "..gggggggg..",
    ".ggggyygggg.",
    "ggggkggkgggg",
    "gg.ggkkgg.gg",
    "g...gggg...g",
    "....y..y....").lock()

.var saucerDome = List().add(
    "....yyyy....",
    "...yykkyy...",
    "...ykkkky...",
    "..gggggggg..",
    ".gggggggggg.").lock()
.var saucerLights = List().add(
    "gykgykkygkyg",
    ".gggggggggg.",
    "...gg..gg...").lock()
.var saucerOtherLights = List().add(
    "gkygkyykgykg",
    ".gggggggggg.",
    "...gg..gg...").lock()

.var alienHead = List().add(
    "..g......g..",
    "...g....g...",
    "..gggggggg..",
    ".gggggggggg.",
    ".gyykggkyyg.",
    ".gyykggkyyg.",
    "gggggggggggg",
    "gggkkkkkkggg",
    ".gggggggggg.",
    "..gggggggg..").lock()
.var alienLegs = List().add(
    "..gg.gg.gg..",
    "..g..gg..g..",
    ".gg..g...gg.").lock()
.var alienOtherLegs = List().add(
    "..gg.gg.gg..",
    "...g.gg.g...",
    "...gg..gg...").lock()

.var satelliteWide = List().add(
    "ggg......ggg",
    "gkg.gggg.gkg",
    "ggggykkygggg",
    "gkg.yggy.gkg",
    "ggg.gggg.ggg",
    "gkg..yy..gkg",
    "ggg..gg..ggg").lock()
.var satelliteTurned = List().add(
    ".gg......gg.",
    ".kg.gggg.gk.",
    ".gggkyykggg.",
    ".kg.gyyg.gk.",
    ".gg.gggg.gg.",
    ".kg..kk..gk.",
    ".gg..gg..gg.").lock()

.var mummyBody = List().add(
    "....gggg....",
    "...gggggg...",
    "...kkgggg...",
    "...ggkkkk...",
    "...gggkyk...",
    "...gggggg...",
    "....kkgg....",
    "...gggkk....",
    "..gggggggggg",
    "..ggkkgggggg",
    "..gggggkk...",
    "..kkggggg...",
    "..gggkkgg...",
    "..ggggggk...",
    "..kggggg....",
    "..gggkgg....").lock()
.var mummyFeet = List().add(
    "..ggg.ggg...",
    "..gkg.gkg...",
    "..ggg.gggg..").lock()
.var mummyOtherFeet = List().add(
    ".ggg...ggg..",
    ".gkg...gkg..",
    ".ggg...gggg.").lock()

.var pharaohBody = List().add(
    "....yyyy.y..",
    "...yyyyyyy..",
    "..ykykyggg..",
    "..ykykgggg..",
    "..ykykgkgg..",
    "..ykykggggg.",
    "..ykykgggg..",
    "..ykyk.gy...",
    "..yky..gy...",
    "..yyyyyyy...",
    ".gykykykyg..",
    ".gyyyyyyyg..",
    ".ggyyyyygg..",
    "..gyyyyyg...",
    "...yykyy....",
    "...yykyy....").lock()
.var pharaohTail = List().add(
    "...yyyyy....",
    "....yyy.....",
    "....yy......",
    ".....y......").lock()
.var pharaohOtherTail = List().add(
    "..yyyyy.....",
    "..yyy.......",
    ".yy.........",
    ".y..........").lock()

    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(stacked(stacked(closedMouth, body), standingFeet), side == 1)
        MulticolorSprite(stacked(stacked(closedMouth, body), strideFeet), side == 1)
        MulticolorSprite(stacked(stacked(closedMouth, body), passingFeet), side == 1)
        MulticolorSprite(stacked(stacked(closedMouth, leapingBody), leapingFeet), side == 1)
        MulticolorSprite(stacked(stacked(openMouth, body), standingFeet), side == 1)
    }
    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(padded(10, stacked(beetleShell, beetleLegs)), side == 1)
        MulticolorSprite(padded(10, stacked(beetleShell, beetleOtherLegs)), side == 1)
    }
    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(padded(4, stacked(beeWingsUp, beeBody)), side == 1)
        MulticolorSprite(padded(4, stacked(beeWingsDown, beeBody)), side == 1)
    }
    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(padded(11, stacked(ratBody, ratFeet)), side == 1)
        MulticolorSprite(padded(11, stacked(ratBody, ratOtherFeet)), side == 1)
    }
    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(padded(4, stacked(penguinBody, penguinFeet)), side == 1)
        MulticolorSprite(padded(4, stacked(penguinBody, penguinOtherFeet)), side == 1)
    }
    MulticolorSprite(padded(4, owlWingsUp), false)
    MulticolorSprite(padded(4, owlWingsDown), false)
    MulticolorSprite(padded(5, stacked(saucerDome, saucerLights)), false)
    MulticolorSprite(padded(5, stacked(saucerDome, saucerOtherLights)), false)
    MulticolorSprite(padded(8, stacked(alienHead, alienLegs)), false)
    MulticolorSprite(padded(8, stacked(alienHead, alienOtherLegs)), false)
    MulticolorSprite(padded(5, satelliteWide), false)
    MulticolorSprite(padded(5, satelliteTurned), false)
    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(padded(2, stacked(mummyBody, mummyFeet)), side == 1)
        MulticolorSprite(padded(2, stacked(mummyBody, mummyOtherFeet)), side == 1)
    }
    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(padded(1, stacked(pharaohBody, pharaohTail)), side == 1)
        MulticolorSprite(padded(1, stacked(pharaohBody, pharaohOtherTail)), side == 1)
    }
    .for (var side = 0; side < 2; side++) {
        MulticolorSprite(padded(4, snakeTongueOut), side == 1)
        MulticolorSprite(padded(4, snakeTongueIn), side == 1)
    }
.errorif * > CHARSET, "the sprites run into the character set"
