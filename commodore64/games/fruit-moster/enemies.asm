updateEnemies:
    ldx #ENEMY_SLOTS - 1
!enemy:
    lda enemyKind,x
    beq !next+
    jsr moveEnemy
    jsr locateEnemy
!next:
    dex
    bpl !enemy-
    rts

moveEnemy:
    lda enemyGoesBack,x
    bne !back+
    lda enemyFraction,x
    clc
    adc enemySpeed,x
    sta enemyFraction,x
    lda enemyPosition,x
    adc #0
    sta enemyPosition,x
    cmp enemyLast,x
    bcc !done+
    lda enemyLast,x
    sta enemyPosition,x
    lda #1
    sta enemyGoesBack,x
!done:
    rts
!back:
    lda enemyFraction,x
    sec
    sbc enemySpeed,x
    sta enemyFraction,x
    lda enemyPosition,x
    sbc #0
    bcc !turn+
    sta enemyPosition,x
    cmp enemyFirst,x
    beq !turn+
    bcs !done-
!turn:
    lda enemyFirst,x
    sta enemyPosition,x
    lda #0
    sta enemyGoesBack,x
    sta enemyFraction,x
    rts

locateEnemy:
    ldy enemyKind,x
    lda enemyMoves,y
    cmp #MOVES_CLIMBING
    beq !climbing+
    cmp #MOVES_FLYING
    beq !flying+
    lda enemyHeight,x
    jmp !sideways+
!flying:
    lda frameCounter
    lsr
    lsr
    and #beeSwayEnd - beeSway - 1
    tay
    lda enemyHeight,x
    clc
    adc beeSway,y
!sideways:
    sta enemyY,x
    lda enemyPosition,x
    sta enemyX,x
    rts
!climbing:
    lda enemyHeight,x
    sta enemyX,x
    lda enemyPosition,x
    sta enemyY,x
    rts

checkEnemies:
    lda protectedTimer
    beq !vulnerable+
    dec protectedTimer
    rts
!vulnerable:
#if CRACKED
    lda invincibility
    bne !safe+
#endif
    lda isDying
    bne !safe+
    ldx #ENEMY_SLOTS - 1
!enemy:
    ldy enemyKind,x
    beq !next+
    lda enemyX,x
    sec
    sbc monsterX
    bcs !distance+
    eor #$ff
    adc #1
!distance:
    cmp #TOUCH_WIDTH
    bcs !next+
    lda enemyY,x
    sec
    sbc monsterY
    bcc !enemyIsHigher+
    cmp touchBelow,y
    bcs !next+
    jmp hurtMonster
!enemyIsHigher:
    eor #$ff
    adc #1
    cmp #TOUCH_ABOVE
    bcs !next+
    jmp hurtMonster
!next:
    dex
    bpl !enemy-
!safe:
    rts

touchBelow:
    .byte 0, 9, 14, 9, 14, 14, 13, 12, 13, 16, 17, 14
enemyMoves:
    .byte MOVES_WALKING, MOVES_WALKING, MOVES_FLYING, MOVES_WALKING
    .byte MOVES_WALKING, MOVES_FLYING, MOVES_FLYING, MOVES_WALKING, MOVES_CLIMBING
    .byte MOVES_WALKING, MOVES_FLYING, MOVES_WALKING
beeSway:
    .byte 0, 1, 2, 3, 3, 3, 2, 1, 0, -1, -2, -3, -3, -3, -2, -1
beeSwayEnd:

enemyX:
    .fill ENEMY_SLOTS, 0
enemyY:
    .fill ENEMY_SLOTS, 0
enemyFraction:
    .fill ENEMY_SLOTS, 0
enemyGoesBack:
    .fill ENEMY_SLOTS, 0
enemySetup:
enemyKind:
    .fill ENEMY_SLOTS, 0
enemyPosition:
    .fill ENEMY_SLOTS, 0
enemyHeight:
    .fill ENEMY_SLOTS, 0
enemyFirst:
    .fill ENEMY_SLOTS, 0
enemyLast:
    .fill ENEMY_SLOTS, 0
enemySpeed:
    .fill ENEMY_SLOTS, 0
enemySetupEnd:
