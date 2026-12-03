mapRowLow:
    .fill MAX_MAP_ROWS, <(BUILDING_MAP + i * SCREEN_COLUMNS)
mapRowHigh:
    .fill MAX_MAP_ROWS, >(BUILDING_MAP + i * SCREEN_COLUMNS)
colorMapRowLow:
    .fill MAX_MAP_ROWS, <(COLOR_MAP + i * SCREEN_COLUMNS)
colorMapRowHigh:
    .fill MAX_MAP_ROWS, >(COLOR_MAP + i * SCREEN_COLUMNS)

buildLevel:
    stx zpSource
    sty zpSource + 1
    ldy #0
    lda (zpSource),y
    sta groundRow
    clc
    adc #1 - PLAY_ROWS
    sta lastViewTopRow
    asl
    asl
    asl
    sta maxViewPixel
    jsr resetCircuitTables
    jsr resetRatTable
    jsr resetSpiderTable
    jsr clearMap
    jsr drawBuildingFrame
    ldy #1
!command:
    lda (zpSource),y
    bne !notEnd+
    jmp !done+
!notEnd:
    cmp #LEVEL_SLAB
    bne !notSlab+
    jmp !slab+
!notSlab:
    cmp #LEVEL_RAT
    bne !notRat+
    jmp !rat+
!notRat:
    cmp #LEVEL_SPIDER
    bne !char+
    jmp !spider+
!char:
    iny
    lda (zpSource),y
    tax
    iny
    lda (zpSource),y
    sta charColumn
    iny
    lda (zpSource),y
    iny
    sty levelReadIndex
    jsr recordSocket
    ldy charColumn
    jsr putMapChar
    ldy levelReadIndex
    jmp !command-
!slab:
    iny
    lda (zpSource),y
    sta slabTop
    iny
    lda (zpSource),y
    sta slabLeft
    iny
    lda (zpSource),y
    sta slabRight
    iny
    lda (zpSource),y
    clc
    adc slabTop
    sec
    sbc #1
    sta slabBottom
    iny
    sty levelReadIndex
    jsr drawSlab
    jsr recordSlab
    ldy levelReadIndex
    jmp !command-
!rat:
    iny
    lda (zpSource),y
    sta ratSpawnRow
    iny
    lda (zpSource),y
    sta ratSpawnColumn
    iny
    lda (zpSource),y
    sta ratSpawnDirection
    iny
    sty levelReadIndex
    jsr recordRat
    ldy levelReadIndex
    jmp !command-
!spider:
    iny
    lda (zpSource),y
    sta spiderSpawnRow
    iny
    lda (zpSource),y
    sta spiderSpawnColumn
    iny
    lda (zpSource),y
    sta spiderSpawnDirection
    iny
    sty levelReadIndex
    jsr recordSpider
    ldy levelReadIndex
    jmp !command-
!done:
    jmp assignSocketsToSlabs

putMapChar:
    pha
    lda mapRowLow,x
    sta zpTarget
    lda mapRowHigh,x
    sta zpTarget + 1
    pla
    sta (zpTarget),y
    rts

clearMap:
    ldx #0
!row:
    ldy #SCREEN_COLUMNS - 1
    lda #CH_SPACE
!column:
    jsr putMapChar
    dey
    bpl !column-
    inx
    cpx #MAX_MAP_ROWS
    bne !row-
    rts

drawBuildingFrame:
    ldx #0
!row:
    ldy #COLUMN_LEFT_LADDER
    lda #CH_LADDER_LEFT
    jsr putMapChar
    ldy #COLUMN_RIGHT_LADDER
    jsr putMapChar
    ldy #COLUMN_LEFT_LADDER + 1
    lda #CH_LADDER_RIGHT
    jsr putMapChar
    ldy #COLUMN_RIGHT_LADDER + 1
    jsr putMapChar
    ldy #COLUMN_LEFT_POWERLINE
    lda #CH_POWERLINE
    jsr putMapChar
    ldy #COLUMN_RIGHT_POWERLINE
    jsr putMapChar
    inx
    cpx groundRow
    bne !row-
!groundRow:
    ldy #SCREEN_COLUMNS - 1
    lda #CH_GROUND
!ground:
    jsr putMapChar
    dey
    bpl !ground-
    inx
    cpx #MAX_MAP_ROWS
    bne !groundRow-
    rts

drawSlab:
    ldx slabTop
!row:
    lda #CH_SLAB_LEFT
    cpx slabTop
    bne !notTop+
    lda #CH_SLAB_TOP_LEFT
!notTop:
    cpx slabBottom
    bne !notBottom+
    lda #CH_SLAB_BOTTOM_LEFT
