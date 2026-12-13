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

.var henArt = List().add(
    "................",
    "...oo...........",
    "..ooo...........",
    "..xxx...........",
    ".xxxxx..........",
    ".xbxxx.......xx.",
    "oxxxxx......xxx.",
    "oxxxxx.....xxxx.",
    ".oxxxxx...xxxxx.",
    ".oxxxxxxxxxxxxx.",
    "..xxxxxxxxxxxx..",
    "..xxxxbbbbxxxx..",
    "..xxxxxbbbbxxx..",
    "..xxxxxxbbbxxx..",
    "...xxxxxxxxxx...",
    "...xxxxxxxxxx...",
    "....xxxxxxxx....",
    ".....xxxxxx.....",
    "..oboboboobobo..",
    ".obobobobobobob.",
    ".bobobobobobobo.",
    ".obobobobobobob.",
    "..obobobobobob..",
    "...bobobobobo...").lock()

.var cluckingHenArt = List().add(
    "..ooo...bb......",
    "..xxx..bbbb.....",
    ".xxxxx.bbbbb....",
    "oxbxxx.bbbbb.xx.",
    ".xxxxx.bbbbbxxx.",
    "oxxxxxbbbbbxxxx.",
    ".oxxxxxbbbxxxxx.",
    ".oxxxxxxbbxxxxx.",
    "..xxxxxxxxxxxx..",
    "..xxxxxxxxxxxx..",
    "..xxxxxxxxxxxx..",
    "..xxxxxxxxxxxx..",
    "...xxxxxxxxxx...",
    "...xxxxxxxxxx...",
    "....xxxxxxxx....",
    ".....xxxxxx.....",
    "......o..o......",
    "......o..o......",
    "..oboboboobobo..",
    ".obobobobobobob.",
    ".bobobobobobobo.",
    ".obobobobobobob.",
    "..obobobobobob..",
    "...bobobobobo...").lock()

.var cartArt = List().add(
    "........................",
    "........................",
    "........................",
    "........................",
    "........................",
    "bb....................bb",
    "bb....................bb",
    "bb..xx..xxx..xx..xxx..bb",
    "bbxxxxxxxxxxxxxxxxxxxxbb",
    "bbxxxxxxxxxxxxxxxxxxxxbb",
    "bbbbbbbbbbbbbbbbbbbbbbbb",
    "bboooooooooooooooooooobb",
    "bbxooxooxxooooxxoooooobb",
    "bbxooxoxooxooxooxooooobb",
    "bbxoxooxooxooxooxooxoobb",
    "bbxxooooxxoooxxxxoxxxobb",
    "bbxoxooxoxoxoxooxooxoobb",
    "bbxooxoxooxooxooxooooobb",
    "bbxooxooxxoxoxooxooooobb",
    "bbbbbbbbbbbbbbbbbbbbbbbb",
    "....oooo........oooo....",
    "...oo..oo......oo..oo...",
    "..oo.bb.oo....oo.bb.oo..",
    "..o..bb..o....o..bb..o..",
    "..o..bb..o....o..bb..o..",
    "..obbbbbbo....obbbbbbo..",
    "..obbbbbbo....obbbbbbo..",
    "..o..bb..o....o..bb..o..",
    "..o..bb..o....o..bb..o..",
    "..oo.bb.oo....oo.bb.oo..",
    "...oo..oo......oo..oo...",
    "....oooo........oooo....").lock()

.var logArt = List().add(
    "oooo",
    "oooo",
    "oooo",
    "bbbb",
    "oooo",
    "oooo",
    "oooo",
    "bbbb").lock()
.var roofLeftArt = List().add(
    "...b",
    "...b",
    "..bx",
    "..bx",
    ".bxx",
    ".bxx",
    "bxxx",
    "bxxx").lock()
.var roofRightArt = List().add(
    "b...",
    "b...",
    "xb..",
    "xb..",
    "xxb.",
    "xxb.",
    "xxxb",
    "xxxb").lock()
.var roofArt = List().add(
    "xxxx",
    "xxxx",
    "xxxx",
    "bxxx",
    "xxxx",
    "xxxx",
    "xxxx",
    "xxbx").lock()
.var windowArt = List().add("bbbb", "bxxb", "bxxb", "bxxb", "bbbb", "bxxb", "bxxb", "bbbb").lock()
.var trunkArt = List().add(".xx.", ".bx.", ".xx.", ".xx.", ".xb.", ".xx.", ".xx.", ".bx.").lock()

.var logLeftArt = List().add(
    "booo",
    "booo",
    "booo",
    "bbbb",
    "booo",
    "booo",
    "booo",
    "bbbb").lock()
.var logRightArt = List().add(
    "ooob",
    "ooob",
    "ooob",
    "bbbb",
    "ooob",
    "ooob",
    "ooob",
    "bbbb").lock()
.var eavesLeftArt = List().add(
    "...b",
    "...b",
    "..bx",
    "..bx",
    ".bxx",
    ".bxx",
    "bxxx",
    "bbbb").lock()
.var eavesArt = List().add(
    "xxxx",
    "xxxx",
    "xxxx",
    "bxxx",
    "xxxx",
    "xxxx",
    "xxxx",
    "bbbb").lock()
.var eavesRightArt = List().add(
    "b...",
    "b...",
    "xb..",
    "xb..",
    "xxb.",
    "xxb.",
    "xxxb",
    "bbbb").lock()

* = CHARSET + CH_HEN * 8 "Charset"
    MulticolorChars(henArt)
    MulticolorChars(cluckingHenArt)
    MulticolorChars(cartArt)
    MulticolorChars(logArt)
    MulticolorChars(roofLeftArt)
    MulticolorChars(roofRightArt)
    MulticolorChars(roofArt)
    MulticolorChars(windowArt)
    MulticolorChars(trunkArt)
leavesPattern:
    .byte %01111110, %11111111, %11101111, %11111101, %10111111, %11111111, %11110111, %01111110
perchPattern:
    .byte %11111111, %11111111, %10111011, %11111111, %00000000, %00000000, %00000000, %00000000
postPattern:
    .byte %00111100, %00111100, %00101100, %00111100, %00111100, %00110100, %00111100, %00111100
grassPattern:
    .byte %01001001, %01011011, %11111111, %11111111, %11111111, %11111111, %11111111, %11111111
soilPattern:
    .byte %11111111, %11011111, %11111101, %11111111, %10111111, %11111011, %11111111, %11111111
starPattern:
    .byte %00000000, %00010000, %00000000, %01010100, %00000000, %00010000, %00000000, %00000000
lifePattern:
    .byte %00111100, %01111110, %01111110, %11111111, %11111111, %11111111, %01111110, %00111100
    MulticolorChars(logLeftArt)
    MulticolorChars(logRightArt)
    MulticolorChars(eavesLeftArt)
    MulticolorChars(eavesArt)
    MulticolorChars(eavesRightArt)
.errorif * != CHARSET + (CH_EAVES_RIGHT + 1) * 8, "character numbers do not match the art"
