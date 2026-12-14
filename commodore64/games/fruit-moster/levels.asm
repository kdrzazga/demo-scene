.function standingOn(row) {
    .return FEET_OFFSET + row * 8
}

.struct Enemy {kind, start, height, first, last, speed}

.function walker(kind, row, start, first, last, speed) {
    .return Enemy(kind, start, standingOn(row), first, last, speed)
}

.function flyer(kind, row, start, first, last, speed) {
    .return Enemy(kind, start, standingOn(row), first, last, speed)
}

.function climber(kind, x, start, first, last, speed) {
    .return Enemy(kind, start, x, first, last, speed)
}

.var gardenMap = List().add(
    "....................................O...",
    "........................................",
    "........................................",
    "........................................",
    "..a...............c...b...........b..c..",
    "......*.................................",
    "=========........========.......========",
    "........................................",
    ".........b...b...............a..........",
    "................*.......................",
    "........=========........========.......",
    "........................................",
    ".c..............b...b................c..",
    ".....*..................................",
    "========.......=========.........=======",
    "........................................",
    ".......b....c.....S.......b....b........",
    "..........*..................*..........",
    "......=========.........===========.....",
    "........................................",
    ".....1......b..2.......b..3.b.....4.c...",
    "..........*......*.......*.......*......",
    "========================================",
    "%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%").lock()
.var caveMap = List().add(
    "........................................",
    "........................................",
    "........................................",
    "........................................",
    ".........a..b.....c........a..b.........",
    "........................................",
    "........======...=====....======........",
    ".........V..v.....v..........v..........",
    ".c..b..........b.....c..............b...",
    "........................................",
    "=======........=========..........======",
    ".....v...........V....v.............*v..",
    "..*....b...c......*.......b...b.........",
    "........................................",
    ".......=======............=======.......",
    "...........v...................V........",
    ".b.......*......c....b.......*.......a..",
    "........................................",
    "======.........=========..........======",
    "..v..................V..................",
    "........b.........b....b........c....b..",
    "........................................",
    "============.....=========.....=========",
    "%%%%%%%%%%%%~~~~~%%%%%%%%%~~~~~%%%%%%%%%").lock()
.var egyptMap = List().add(
    "........................................",
    "....+..................+..............+.",
    "..............+.................+.......",
    "........................................",
    "..c..b....+........b..a......+.....b..c.",
    "........................................",
    ".=======...........======..........=====",
    ".........................+..............",
    ".....*....b..a.c......*....b...b........",
    "........................................",
    "..........=======..........=======...+..",
    ".+......................................",
    "..b...b.....*......b...c......*.....b.a.",
    "........................................",
    "..=======.........========.........=====",
    "........................................",
    "...........b..c.....*..*....b..c........",
    "........................................",
    ".....<>....======....<>....======.......",
    "....<^^>............<^^>................",
    "...<^^^^>.b.....b..<^^^^>.c.......b...a.",
    "..<^^^^^^>........<^^^^^^>..............",
    "============....============....========",
    "%%%%%%%%%%%%~~~~%%%%%%%%%%%%~~~~%%%%%%%%").lock()

.var arcticMap = List().add(
    "........................................",
    "...*.................*...............*..",
    "............*.................*.........",
    "........................................",
    ".b..c............b..a.b............b..c.",
    "........................................",
    "======..........=========.........======",
    "...................*....................",
    "....*....b..c.............b..b......*...",
    "........................................",
    "........=======..........=======........",
    "................*.......................",
    "a...b.............b..c......*.....b..a..",
    "........................................",
    "=======..........=======.........=======",
    ".....................................*..",
    "...*.....b..c.............b.c...........",
    "...................*....................",
    ".........======..........======.........",
    ".....................*..................",
    ".......b........b.....b........c....b...",
    "........................................",
    "==========....============....==========",
    "%%%%%%%%%%~~~~%%%%%%%%%%%%~~~~%%%%%%%%%%").lock()
