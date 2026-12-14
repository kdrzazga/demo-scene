.encoding "screencode_mixed"

.macro PrintAt(text, row, column, color) {
    lda #<text
    ldx #>text
    ldy #color
    sty textColor
    jsr setText
    lda #<(SCREEN + row * SCREEN_COLUMNS + column)
    ldx #>(SCREEN + row * SCREEN_COLUMNS + column)
    jsr printText
}

setText:
    sta zpText
    stx zpText + 1
    rts

printText:
    sta zpScreen
    sta zpColor
    stx zpScreen + 1
    txa
    clc
    adc #>(COLOR_RAM - SCREEN)
    sta zpColor + 1
    ldy #0
!next:
    lda (zpText),y
    cmp #TEXT_END
    beq !done+
    sta (zpScreen),y
    lda textColor
    sta (zpColor),y
    iny
    bne !next-
!done:
    rts

loadLevel:
    jsr waitForFrame
    jsr hideSprites
    lda #D011_SCREEN_BLANK
    sta $d011
    ldx level
    lda levelBackgrounds,x
    sta $d021
    lda levelLightShades,x
    sta $d022
    lda levelDarkShades,x
    sta $d023
    lda levelMapLow,x
    sta zpText
    lda levelMapHigh,x
    sta zpText + 1
    lda #<(SCREEN + MAP_FIRST_ROW * SCREEN_COLUMNS)
    sta zpScreen
    sta zpColor
    lda #>(SCREEN + MAP_FIRST_ROW * SCREEN_COLUMNS)
    sta zpScreen + 1
    lda #>(COLOR_RAM + MAP_FIRST_ROW * SCREEN_COLUMNS)
    sta zpColor + 1
    lda #0
    sta fruitsLeft
    lda #ceil(MAP_SIZE / $100)
    sta mapPagesLeft
    ldy #0
!cell:
    lda (zpText),y
    sta (zpScreen),y
    tax
    bpl !colorless+
    cmp #CH_BANANA
    beq !fruit+
    cmp #CH_CHERRIES
    beq !fruit+
    cmp #CH_APPLE
    bne !notFruit+
!fruit:
    inc fruitsLeft
!notFruit:
    lda characterColors - CH_BANANA,x
    jmp !colored+
!colorless:
    lda #WHITE
!colored:
    sta (zpColor),y
    iny
    beq !nextPage+
    cpy #<MAP_SIZE
    bne !cell-
    lda mapPagesLeft
    cmp #1
    bne !cell-
    beq !mapDone+
!nextPage:
    inc zpText + 1
    inc zpScreen + 1
    inc zpColor + 1
    dec mapPagesLeft
    jmp !cell-
!mapDone:

    ldx level
    lda levelEnemiesLow,x
    sta zpText
    lda levelEnemiesHigh,x
    sta zpText + 1
    ldy #enemySetupEnd - enemySetup - 1
!enemyByte:
    lda (zpText),y
    sta enemySetup,y
    dey
    bpl !enemyByte-
    ldx #ENEMY_SLOTS - 1
    lda #0
!enemy:
    sta enemyFraction,x
    sta enemyGoesBack,x
    dex
    bpl !enemy-
    jsr placeMonster
    jsr updateEnemies

    ldx #SCREEN_COLUMNS - 1
!statusLine:
    lda #CH_SPACE
    sta SCREEN,x
    lda #WHITE
    sta COLOR_RAM,x
    dex
    bpl !statusLine-
    PrintAt(scoreText, 0, 0, WHITE)
    PrintAt(bestText, 0, 14, YELLOW)
    PrintAt(levelText, 0, 27, WHITE)
    ldx #MAXIMUM_LIVES - 1
    lda #RED
!lifeColor:
    sta COLOR_RAM + 36,x
    dex
    bpl !lifeColor-
    jsr drawStatus
    jsr waitForFrame
    lda #D011_SCREEN_ON
    sta $d011
    rts

drawMessageBox:
    ldx #SCREEN_COLUMNS - 1
!column:
    lda #CH_SPACE
    .for (var row = MESSAGE_ROW; row < MESSAGE_ROW + MESSAGE_ROWS; row++) {
        sta SCREEN + row * SCREEN_COLUMNS,x
    }
    dex
    bpl !column-
    rts

