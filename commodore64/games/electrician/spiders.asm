.const SPIDER_SLOTS = 2
.const LAST_MONSTER_SPRITE = 6
.const SPIDER_COLOR = PURPLE
.const SPIDER_CENTRE = 24
.const SPIDER_PAUSE_FRAMES = 250
.const SPIDER_HIT_DISTANCE = 22
.const SPIDER_SPRITE_Y_SHIFT = SPRITE_Y_OFFSET - 13
.const SPIDER_LAST_COLUMN = LAST_SLOT_COLUMN - 1

resetSpiderTable:
    lda #0
    sta spiderCount
    rts

recordSpider:
    ldx spiderCount
    cpx #SPIDER_SLOTS
    bcs !full+
    lda spiderSpawnRow
    sta spiderRow,x
    lda spiderSpawnColumn
    sta spiderFirstColumn,x
    jsr columnToSpiderX
    sta spiderX,x
    lda spiderSpawnDirection
    sta spiderDirection,x
    lda #0
    sta spiderPauseTimer,x
    inc spiderCount
!full:
    rts

columnToSpiderX:
    asl
    asl
    asl
    sec
    sbc #SPIDER_CENTRE - 4
    rts

findFloorEnds:
    stx floorStartColumn
    clc
    adc #1
    sta floorSurfaceRow
    lda floorStartColumn
    sta floorFirstColumn
!left:
    lda floorFirstColumn
    cmp #FIRST_SLOT_COLUMN
    beq !leftFound+
    sec
    sbc #1
    tay
    ldx floorSurfaceRow
    jsr isSolidAt
    bcc !leftFound+
    dec floorFirstColumn
    jmp !left-
!leftFound:
    lda floorStartColumn
    sta floorLastColumn
!right:
    lda floorLastColumn
    cmp #SPIDER_LAST_COLUMN
    beq !rightFound+
    clc
    adc #1
    tay
    ldx floorSurfaceRow
    jsr isSolidAt
    bcc !rightFound+
    inc floorLastColumn
    jmp !right-
!rightFound:
    rts

initSpiders:
    lda #0
    sta $d01d
    lda #LAST_MONSTER_SPRITE
    sec
    sbc ratCount
    sta nextMonsterSprite
    ldx #0
!spider:
    cpx spiderCount
    beq !done+
    stx spiderIndex
    lda nextMonsterSprite
    sta spiderSpriteNumber,x
    tay
    lda spriteBitOf,y
    sta spiderSpriteBit,x
    dec nextMonsterSprite
    lda #SPIDER_COLOR
    sta $d027,y
    lda $d01c
    ora spiderSpriteBit,x
    sta $d01c
    lda $d01d
    ora spiderSpriteBit,x
    sta $d01d
    lda $d015
    ora spiderSpriteBit,x
    sta $d015
    lda spiderFirstColumn,x
    pha
    lda spiderRow,x
    tay
    pla
    tax
    tya
    jsr findFloorEnds
    ldx spiderIndex
    lda floorFirstColumn
    jsr columnToSpiderX
    sta spiderMinX,x
    lda floorLastColumn
    jsr columnToSpiderX
    sta spiderMaxX,x
    inx
    jmp !spider-
!done:
    lda nextMonsterSprite
    cmp #BUG_LIMIT
    bcc !limitKnown+
    lda #BUG_LIMIT
!limitKnown:
    sta bugLimit
    rts

updateSpiders:
    ldx #0
!spider:
    cpx spiderCount
    beq !done+
    stx spiderIndex
    jsr walkSpider
    ldx spiderIndex
    jsr placeSpiderSprite
    ldx spiderIndex
    jsr checkSpiderBitesPlayer
    ldx spiderIndex
    inx
    jmp !spider-
!done:
    rts

walkSpider:
    lda spiderPauseTimer,x
    beq !walking+
    dec spiderPauseTimer,x
    bne !done+
    lda spiderDirection,x
    eor #$ff
    clc
    adc #1
    sta spiderDirection,x
    rts
!walking:
    lda frameCounter
    and #1
    bne !done+
    lda spiderX,x
    clc
    adc spiderDirection,x
    sta spiderX,x
    ldy spiderDirection,x
    bmi !headingLeft+
    cmp spiderMaxX,x
    bcc !done+
    jmp !pauseAtEdge+
!headingLeft:
    cmp spiderMinX,x
    beq !pauseAtEdge+
    bcs !done+
!pauseAtEdge:
    lda #SPIDER_PAUSE_FRAMES
    sta spiderPauseTimer,x
!done:
    rts

placeSpiderSprite:
    lda spiderX,x
    lsr
    lsr
    and #1
    clc
    adc #FRAME_SPIDER + SPRITE_POINTER_BASE
    ldy spiderSpriteNumber,x
    sta SPRITE_POINTERS,y
    lda spiderRow,x
    sec
    sbc viewTopRow
    cmp #PLAY_ROWS
    bcc !visible+
    lda #0
    jmp !yKnown+
!visible:
    asl
    asl
    asl
    clc
    adc fineScrollDown
    clc
    adc #SPIDER_SPRITE_Y_SHIFT
!yKnown:
    sta spiderSpriteY
    tya
    asl
    tay
    lda spiderSpriteY
    sta $d001,y
    lda spiderX,x
    clc
    adc #SPRITE_X_OFFSET
    sta $d000,y
    lda spiderSpriteBit,x
    bcs !highX+
    eor #$ff
    and $d010
    sta $d010
    rts
!highX:
    ora $d010
    sta $d010
    rts

checkSpiderBitesPlayer:
    lda playerDyingTimer
    ora playerSafeTimer
    bne !safe+
    lda #PLAYER_HEIGHT - 1
    jsr rowAtOffset
    cmp spiderRow,x
    beq !sameLevel+
    clc
    adc #1
    cmp spiderRow,x
    bne !safe+
!sameLevel:
    lda spiderX,x
    clc
    adc #SPIDER_CENTRE - PLAYER_CENTRE
    sta touchX
    lda #SPIDER_HIT_DISTANCE
    sta touchDistance
    jsr isPlayerNearX
    bcc !safe+
    jmp killPlayer
!safe:
    rts

spriteBitOf:
    .fill 8, 1 << i

spiderCount:
    .byte 0
spiderRow:
    .fill SPIDER_SLOTS, 0
spiderX:
    .fill SPIDER_SLOTS, 0
spiderDirection:
    .fill SPIDER_SLOTS, 0
spiderFirstColumn:
    .fill SPIDER_SLOTS, 0
spiderMinX:
    .fill SPIDER_SLOTS, 0
spiderMaxX:
    .fill SPIDER_SLOTS, 0
spiderPauseTimer:
    .fill SPIDER_SLOTS, 0
spiderSpriteNumber:
    .fill SPIDER_SLOTS, 0
spiderSpriteBit:
    .fill SPIDER_SLOTS, 0
spiderSpawnRow:
    .byte 0
spiderSpawnColumn:
    .byte 0
spiderSpawnDirection:
    .byte 0
spiderIndex:
    .byte 0
spiderSpriteY:
    .byte 0
nextMonsterSprite:
    .byte 0
floorStartColumn:
    .byte 0
floorSurfaceRow:
    .byte 0
floorFirstColumn:
    .byte 0
floorLastColumn:
    .byte 0