.var spaceMap = List().add(
    "........................................",
    "....*....................*..............",
    "................*...................*...",
    "........................................",
    "........b..a......c.b.......b..a........",
    "..*.....................................",
    ".......======.....====.....======.......",
    "..............*.......................*.",
    "........................*.....*.........",
    "a..b............b..b..c............b..c.",
    "........................................",
    "======.........==========.........======",
    "........................................",
    "........*.......................*.......",
    ".....................*..................",
    "..*.....b..c...............b..b......*..",
    "..................*.....................",
    "........======............======........",
    "........................................",
    "..........*..................*..........",
    ".....b............b..c..*.........b...a.",
    "............*...........................",
    "=======..........======...*......=======",
    "%%%%%%%..*.......%%%%%%.......*..%%%%%%%").lock()

.var gardenEnemies = List().add(
    walker(ENEMY_BEETLE, 23, 100, 48, 148, $50),
    walker(ENEMY_BEETLE, 19, 120, 96, 128, $40),
    flyer(ENEMY_BEE, 11, 148, 0, 148, $a0)).lock()
.var caveEnemies = List().add(
    walker(ENEMY_RAT, 23, 80, 68, 92, $50),
    walker(ENEMY_RAT, 11, 70, 60, 84, $60),
    walker(ENEMY_SNAKE, 19, 64, 60, 84, $28),
    walker(ENEMY_SNAKE, 15, 110, 104, 120, $28),
    walker(ENEMY_SNAKE, 15, 40, 28, 44, $20)).lock()
.var egyptEnemies = List().add(
    walker(ENEMY_MUMMY, 23, 84, 64, 100, $40),
    walker(ENEMY_MUMMY, 15, 80, 72, 92, $30),
    walker(ENEMY_MUMMY, 7, 80, 76, 88, $20),
    flyer(ENEMY_PHARAOH, 11, 148, 0, 148, $a0),
    flyer(ENEMY_PHARAOH, 7, 40, 30, 148, $80),
    flyer(ENEMY_PHARAOH, 19, 110, 40, 120, $60)).lock()
.var arcticEnemies = List().add(
    walker(ENEMY_PENGUIN, 23, 80, 56, 92, $50),
    walker(ENEMY_PENGUIN, 15, 76, 68, 84, $30),
    walker(ENEMY_PENGUIN, 7, 70, 64, 88, $40),
    flyer(ENEMY_OWL, 11, 148, 0, 148, $a0),
    flyer(ENEMY_OWL, 19, 30, 20, 130, $90)).lock()
.var spaceEnemies = List().add(
    walker(ENEMY_ALIEN, 12, 72, 60, 88, $50),
    flyer(ENEMY_SAUCER, 18, 148, 0, 148, $a0),
    flyer(ENEMY_SAUCER, 7, 40, 20, 130, $b0),
    climber(ENEMY_SATELLITE, 40, 60, 60, 190, $c0),
    climber(ENEMY_SATELLITE, 96, 190, 60, 190, $d0)).lock()

.function fruitCharacter(symbol) {
    .if (symbol == "b") .return CH_BANANA
    .if (symbol == "c") .return CH_CHERRIES
    .if (symbol == "a") .return CH_APPLE
    .return 0
}