.macro DrawFruit(character, row, column, upperColor, lowerColor) {
    .for (var part = 0; part < 4; part++) {
        .var cell = (row + floor(part / 2)) * SCREEN_COLUMNS + column + mod(part, 2)
        lda #character + part
        sta SCREEN + cell
        .if (part < 2) {
            lda #MULTICOLOR + upperColor
        } else {
            lda #MULTICOLOR + lowerColor
        }
        sta COLOR_RAM + cell
    }
}

drawTitle:
    lda #BLUE
    sta $d021
    jsr drawMessageBox
    ldx #SUNFLOWER_COLUMNS - 1
!stemColumn:
    .for (var row = MESSAGE_ROW + MESSAGE_ROWS; row < GROUND_ROW; row++) {
        sta SCREEN + row * SCREEN_COLUMNS + SUNFLOWER_COLUMN,x
    }
    dex
    bpl !stemColumn-
    PrintAt(presentsText, MESSAGE_ROW, 7, CYAN)
    PrintAt(titleText, MESSAGE_ROW + 2, 13, YELLOW)
    DrawFruit(CH_BANANA, MESSAGE_ROW + 4, 5, YELLOW, YELLOW)
    DrawFruit(CH_CHERRIES, MESSAGE_ROW + 4, 16, GREEN, RED)
    DrawFruit(CH_APPLE, MESSAGE_ROW + 4, 27, GREEN, GREEN)
    PrintAt(bananaText, MESSAGE_ROW + 5, 8, WHITE)
    PrintAt(cherriesText, MESSAGE_ROW + 5, 19, WHITE)
    PrintAt(appleText, MESSAGE_ROW + 5, 30, WHITE)
    PrintAt(goalText, MESSAGE_ROW + 7, 5, WHITE)
    PrintAt(dangerText, MESSAGE_ROW + 8, 4, WHITE)
    PrintAt(controlsText, MESSAGE_ROW + 10, 1, CYAN)
    PrintAt(jumpText, MESSAGE_ROW + 11, 3, CYAN)
    PrintAt(dropText, MESSAGE_ROW + 12, 6, CYAN)
    PrintAt(startText, MESSAGE_ROW + 14, 10, YELLOW)
    PrintAt(copyrightText, SCREEN_ROWS - 1, SCREEN_COLUMNS - 13, WHITE)
    rts

drawGameOver:
    jsr drawMessageBox
    PrintAt(gameOverText, MESSAGE_ROW + 5, 11, YELLOW)
    PrintAt(startText, MESSAGE_ROW + 8, 10, WHITE)
    rts

drawVictory:
    jsr drawMessageBox
    PrintAt(victoryText, MESSAGE_ROW + 4, 10, YELLOW)
    PrintAt(fullText, MESSAGE_ROW + 6, 8, WHITE)
    PrintAt(startText, MESSAGE_ROW + 9, 10, WHITE)
    rts

.macro PrintScore(digits, column) {
    ldx #0
    ldy #0
!pair:
    lda digits,x
    lsr
    lsr
    lsr
    lsr
    ora #$30
    sta SCREEN + column,y
    iny
    lda digits,x
    and #$0f
    ora #$30
    sta SCREEN + column,y
    iny
    inx
    cpx #3
    bne !pair-
}

drawStatus:
    PrintScore(score, 6)
    PrintScore(bestScore, 19)
    lda level
    clc
    adc #$31
    sta SCREEN + 33
    ldx #MAXIMUM_LIVES - 1
!life:
    lda #CH_LIFE
    cpx lives
    bcc !owned+
    lda #CH_SPACE
!owned:
    sta SCREEN + 36,x
    dex
    bpl !life-
    rts

animateLiquids:
    lda frameCounter
    and #%00000111
    bne !done+
    ldx #liquidCharactersEnd - liquidCharacters - 1
!line:
    lda liquidCharacters,x
    asl
    adc #0
    asl
    adc #0
    sta liquidCharacters,x
    dex
    bpl !line-
!done:
    rts

copyRomCharacters:
    lda #$33
    sta $01
    ldx #0
