.function multicolorCharBits(symbol) {
    .if (symbol == "o") .return 1
    .if (symbol == "b") .return 2
    .if (symbol == "x") .return 3
    .return 0
}

.macro MulticolorChars(rows) {
    .for (var row = 0; row < rows.size(); row++) {
        .errorif rows.get(row).size() != rows.get(0).size(), "uneven character art"
    }
    .for (var charRow = 0; charRow < rows.size() / 8; charRow++) {
        .for (var charColumn = 0; charColumn < rows.get(0).size() / 4; charColumn++) {
            .for (var line = 0; line < 8; line++) {
                .var value = 0
                .for (var pixel = 0; pixel < 4; pixel++) {
                    .var column = charColumn * 4 + pixel
                    .var pixels = rows.get(charRow * 8 + line)
                    .eval value = value * 4 + multicolorCharBits(pixels.substring(column, column + 1))
                }
                .byte value
            }
        }
    }
}

.var bananaArt = List().add(
    "........",
    "......b.",
    "......bb",
    "......xx",
    "......xx",
    ".....xxx",
    ".....xxx",
    ".....xxx",
    "....xxxx",
    "....xxx.",
    "...oxxx.",
    "..oxxxx.",
    "xxoxxxb.",
    "bxxxxxb.",
    ".bxxxb..",
    "..bbb...").lock()
.var cherriesArt = List().add(
    "........",
    ".....xxx",
    "....xxx.",
    "...xx...",
    "...x.x..",
    "..x..x..",
    "..x..x..",
    "..x...x.",
    ".xx..xx.",
    "xoxxxoxx",
    "xoxbxoxb",
    "xxxbxxxb",
    "xxxbxxxb",
    "xxxbxxxb",
    "xxbbxxbb",
    ".bb..bb.").lock()
.var appleArt = List().add(
    ".....b..",
    "....b...",
    "...bb...",
    ".xxbxxx.",
    "xxxxxxxx",
    "xoxxxxxx",
    "xooxxxxx",
    "xoxxxxxx",
    "xxxxxxxx",
    "xxxxxxxb",
    "xxxxxxxb",
    "xxxxxxxb",
    "xxxxxxbb",
    ".xxxxxb.",
    ".xxxxbb.",
    "..bb.b..").lock()
.var grassArt = List().add(
    "xxxx",
    "xxxx",
    "xbxx",
    "bbxb",
    "bbbb",
    "bbob",
    "bbbb",
    "bbbb").lock()
.var stoneArt = List().add(
    "oooo",
    "oobo",
    "obbb",
    "bbbx",
    "bbxb",
    "bbbb",
    "xbbb",
    "bxxb").lock()
.var shortStalactiteArt = List().add(
    "obbb",
    "obbb",
    ".ob.",
    ".ob.",
    ".ob.",
    "..b.",
    "..b.",
    "....").lock()
.var longStalactiteArt = List().add(
    "obbb",
    "obbb",
    "obbb",
    ".obb",
    ".obb",
    ".ob.",
    ".ob.",
    ".ob.",
    ".ob.",
    ".ob.",
    "..b.",
    "..b.",
    "..b.",
    "..b.",
    "....",
    "....").lock()
.var sandstoneArt = List().add(
    "oooo",
    "xxxx",
    "bbbb",
    "xxbx",
    "xxbx",
    "bbbb",
    "bxxx",
    "bxxx").lock()
.var iceArt = List().add(
    "oooo",
    "oooo",
    "oxoo",
    "xxxo",
    "xxxx",
    "x.xx",
    "xxxx",
    "xxxx").lock()
.var metalArt = List().add(
    "oooo",
    "xxxx",
    "x..x",
    "x..x",
    "xxxx",
    "xoox",
    "xxxx",
    "oooo").lock()
.var snowArt = List().add(
    "oooo",
    "oxoo",
    "oooo",
    "oooo",
    "ooox",
    "oooo",
    "xooo",
    "oooo").lock()
.var soilArt = List().add(
    "bbbb",
    "bobb",
    "bbbb",
    "bbbb",
    "bbbb",
    "bbbo",
    "bbbb",
    "bbbb").lock()
.var sandArt = List().add(
    "xxxx",
    "xxbx",
    "xxxx",
    "bxxx",
    "xxxx",
    "xxxo",
    "xbxx",
    "xxxx").lock()
.var pyramidLeftArt = List().add(
    "...b",
    "...b",
    "..bb",
    "..bb",
    ".bbb",
    ".bbb",
    "bbbb",
    "bbbb").lock()
.var pyramidArt = List().add(
    "bbbb",
    "bbbb",
    "bbbb",
    "bbxb",
    "bbbb",
    "bbbb",
    "bbbb",
    "xbbb").lock()
.var pyramidRightArt = List().add(
    "b...",
    "x...",
    "bb..",
    "bx..",
    "bbb.",
    "bbx.",
    "bbbb",
    "bbbx").lock()
