#importonce

.var snowmanPicture = LoadBinary("snowman1.kla", BF_KOALA)
.const SNOWMAN_PICTURE_LEFT = 16
.const SNOWMAN_PICTURE_TOP = 5
.const SNOWMAN_COLUMNS = 9
.const SNOWMAN_ROWS = 13
.const SNOWMAN_LEFT = 16
.const SNOWMAN_TOP = 7
.const SNOWMAN_ROW_BYTES = SNOWMAN_COLUMNS * 8
.const SNOWMAN_BLINKS = 2
.const SNOWMAN_BLINK_STEPS = SNOWMAN_BLINKS * 2 + 1

.function snowmanCell(index) {
    .return (SNOWMAN_PICTURE_TOP + floor(index / SNOWMAN_COLUMNS)) * 40 + SNOWMAN_PICTURE_LEFT + mod(index, SNOWMAN_COLUMNS)
}

.macro SnowmanBitmap() {
    .for (var cell = 0; cell < SNOWMAN_COLUMNS * SNOWMAN_ROWS; cell++) {
        .fill 8, snowmanPicture.getBitmap(snowmanCell(cell) * 8 + i)
    }
}

.macro SnowmanScreen() {
    .fill SNOWMAN_COLUMNS * SNOWMAN_ROWS, snowmanPicture.getScreenRam(snowmanCell(i))
}

.macro SnowmanColors() {
    .fill SNOWMAN_COLUMNS * SNOWMAN_ROWS, snowmanPicture.getColorRam(snowmanCell(i))
}