!copy:
    .for (var page = 0; page < ROM_CHARSET_PAGES; page++) {
        lda ROM_MIXED_CASE_CHARSET + page * $100,x
        sta CHARSET + page * $100,x
    }
    inx
    bne !copy-
    lda #$37
    sta $01
    rts

scoreText:
    .text "Score 000000"
    .byte TEXT_END
bestText:
    .text "Best 000000"
    .byte TEXT_END
levelText:
    .text "Level 1"
    .byte TEXT_END
presentsText:
    .text "Komoda & Amiga + presents:"
    .byte TEXT_END
titleText:
    .text "FRUIT MONSTER"
    .byte TEXT_END
bananaText:
    .text "3 pts"
    .byte TEXT_END
cherriesText:
    .text "4 pts"
    .byte TEXT_END
appleText:
    .text "5 pts"
    .byte TEXT_END
goalText:
    .text "Eat all the fruit on 5 levels"
    .byte TEXT_END
dangerText:
    .text "Avoid the creatures and the pits"
    .byte TEXT_END
controlsText:
    .text "Joystick 2, or W A S D + SHIFT/SPACE"
    .byte TEXT_END
jumpText:
    .text "Jump: FIRE, up, W, SHIFT or SPACE"
    .byte TEXT_END
dropText:
    .text "Drop off a platform: down, S"
    .byte TEXT_END
startText:
    .text "Press FIRE or SHIFT"
    .byte TEXT_END
copyrightText:
    .text "(c) K&A+ 2026"
    .byte TEXT_END
gameOverText:
    .text "The monster fainted"
    .byte TEXT_END
victoryText:
    .text "All fruit eaten!"
    .byte TEXT_END
fullText:
    .text "The monster is full now"
    .byte TEXT_END

characterColors:
    .fill 4, MULTICOLOR + YELLOW
    .byte MULTICOLOR + GREEN, MULTICOLOR + GREEN, MULTICOLOR + RED, MULTICOLOR + RED
    .fill 4, MULTICOLOR + GREEN
    .byte MULTICOLOR + GREEN, MULTICOLOR + BLACK, MULTICOLOR + YELLOW, MULTICOLOR + CYAN, MULTICOLOR + BLUE
    .byte MULTICOLOR + GREEN, MULTICOLOR + CYAN, MULTICOLOR + YELLOW
    .byte MULTICOLOR + RED, MULTICOLOR + BLUE, MULTICOLOR + YELLOW
    .fill 3, MULTICOLOR + YELLOW
    .byte GREEN, CYAN, YELLOW, WHITE, YELLOW, RED
    .fill SUNFLOWER_COLUMNS * 3, MULTICOLOR + YELLOW
    .fill SUNFLOWER_COLUMNS * 3, MULTICOLOR + GREEN
    .byte RED, WHITE, PURPLE, YELLOW, GREEN
    .fill 3, MULTICOLOR + BLACK
    .fill SUN_CELLS * SUN_CELLS, YELLOW
    .fill ceilingCharacters.size(), BLACK
characterColorsEnd:
.errorif characterColorsEnd - characterColors != CH_END - CH_BANANA, "a game character has no color"
levelBackgrounds:
    .byte LIGHT_BLUE, DARK_GRAY, BLUE, LIGHT_BLUE, BLACK
levelLightShades:
    .byte WHITE, LIGHT_GRAY, WHITE, WHITE, WHITE
levelDarkShades:
    .byte BROWN, GRAY, BROWN, BROWN, BROWN
levelGravity:
    .fill LEVEL_COUNT - 1, EARTH_GRAVITY
    .byte SPACE_GRAVITY
levelMapLow:
    .byte <gardenMapData, <caveMapData, <egyptMapData, <arcticMapData, <spaceMapData
levelMapHigh:
    .byte >gardenMapData, >caveMapData, >egyptMapData, >arcticMapData, >spaceMapData
levelEnemiesLow:
    .byte <gardenEnemyData, <caveEnemyData, <egyptEnemyData, <arcticEnemyData, <spaceEnemyData
levelEnemiesHigh:
    .byte >gardenEnemyData, >caveEnemyData, >egyptEnemyData, >arcticEnemyData, >spaceEnemyData
textColor:
    .byte 0
mapPagesLeft:
    .byte 0