.var sunflowerArt = List().add(
    ".....xx..xx.....",
    "..x..xxxxxx..x..",
    "..xx.xxxxxx.xx..",
    "..xxxxxxxxxxxx..",
    "...xxxxxxxxxx...",
    ".xxxxxbbbbxxxxx.",
    "xxxxxbbbbbbxxxxx",
    "xxxxbbbobbbbxxxx",
    ".xxxbbbbbbobxxx.",
    ".xxbbobbbbbbbxx.",
    "xxxbbbbbobbbbxxx",
    "xxxbbbbbbbbobxxx",
    "xxxbobbbbbbbbxxx",
    "xxxbbbbobbobbxxx",
    ".xxbbbbbbbbbbxx.",
    ".xxxbbobbbbbxxx.",
    "xxxxbbbbbobbxxxx",
    "xxxxxbbbbbbxxxxx",
    ".xxxxxbbbbxxxxx.",
    "...xxxxxxxxxx...",
    "..xxxxxxxxxxxx..",
    "..xx.xxxxxx.xx..",
    "..x..xxxxxx..x..",
    ".....xxxxxx.....",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb....xx.",
    ".......xb..xxxx.",
    ".......xb.xxxxb.",
    ".......xxxxxxb..",
    ".......xxxxbb...",
    ".xx....xxbb.....",
    ".xxxx..xb.......",
    ".bxxxx.xb.......",
    "..bxxxxxb.......",
    "...bbxxxb.......",
    ".....bbxb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......",
    ".......xb.......").lock()
.var lavaArt = List().add(
    "....",
    "x...",
    "xx.x",
    "oxxx",
    "xoxx",
    "xxxx",
    "xxxo",
    "xxxx").lock()

.const SUN_RADIUS = 8.5
.const SUN_RAY_START = 10.5
.const SUN_RAY_END = 15.8
.const SUN_RAYS = 12

.function isSunPixel(x, y) {
    .var acrossCenter = x - SUN_CELLS * 4 + 0.5
    .var downCenter = y - SUN_CELLS * 4 + 0.5
    .var distance = sqrt(acrossCenter * acrossCenter + downCenter * downCenter)
    .if (distance <= SUN_RADIUS) .return true
    .if (distance < SUN_RAY_START || distance > SUN_RAY_END) .return false
    .for (var ray = 0; ray < SUN_RAYS; ray++) {
        .var angle = toRadians(ray * 360 / SUN_RAYS)
        .var alongRay = acrossCenter * cos(angle) + downCenter * sin(angle)
        .var besideRay = abs(downCenter * cos(angle) - acrossCenter * sin(angle))
        .if (alongRay > 0 && besideRay < 1.2) .return true
    }
    .return false
}

.macro SunCharacters() {
    .for (var part = 0; part < SUN_CELLS * SUN_CELLS; part++) {
        .for (var line = 0; line < 8; line++) {
            .var value = 0
            .for (var pixel = 0; pixel < 8; pixel++) {
                .eval value = value * 2
                .if (isSunPixel(mod(part, SUN_CELLS) * 8 + pixel, floor(part / SUN_CELLS) * 8 + line)) .eval value = value + 1
            }
            .byte value
        }
    }
}

* = CHARSET + CH_BANANA * 8 "Game characters"
    MulticolorChars(bananaArt)
    MulticolorChars(cherriesArt)
    MulticolorChars(appleArt)
    MulticolorChars(grassArt)
    MulticolorChars(stoneArt)
    MulticolorChars(sandstoneArt)
    MulticolorChars(iceArt)
    MulticolorChars(metalArt)
    MulticolorChars(soilArt)
    MulticolorChars(snowArt)
    MulticolorChars(sandArt)
liquidCharacters:
    MulticolorChars(lavaArt)
    MulticolorChars(lavaArt)
    MulticolorChars(lavaArt)
liquidCharactersEnd:
    MulticolorChars(pyramidLeftArt)
    MulticolorChars(pyramidArt)
    MulticolorChars(pyramidRightArt)
tuftCharacter:
    .byte %00000000, %00000000, %00000000, %00010000, %01010010, %01010101, %00110101, %00111110
crystalCharacter:
    .byte %00011000, %00011000, %00111100, %01111110, %00111100, %00011000, %00011000, %00000000
starCharacter:
    .byte %00000000, %00010000, %00010000, %01111100, %00010000, %00010000, %00000000, %00000000
snowflakeCharacter:
    .byte %00010000, %01010100, %00111000, %11111110, %00111000, %01010100, %00010000, %00000000
ankhCharacter:
    .byte %00011000, %00100100, %00100100, %00011000, %01111110, %00011000, %00011000, %00011000
lifeCharacter:
    .byte %01100110, %11111111, %11111111, %11111111, %01111110, %00111100, %00011000, %00000000
    MulticolorChars(sunflowerArt)
flowerCharacters:
    .byte %10011001, %11011011, %11111111, %11111111, %11111111, %01111110, %00111100, %00011000
    .byte %00011000, %01011010, %00111100, %11100111, %11100111, %00111100, %01011010, %00011000
    .byte %10011001, %11011011, %11111111, %11111111, %11111111, %01111110, %00111100, %00011000
    .byte %00011000, %01011010, %00111100, %11100111, %11100111, %00111100, %01011010, %00011000
stalkCharacter:
    .byte %00011000, %00011000, %11011011, %01111110, %00111100, %00011000, %00011000, %00011000
    MulticolorChars(shortStalactiteArt)
    MulticolorChars(longStalactiteArt)
    SunCharacters()
    .for (var number = 0; number < ceilingCharacters.size(); number++) {
        .fill 8, ceilingCharacters.get(number).get(i)
    }
.errorif * != CHARSET + CH_END * 8, "the character codes do not match the character art"
