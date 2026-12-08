fillColorRam:
    ldx #0
    lda #BRICK_SHADOW_COLOR | MULTICOLOR
!fill:
    sta COLOR_RAM,x
    sta COLOR_RAM + $100,x
    sta COLOR_RAM + $200,x
    sta COLOR_RAM + $300,x
    inx
    bne !fill-
    rts

isSolidAt:
    jsr tileAt
    cmp #CH_BRICK
    beq !solid+
isDoorChar:
    cmp #FIRST_DOOR_CHAR
    bcc !open+
    cmp #LAST_DOOR_CHAR + 1
    bcs !open+
!solid:
    sec
    rts
!open:
    clc
    rts

tileAt:
    lda probeYHigh
    cmp #2
    bcs !outside+
    lsr
    lda probeYLow
    ror
    lsr
    lsr
    cmp #MAP_ROWS
    bcs !outside+
    sta tileRow
    tay
    lda probeXHigh
    cmp #3
    bcs !outside+
    sta zpShift
    lda probeXLow
    lsr zpShift
    ror
    lsr zpShift
    ror
    lsr zpShift
    ror
    cmp #MAP_COLUMNS
    bcs !outside+
    sta tileColumn
    clc
    adc mapRowLow,y
    sta zpTile
    lda mapRowHigh,y
    adc #0
    sta zpTile + 1
    ldy #0
    lda (zpTile),y
    rts
!outside:
    lda #CH_BRICK
    rts

probeXLow:
    .byte 0
probeXHigh:
    .byte 0
probeYLow:
    .byte 0
probeYHigh:
    .byte 0
tileColumn:
    .byte 0
tileRow:
    .byte 0

.const MAP_BYTES = MAP_COLUMNS * MAP_ROWS + MAP_COLUMNS + SCREEN_COLUMNS
.const MAP_PAGES = ceil(MAP_BYTES / 256)

restoreMap:
    lda #<MAP_SOURCE
    sta zpTile
    lda #>MAP_SOURCE
    sta zpTile + 1
    lda #<MAP
    sta zpColorTarget
    lda #>MAP
    sta zpColorTarget + 1
    ldx #MAP_PAGES
    ldy #0
!copy:
    lda (zpTile),y
    sta (zpColorTarget),y
    iny
    bne !copy-
    inc zpTile + 1
    inc zpColorTarget + 1
    dex
    bne !copy-
    rts

mapRowLow:
    .fill MAP_ROWS + 1, <(MAP + i * MAP_COLUMNS)
mapRowHigh:
    .fill MAP_ROWS + 1, >(MAP + i * MAP_COLUMNS)

.var levelRows = List().add(
    "################################################################################",
    "#...v.......v.....v.....v..........v..####..........v................v.....v...#",
    "#.....................................####.....................................#",
    "#...........................r.........####................####.................#",
    "#...........................####......####................####.................#",
    "#..p..r...............................####................####.................#",
    "#.######.............##...............####................####..............k..#",
    "#........########.....................v..v..........................############",
    "#........#......#........m.............................................v.......#",
    "#...............D.......########.................g...m.............#...........#",
    "#...............D.......#########...............##########.....................#",
    "#............E..D...................................................m..#########",
    "#.......##########............................................########.#......##",
    "#........v..........................k.....r............................D......##",
    "#.......................m...........##....##...........................D......##",
    "#...................########........##....##...........................D...g..##",
    "#...................########........##....####........................##########",
    "#...................########........##....####.....................###.v.......#",
    "#....................v....v.........##....####.................................#",
    "#...................................##....#######..............................#",
    "#...................................##....##.............######................#",
    "#######.............................##....##.............v.....................#",
    "#..................r................##....##...................................#",
    "#...........########................##....##.......m.................g.........#",
    "#..............v....................##....##....########..........##############",
    "#...................................##....##.....v..........................v..#",
    "#...m...............................##....##...................................#",
    "###########...............r.........##....##.......########....................#",
    "#.......................########....##....##.......#......#...########.........#",
    "#...................................##....##.......D......#...v..v..v..........#",
    "#...................................##....##.......D......#....................#",
    "#...................................##....##.......D...p..#.............########",
    "#...................................##....##...#############.................v.#",
    "#....................r..............##....##........v..........................#",
    "#m..................##############........##...................................#",
    "#########...........##############........##...................................#",
    "#....v.....................v...........m.m##................######.............#",
    "#.....................................######..................v................#",
    "#.............k...........................##...............................m...#",
    "#...........######........................##...r........................########",
    "#.........................................v.##########.........................#",
    "#...........................................##########.........................#",
    "#................................................#v..v.........................#",
    "##########.........................m......########..............########.......#",
    "#................g............########....#....................................#",
    "#.............########...........v..v.....D.................r..................#",
    "#...........############..................D.............#####..................#",
    "#.........################..m.............D...g.....r...#####............m...k.#",
    "################################################################################",
    "################################################################################").lock()