!notBottom:
    sta slabRowFirstChar
    ldy slabLeft
    jsr putMapChar
    iny
    lda slabRowFirstChar
    clc
    adc #1
!middle:
    cpy slabRight
    beq !last+
    sta (zpTarget),y
    iny
    jmp !middle-
!last:
    clc
    adc #1
    sta (zpTarget),y
    inx
    cpx slabBottom
    beq !row-
    bcc !row-
    rts

charColumn:
    .byte 0
levelReadIndex:
    .byte 0
slabTop:
    .byte 0
slabLeft:
    .byte 0
slabRight:
    .byte 0
slabBottom:
    .byte 0
slabRowFirstChar:
    .byte 0

groundRow:
    .byte 0
lastViewTopRow:
    .byte 0
maxViewPixel:
    .byte 0

levelTableLow:
    .byte <level1, <level2, <level3, <level4
levelTableHigh:
    .byte >level1, >level2, >level3, >level4

level1:
    .byte 28
    .byte LEVEL_SLAB, 0, 7, 32, 4
    .byte LEVEL_SLAB, 7, 7, 32, 4
    .byte LEVEL_SLAB, 14, 7, 32, 4
    .byte LEVEL_SLAB, 21, 7, 32, 4
    .byte LEVEL_CHAR, 3, 11, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 3, 27, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 7, 14, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 7, 22, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 10, 12, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 10, 26, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 14, 18, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 17, 10, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 17, 25, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 21, 12, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 21, 28, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 24, 16, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 24, 23, CH_SOCKET_CEILING
    .byte LEVEL_END

level2:
    .byte 35
    .byte LEVEL_SLAB, 0, 7, 32, 4
    .byte LEVEL_SLAB, 7, 7, 32, 4
    .byte LEVEL_SLAB, 14, 7, 18, 4
    .byte LEVEL_SLAB, 14, 21, 32, 4
    .byte LEVEL_SLAB, 21, 7, 32, 4
    .byte LEVEL_SLAB, 28, 7, 32, 4
    .byte LEVEL_CHAR, 3, 13, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 3, 25, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 7, 10, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 7, 29, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 10, 15, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 10, 24, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 14, 12, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 14, 24, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 17, 16, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 21, 16, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 21, 27, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 24, 11, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 24, 22, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 28, 19, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 31, 12, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 31, 28, CH_SOCKET_CEILING
    .byte LEVEL_RAT, 34, 10, RAT_HEADING_RIGHT
    .byte LEVEL_RAT, 20, 25, RAT_HEADING_LEFT
    .byte LEVEL_RAT, 13, 9, RAT_HEADING_RIGHT
    .byte LEVEL_RAT, 13, 30, RAT_HEADING_LEFT
    .byte LEVEL_END

level3:
    .byte 28
    .byte LEVEL_SLAB, 0, 7, 32, 4
    .byte LEVEL_SLAB, 7, 7, 18, 4
    .byte LEVEL_SLAB, 7, 21, 32, 4
    .byte LEVEL_SLAB, 14, 7, 32, 4
    .byte LEVEL_SLAB, 21, 7, 32, 4
    .byte LEVEL_CHAR, 3, 9, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 3, 20, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 7, 16, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 7, 27, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 10, 11, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 10, 29, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 14, 13, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 14, 24, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 17, 19, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 21, 10, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 21, 26, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 24, 14, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 24, 28, CH_SOCKET_CEILING
    .byte LEVEL_SPIDER, 13, 20, SPIDER_HEADING_RIGHT
    .byte LEVEL_END

level4:
    .byte 35
    .byte LEVEL_SLAB, 0, 7, 32, 4
    .byte LEVEL_SLAB, 7, 7, 32, 4
    .byte LEVEL_SLAB, 14, 7, 32, 4
    .byte LEVEL_SLAB, 21, 7, 32, 4
    .byte LEVEL_SLAB, 28, 7, 32, 4
    .byte LEVEL_CHAR, 3, 12, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 3, 26, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 7, 18, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 10, 10, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 10, 22, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 14, 15, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 14, 28, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 17, 12, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 17, 25, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 21, 20, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 24, 9, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 24, 17, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 24, 29, CH_SOCKET_CEILING
    .byte LEVEL_CHAR, 28, 13, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 28, 24, CH_SOCKET_FLOOR
    .byte LEVEL_CHAR, 31, 19, CH_SOCKET_CEILING
    .byte LEVEL_SPIDER, 27, 12, SPIDER_HEADING_RIGHT
    .byte LEVEL_SPIDER, 13, 26, SPIDER_HEADING_LEFT
    .byte LEVEL_END
