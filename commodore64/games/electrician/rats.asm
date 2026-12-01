.const RAT_SLOTS = 4
.const LAST_RAT_SPRITE = 6
.const RAT_COLOR = LIGHT_GRAY
.const RAT_CENTRE = 12
.const RAT_LAST_COLUMN = LAST_SLOT_COLUMN - 1
.const RAT_PUSH_PIXELS = 6
.const RAT_SLIDE_OFF_LIMIT = 16

resetRatTable:
    lda #0
    sta ratCount
    rts

recordRat:
    ldx ratCount
    cpx #RAT_SLOTS
    bcs !full+
    lda ratSpawnRow
    sta ratRow,x
    lda ratSpawnColumn
    sta ratFirstColumn,x
    asl
    asl
    asl
    sec
    sbc #RAT_CENTRE - 4
    sta ratX,x
    lda ratSpawnDirection
    sta ratDirection,x
    inc ratCount
!full:
    rts

initRats:
    lda $d015
    and #%10000111
    sta $d015
    ldx #0
!rat:
    cpx ratCount
    beq !done+
    stx ratIndex
    jsr findRatFloorEnds
    ldx ratIndex
    lda #RAT_COLOR
    ldy ratSpriteNumber,x
    sta $d027,y
    lda $d01c
    ora ratSpriteBits,x
    sta $d01c
    lda $d015
    ora ratSpriteBits,x
    sta $d015
    inx
    jmp !rat-
!done:
    lda #LAST_RAT_SPRITE
    sec
    sbc ratCount
    cmp #BUG_LIMIT
    bcc !limitKnown+
    lda #BUG_LIMIT
!limitKnown:
    sta bugLimit
    rts

findRatFloorEnds:
    lda ratRow,x
    clc
    adc #1
    sta ratSurfaceRow
    lda ratFirstColumn,x
    sta ratProbeColumn
!left:
    lda ratProbeColumn
    cmp #FIRST_SLOT_COLUMN
    beq !leftFound+
    sec
    sbc #1
    tay
    ldx ratSurfaceRow
    jsr isSolidAt
    bcc !leftFound+
    dec ratProbeColumn
    jmp !left-
!leftFound:
    ldx ratIndex
    lda ratProbeColumn
    jsr columnToRatX
    sta ratMinX,x
    lda ratFirstColumn,x
    sta ratProbeColumn
!right:
    lda ratProbeColumn
    cmp #RAT_LAST_COLUMN
    beq !rightFound+
    clc
    adc #1
    tay
    ldx ratSurfaceRow
    jsr isSolidAt
    bcc !rightFound+
    inc ratProbeColumn
    jmp !right-
!rightFound:
    ldx ratIndex
    lda ratProbeColumn
    jsr columnToRatX
    sta ratMaxX,x
    rts

columnToRatX:
    asl
    asl
    asl
    sec
    sbc #RAT_CENTRE - 4
    rts

updateRats:
    ldx #0
!rat:
    cpx ratCount
    beq !done+
    stx ratIndex
    jsr walkRat
    ldx ratIndex
    jsr placeRatSprite
    ldx ratIndex
    jsr pushPlayerAside
    ldx ratIndex
    inx
    jmp !rat-
!done:
    rts

walkRat:
    lda frameCounter
    and #1
    bne !done+
    lda ratX,x
    clc
    adc ratDirection,x
    sta ratX,x
    cmp ratMinX,x
    beq !turnRight+
    bcc !turnRight+
    cmp ratMaxX,x
    bcc !done+
    lda #RAT_HEADING_LEFT
    sta ratDirection,x
    rts
!turnRight:
    lda #RAT_HEADING_RIGHT
    sta ratDirection,x
!done:
    rts

placeRatSprite:
    lda ratX,x
    lsr
    lsr
    and #1
    clc
    adc #FRAME_RAT_RIGHT
    ldy ratDirection,x
    bpl !facingKnown+
    clc
    adc #FRAME_RAT_LEFT - FRAME_RAT_RIGHT
!facingKnown:
    clc
    adc #SPRITE_POINTER_BASE
    ldy ratSpriteNumber,x
    sta SPRITE_POINTERS,y
    lda ratRow,x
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
    adc #BUG_SPRITE_Y_SHIFT
!yKnown:
    sta ratSpriteY
    tya
    asl
    tay
    lda ratSpriteY
    sta $d001,y
    lda ratX,x
    clc
    adc #SPRITE_X_OFFSET
    sta $d000,y
    lda ratSpriteBits,x
    bcs !highX+
    eor #$ff
    and $d010
    sta $d010
    rts
!highX:
    ora $d010
    sta $d010
    rts

pushPlayerAside:
    lda playerDyingTimer
    bne !noPush+
    lda playerState
    cmp #STATE_WALK
    bne !noPush+
    lda #PLAYER_HEIGHT - 1
    jsr rowAtOffset
    cmp ratRow,x
    bne !noPush+
    lda ratX,x
    sta touchX
    jsr isPlayerNearX
    bcc !noPush+
    ldx ratIndex
    lda ratDirection,x
    sta ratPushDirection
    lda #RAT_PUSH_PIXELS
    sta pushPixelsLeft
!shove:
    lda ratPushDirection
    jsr tryMoveHorizontal
    bcs !shoveDone+
    dec pushPixelsLeft
    bne !shove-
!shoveDone:
    lda #PLAYER_HEIGHT
    jsr rowAtOffset
    tax
    lda #PLAYER_CENTRE
    jsr columnAtOffset
    tay
    jsr isSolidAt
    bcs !noPush+
    lda #RAT_SLIDE_OFF_LIMIT
    sta pushPixelsLeft
!slideOff:
    jsr isStandingOnFloor
    bcc !offTheEdge+
    lda ratPushDirection
    jsr tryMoveHorizontal
    bcs !offTheEdge+
    dec pushPixelsLeft
    bne !slideOff-
!offTheEdge:
    lda #0
    sta horizontalStep
    jmp startFall
!noPush:
    rts

ratSpriteNumber:
    .fill RAT_SLOTS, LAST_RAT_SPRITE - i
ratSpriteBits:
    .fill RAT_SLOTS, 1 << (LAST_RAT_SPRITE - i)

ratCount:
    .byte 0
ratRow:
    .fill RAT_SLOTS, 0
ratX:
    .fill RAT_SLOTS, 0
ratDirection:
    .fill RAT_SLOTS, 0
ratFirstColumn:
    .fill RAT_SLOTS, 0
ratMinX:
    .fill RAT_SLOTS, 0
ratMaxX:
    .fill RAT_SLOTS, 0
ratSpawnRow:
    .byte 0
ratSpawnColumn:
    .byte 0
ratSpawnDirection:
    .byte 0
ratIndex:
    .byte 0
ratSurfaceRow:
    .byte 0
ratProbeColumn:
    .byte 0
ratSpriteY:
    .byte 0
ratPushDirection:
    .byte 0
pushPixelsLeft:
    .byte 0