.if (levelRows.size() != MAP_ROWS) .error "level needs " + MAP_ROWS + " rows"

.function levelChar(symbol) {
    .if (symbol == '#') .return CH_BRICK
    .if (symbol == 'r') .return CH_GEM_RED
    .if (symbol == 'g') .return CH_GEM_GREEN
    .if (symbol == 'p') .return CH_GEM_PURPLE
    .if (symbol == 'k') .return CH_KEY
    .if (symbol == 'E') .return CH_GOAL
    .if (symbol == 'v' || symbol == 'm') .return CH_EMPTY
    .if (symbol == 'D') .return CH_DOOR_MIDDLE
    .if (symbol != '.') .error "unknown level symbol " + symbol
    .return CH_EMPTY
}

.var itemColumns = List()
.var itemRows = List()
.var enemyKinds = List()
.var enemyColumns = List()
.var enemyRows = List()
.for (var row = 0; row < MAP_ROWS; row++) {
    .var line = levelRows.get(row)
    .if (line.size() != MAP_COLUMNS) .error "level row " + row + " is not " + MAP_COLUMNS + " wide"
    .for (var column = 0; column < MAP_COLUMNS; column++) {
        .var tile = levelChar(line.charAt(column))
        .if (tile >= FIRST_ITEM_CHAR && tile <= LAST_ITEM_CHAR) {
            .eval itemColumns.add(column)
            .eval itemRows.add(row)
        }
        .if (line.charAt(column) == 'v' || line.charAt(column) == 'm') {
            .eval enemyKinds.add(line.charAt(column) == 'v' ? KIND_STALACTITE : KIND_STALAGMITE)
            .eval enemyColumns.add(column)
            .eval enemyRows.add(row)
        }
    }
}
.eval itemColumns.lock()
.eval itemRows.lock()
.eval enemyKinds.lock()
.eval enemyColumns.lock()
.eval enemyRows.lock()
.if (enemyKinds.size() > 127) .error "too many enemies"
.if (itemColumns.size() > 255) .error "too many items"

.const ITEM_COUNT = itemColumns.size()
itemColumn:
    .fill ITEM_COUNT, itemColumns.get(i)
itemRow:
    .fill ITEM_COUNT, itemRows.get(i)

.const ENEMY_COUNT = enemyKinds.size()
enemyKind:
    .fill ENEMY_COUNT, enemyKinds.get(i)
enemyStartXLow:
    .fill ENEMY_COUNT, <(enemyColumns.get(i) * 8 - SPIKE_LEFT_MARGIN)
enemyStartXHigh:
    .fill ENEMY_COUNT, >(enemyColumns.get(i) * 8 - SPIKE_LEFT_MARGIN)
enemyStartYLow:
    .fill ENEMY_COUNT, <(enemyRows.get(i) * 8 + (enemyKinds.get(i) == KIND_STALACTITE ? 0 : 8 - SPIKE_HEIGHT))
enemyStartYHigh:
    .fill ENEMY_COUNT, >(enemyRows.get(i) * 8 + (enemyKinds.get(i) == KIND_STALACTITE ? 0 : 8 - SPIKE_HEIGHT))
enemyStartRow:
    .fill ENEMY_COUNT, enemyRows.get(i)
enemyCenterColumn:
    .fill ENEMY_COUNT, enemyColumns.get(i) + 1

.macro LevelMap() {
    .for (var row = 0; row < MAP_ROWS; row++) {
        .var line = levelRows.get(row)
        .for (var column = 0; column < MAP_COLUMNS; column++) {
            .var tile = levelChar(line.charAt(column))
            .if (tile == CH_DOOR_MIDDLE) {
                .if (levelRows.get(row - 1).charAt(column) != 'D') .eval tile = CH_DOOR_TOP
                .if (levelRows.get(row + 1).charAt(column) != 'D') .eval tile = CH_DOOR_BOTTOM
            }
            .byte tile
        }
    }
    .fill MAP_COLUMNS + SCREEN_COLUMNS, CH_BRICK
}
