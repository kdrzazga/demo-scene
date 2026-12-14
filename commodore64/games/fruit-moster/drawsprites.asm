setupSprites:
    lda #$ff
    sta $d01c
    lda #0
    sta $d015
    sta $d010
    sta $d017
    sta $d01d
    sta $d01b
    lda #BLACK
    sta $d025
    lda #YELLOW
    sta $d026
    lda #GREEN
    sta $d027
    rts

hideSprites:
    lda #0
    sta $d015
    rts

drawSprites:
    lda #0
    sta spriteHighBits
    sta spritesEnabled
    jsr drawMonster
    ldx #ENEMY_SLOTS - 1
!enemy:
    ldy enemyKind,x
    beq !next+
    jsr drawEnemy
!next:
    dex
    bpl !enemy-
showSprites:
    lda spriteHighBits
    sta $d010
    lda spritesEnabled
    sta $d015
    rts

drawMonster:
    jsr chooseMonsterFrame
    ldy facesLeft
    clc
    adc monsterFrames,y
    sta SPRITE_POINTERS
    lda monsterY
    sta $d001
    lda monsterXFraction
    asl
    lda monsterX
    ldx #0
    jsr placeSprite
    lda protectedTimer
    ora isDying
    beq !visible+
    lda frameCounter
    and #%00000100
    beq !visible+
    lda spritesEnabled
    and #%11111110
    sta spritesEnabled
!visible:
    rts

chooseMonsterFrame:
    lda #FRAME_LEAPING
    ldx isOnGround
    beq !chosen+
    lda #FRAME_EATING
    ldx eatingTimer
    bne !chosen+
    lda walkTimer
    beq !chosen+
    lsr
    lsr
    and #walkCycleEnd - walkCycle - 1
    tax
    lda walkCycle,x
!chosen:
    rts

drawEnemy:
    stx enemySlot
    lda enemyColors,y
    sta $d027 + FIRST_ENEMY_SPRITE,x
    lda frameCounter
    lsr
    lsr
    lsr
    and #1
    clc
    adc enemyFramesForward,y
    sta SPRITE_POINTERS + FIRST_ENEMY_SPRITE,x
    lda enemyGoesBack,x
    beq !facingChosen+
    lda SPRITE_POINTERS + FIRST_ENEMY_SPRITE,x
    clc
    adc enemyFramesBackStep,y
    sta SPRITE_POINTERS + FIRST_ENEMY_SPRITE,x
!facingChosen:
    txa
    asl
    tay
    lda enemyY,x
    sta $d001 + FIRST_ENEMY_SPRITE * 2,y
    ldy enemyKind,x
    lda enemyMoves,y
    cmp #MOVES_CLIMBING
    lda #0
    bcs !wholeStep+
    lda enemyFraction,x
!wholeStep:
    asl
    lda enemyX,x
    inx
    jsr placeSprite
    ldx enemySlot
    rts

placeSprite:
    ldy #0
    rol
    bcc !leftHalf+
    iny
!leftHalf:
    clc
    adc #SPRITE_SCREEN_LEFT
    bcc !noCarry+
    iny
!noCarry:
    sty spriteIsFarRight
    ldy spriteRegisters,x
    sta $d000,y
    lda spriteBits,x
    ora spritesEnabled
    sta spritesEnabled
    lda spriteIsFarRight
    beq !done+
    lda spriteBits,x
    ora spriteHighBits
    sta spriteHighBits
!done:
    rts

monsterFrames:
    .byte SPRITE_MONSTER_RIGHT, SPRITE_MONSTER_LEFT
walkCycle:
    .byte FRAME_STRIDE, FRAME_PASSING, FRAME_STANDING, FRAME_PASSING
walkCycleEnd:
enemyColors:
    .byte BLACK, RED, WHITE, LIGHT_RED
    .byte WHITE, WHITE, CYAN, ORANGE, LIGHT_GRAY, WHITE, ORANGE, LIGHT_GREEN
enemyFramesForward:
    .byte 0, SPRITE_BEETLE_RIGHT, SPRITE_BEE_RIGHT, SPRITE_RAT_RIGHT
    .byte SPRITE_PENGUIN_RIGHT, SPRITE_OWL, SPRITE_SAUCER, SPRITE_ALIEN, SPRITE_SATELLITE
    .byte SPRITE_MUMMY_RIGHT, SPRITE_PHARAOH_RIGHT, SPRITE_SNAKE_RIGHT
enemyFramesBackStep:
    .byte 0, SPRITE_BEETLE_LEFT - SPRITE_BEETLE_RIGHT, SPRITE_BEE_LEFT - SPRITE_BEE_RIGHT, SPRITE_RAT_LEFT - SPRITE_RAT_RIGHT
    .byte SPRITE_PENGUIN_LEFT - SPRITE_PENGUIN_RIGHT, 0, 0, 0, 0
    .byte SPRITE_MUMMY_LEFT - SPRITE_MUMMY_RIGHT, SPRITE_PHARAOH_LEFT - SPRITE_PHARAOH_RIGHT, SPRITE_SNAKE_LEFT - SPRITE_SNAKE_RIGHT
spriteRegisters:
    .fill 8, i * 2
spriteBits:
    .fill 8, 1 << i
spriteHighBits:
    .byte 0
spritesEnabled:
    .byte 0
spriteIsFarRight:
    .byte 0
enemySlot:
    .byte 0
