.function spritePixelBits(pattern, column) {
    .var symbol = pattern.charAt(column)
    .if (symbol == 'k') .return 1
    .if (symbol == 'w' || symbol == 'y') .return 2
    .if (symbol == 's') .return 3
    .return 0
}

.function joinRows(upperRows, lowerRows) {
    .var rows = List()
    .for (var i = 0; i < upperRows.size(); i++) .eval rows.add(upperRows.get(i))
    .for (var i = 0; i < lowerRows.size(); i++) .eval rows.add(lowerRows.get(i))
    .return rows
}

.macro SpriteFrame(rows, mirrored) {
    .if (rows.size() > 21) .error "sprite has more than 21 rows"
    .for (var row = 0; row < 21; row++) {
        .for (var byteIndex = 0; byteIndex < 3; byteIndex++) {
            .var value = 0
            .if (row < rows.size()) {
                .var pattern = rows.get(row)
                .if (pattern.size() != 12) .error "sprite row must be 12 columns: " + pattern
                .for (var pixel = 0; pixel < 4; pixel++) {
                    .var column = byteIndex * 4 + pixel
                    .if (mirrored) .eval column = 11 - column
                    .eval value = value * 4 + spritePixelBits(pattern, column)
                }
            }
            .byte value
        }
    }
    .byte 0
}

.var head = List().add(
    "..kkkkkkkk..",
    "..kyyyyyyk..",
    "..kyyyyyyk..",
    "..kkkkkkkk..",
    ".kyyyyyyyyk.",
    ".kkkkkkkkkk.",
    "..kksssssk..",
    "..kksksksk..",
    "..kssksksk..",
    "..kssssssk..",
    "..kssssssk..",
    "...kkkkkk...").lock()

.var torso = List().add(
    "...kwwwwk...",
    "..kwwwwwwk..",
    "..kwkwwkwk..",
    "..kwkwwkwk..",
    "..kskkkksk..",
    "...kssssk...").lock()

.var armsOutTorso = List().add(
    "...kwwwwk...",
    "..kwwwwwwk..",
    ".kswwwwwwsk.",
    "..kwwwwwwk..",
    "..kkkkkkkk..",
    "...kssssk...").lock()

.var standingLegs = List().add(
    "...kskksk...",
    "...kk..kk...").lock()

.var stridingLegs = List().add(
    "..ksk..ksk..",
    ".kk......kk.").lock()

.var passingLegs = List().add(
    "....kssk....",
    "....kkkkk...").lock()

.var stalactite = List().add(
    "..kkkkkkkk..",
    "..kyyyyyyk..",
    "..kyyyyyyk..",
    "..kyyyyyyk..",
    "...kyyyyk...",
    "...kyyyyk...",
    "...kyyyyk...",
    "...kyyyyk...",
    "....kyyk....",
    "....kyyk....",
    "....kyyk....",
    "....kssk....",
    "....kssk....",
    ".....kk.....",
    ".....kk.....").lock()

.function flipVertically(rows) {
    .var flipped = List()
    .for (var i = rows.size() - 1; i >= 0; i--) .eval flipped.add(rows.get(i))
    .return flipped
}

.if (stalactite.size() != SPIKE_HEIGHT) .error "spike art must be " + SPIKE_HEIGHT + " rows"
.if (head.size() != HEAD_ROWS) .error "head art must be " + HEAD_ROWS + " rows"
.if (torso.size() + standingLegs.size() != BODY_ROWS) .error "body art must be " + BODY_ROWS + " rows"

* = SPRITE_DATA "Sprites"
    SpriteFrame(head, false)
    SpriteFrame(head, true)
    .for (var mirrored = 0; mirrored < 2; mirrored++) {
        SpriteFrame(joinRows(torso, standingLegs), mirrored == 1)
        SpriteFrame(joinRows(torso, stridingLegs), mirrored == 1)
        SpriteFrame(joinRows(torso, passingLegs), mirrored == 1)
        SpriteFrame(joinRows(armsOutTorso, stridingLegs), mirrored == 1)
    }
    SpriteFrame(stalactite, false)
    SpriteFrame(flipVertically(stalactite), false)