.macro LevelMap(rows, platform, filling, liquid, decoration, hasStalactites) {
    .errorif rows.size() != MAP_ROWS, "a level map needs 24 rows"
    .var cells = List()
    .for (var i = 0; i < MAP_SIZE; i++) .eval cells.add(CH_SPACE)
    .for (var row = 0; row < MAP_ROWS; row++) {
        .errorif rows.get(row).size() != SCREEN_COLUMNS, "a level map row needs 40 columns"
        .for (var column = 0; column < SCREEN_COLUMNS; column++) {
            .var symbol = rows.get(row).substring(column, column + 1)
            .var cell = row * SCREEN_COLUMNS + column
            .if (symbol == "=") .eval cells.set(cell, platform)
            .if (symbol == "%") .eval cells.set(cell, filling)
            .if (symbol == "~") .eval cells.set(cell, liquid)
            .if (symbol == "v") .eval cells.set(cell, CH_SHORT_STALACTITE)
            .if (symbol == "V") {
                .eval cells.set(cell, CH_LONG_STALACTITE)
                .eval cells.set(cell + SCREEN_COLUMNS, CH_LONG_STALACTITE + 1)
            }
            .if (symbol == "O") {
                .for (var part = 0; part < SUN_CELLS * SUN_CELLS; part++) {
                    .eval cells.set(cell + floor(part / SUN_CELLS) * SCREEN_COLUMNS + mod(part, SUN_CELLS), CH_SUN + part)
                }
            }
            .if (symbol == "S") {
                .for (var part = 0; part < SUNFLOWER_ROWS * SUNFLOWER_COLUMNS; part++) {
                    .var partRow = floor(part / SUNFLOWER_COLUMNS)
                    .eval cells.set(cell + partRow * SCREEN_COLUMNS + mod(part, SUNFLOWER_COLUMNS), CH_SUNFLOWER + part)
                }
            }
            .for (var flower = 0; flower < FLOWER_KINDS; flower++) {
                .if (symbol == "" + (flower + 1)) {
                    .eval cells.set(cell, CH_FLOWERS + flower)
                    .eval cells.set(cell + SCREEN_COLUMNS, CH_STALK)
                }
            }
            .if (symbol == "<") .eval cells.set(cell, CH_PYRAMID_LEFT)
            .if (symbol == "^") .eval cells.set(cell, CH_PYRAMID)
            .if (symbol == ">") .eval cells.set(cell, CH_PYRAMID_RIGHT)
            .if (symbol == "+") .eval cells.set(cell, CH_STAR)
            .if (symbol == "*") .eval cells.set(cell, decoration)
            .if (fruitCharacter(symbol) != 0) {
                .eval cells.set(cell, fruitCharacter(symbol))
                .eval cells.set(cell + 1, fruitCharacter(symbol) + 1)
                .eval cells.set(cell + SCREEN_COLUMNS, fruitCharacter(symbol) + 2)
                .eval cells.set(cell + SCREEN_COLUMNS + 1, fruitCharacter(symbol) + 3)
            }
        }
    }
    .if (hasStalactites) {
        .for (var cell = 0; cell < CEILING_ROWS * SCREEN_COLUMNS; cell++) {
            .var patternRow = floor(cell / SCREEN_COLUMNS)
            .var patternColumn = mod(mod(cell, SCREEN_COLUMNS), CEILING_PATTERN_COLUMNS)
            .var number = ceilingCells.get(patternRow * CEILING_PATTERN_COLUMNS + patternColumn)
            .if (number >= 0) .eval cells.set(cell, CH_CEILING + number)
        }
    }
    .fill MAP_SIZE, cells.get(i)
}

.macro LevelEnemies(enemies) {
    .errorif enemies.size() > ENEMY_SLOTS, "too many enemies for the free sprites"
    .var slots = List()
    .for (var i = 0; i < ENEMY_SLOTS; i++) {
        .if (i < enemies.size()) {
            .eval slots.add(enemies.get(i))
        } else {
            .eval slots.add(Enemy(ENEMY_NONE, 0, 0, 0, 0, 0))
        }
    }
    .fill ENEMY_SLOTS, slots.get(i).kind
    .fill ENEMY_SLOTS, slots.get(i).start
    .fill ENEMY_SLOTS, slots.get(i).height
    .fill ENEMY_SLOTS, slots.get(i).first
    .fill ENEMY_SLOTS, slots.get(i).last
    .fill ENEMY_SLOTS, slots.get(i).speed
}

* = LEVEL_DATA "Levels"
gardenMapData:
    LevelMap(gardenMap, CH_GRASS, CH_SOIL, CH_WATER, CH_TUFT, false)
caveMapData:
    LevelMap(caveMap, CH_STONE, CH_STONE, CH_LAVA, CH_CRYSTAL, true)
egyptMapData:
    LevelMap(egyptMap, CH_SANDSTONE, CH_SAND, CH_QUICKSAND, CH_ANKH, false)
arcticMapData:
    LevelMap(arcticMap, CH_ICE, CH_SNOW, CH_WATER, CH_SNOWFLAKE, false)
spaceMapData:
    LevelMap(spaceMap, CH_METAL, CH_METAL, CH_SPACE, CH_STAR, false)
gardenEnemyData:
    LevelEnemies(gardenEnemies)
caveEnemyData:
    LevelEnemies(caveEnemies)
egyptEnemyData:
    LevelEnemies(egyptEnemies)
arcticEnemyData:
    LevelEnemies(arcticEnemies)
spaceEnemyData:
    LevelEnemies(spaceEnemies)
