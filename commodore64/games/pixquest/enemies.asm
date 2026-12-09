.const ENEMY_SLOTS = 6
.const FIRST_ENEMY_SPRITE = 2
.const NO_ENEMY = $ff
.const FARTHEST = $ff

.const STATE_IDLE = 0
.const STATE_SHAKING = 1
.const STATE_FALLING = 2
.const STATE_GONE = 3

.const TRIGGER_HALF_WIDTH = 3
.const TRIGGER_DEPTH = 14
.const SHAKE_FRAMES = 16
.const SHAKE_BIT = %00000010
.const SPIKE_FALL_GRAVITY = 5
.const SPIKE_MAX_FALL_SPEED = 72
.const SPIKE_TIP_X = 12
.const SPIKE_CENTER_Y = 7

.const HIT_REACH_X = 13
.const HIT_REACH_BELOW = 13
.const HIT_REACH_ABOVE = 18

.const SPRITE_RIGHT_LIMIT = 344

resetEnemies:
    ldx #ENEMY_COUNT - 1
!reset:
    lda enemyStartYLow,x
    sta enemyYLow,x
    lda enemyStartYHigh,x
    sta enemyYHigh,x
    lda enemyStartRow,x
    sta enemyRow,x
    lda #STATE_IDLE
    sta enemyState,x
    lda #0
    sta enemyYFraction,x
    sta enemyYSpeed,x
    sta enemyTimer,x
    dex
    bpl !reset-
    ldx #ENEMY_SLOTS - 1
    lda #NO_ENEMY
!clearSlot:
    sta slotEnemy,x
    dex
    bpl !clearSlot-
    rts

findPlayerCell:
    lda playerXLow
    clc
    adc #BOX_MIDDLE
    sta zpShift
    lda playerXHigh
    adc #0
    lsr
    ror zpShift
    lsr
    ror zpShift
    lsr
    ror zpShift
    lda zpShift
    sta playerColumn
    lda playerYLow
    clc
    adc #PLAYER_HEIGHT / 2
    sta zpShift
    lda playerYHigh
    adc #0
    lsr
    ror zpShift
    lsr
    ror zpShift
    lsr
    ror zpShift
    lda zpShift
    sta playerRow
    rts

updateEnemies:
    ldx #ENEMY_COUNT - 1
!enemy:
    lda enemyState,x
    beq !idle+
    cmp #STATE_SHAKING
    beq !shaking+
    cmp #STATE_FALLING
    bne !next+
    jsr fallSpike
    jmp !next+
!shaking:
    dec enemyTimer,x
    bne !next+
    lda #STATE_FALLING
    sta enemyState,x
    jmp !next+
!idle:
    lda enemyKind,x
    bne !next+
    lda enemyCenterColumn,x
    sec
    sbc playerColumn
    bcs !right+
    eor #$ff
    adc #1
!right:
    cmp #TRIGGER_HALF_WIDTH + 1
    bcs !next+
    lda playerRow
    sec
    sbc enemyRow,x
    beq !next+
    cmp #TRIGGER_DEPTH + 1
    bcs !next+
    lda #STATE_SHAKING
    sta enemyState,x
    lda #SHAKE_FRAMES
    sta enemyTimer,x
!next:
    dex
    bpl !enemy-
    rts

fallSpike:
    lda enemyYSpeed,x
    clc
    adc #SPIKE_FALL_GRAVITY
    cmp #SPIKE_MAX_FALL_SPEED + 1
    bcc !storeSpeed+
    lda #SPIKE_MAX_FALL_SPEED
!storeSpeed:
    sta enemyYSpeed,x
    clc
    adc enemyYFraction,x
    pha
    and #$0f
    sta enemyYFraction,x
    pla
    lsr
    lsr
    lsr
    lsr
    clc
    adc enemyYLow,x
    sta enemyYLow,x
    bcc !noCarry+
    inc enemyYHigh,x
!noCarry:
    lda enemyYLow,x
    clc
    adc #SPIKE_CENTER_Y
    sta zpShift
    lda enemyYHigh,x
    adc #0
    lsr
    ror zpShift
    lsr
    ror zpShift
    lsr
    ror zpShift
    lda zpShift
    sta enemyRow,x
    lda enemyStartXLow,x
    clc
    adc #SPIKE_TIP_X
    sta probeXLow
    lda enemyStartXHigh,x
    adc #0
    sta probeXHigh
    lda enemyYLow,x
    clc
    adc #SPIKE_HEIGHT
    sta probeYLow
    lda enemyYHigh,x
    adc #0
    sta probeYHigh
    jsr isSolidAt
    bcc !stillFalling+
    lda #STATE_GONE
    sta enemyState,x
!stillFalling:
    rts

selectClosestEnemies:
    ldx #ENEMY_SLOTS - 1
!clear:
    lda #NO_ENEMY
    sta slotEnemy,x
    lda #FARTHEST
    sta slotDistance,x
    dex
    bpl !clear-
    ldx #ENEMY_COUNT - 1
!enemy:
    lda enemyState,x
    cmp #STATE_GONE
    beq !next+
    lda enemyCenterColumn,x
    sec
    sbc playerColumn
    bcs !columnDistanceKnown+
    eor #$ff
    adc #1
!columnDistanceKnown:
    sta distance
    lda enemyRow,x
    sec
    sbc playerRow
    bcs !rowDistanceKnown+
    eor #$ff
    adc #1
!rowDistanceKnown:
    clc
    adc distance
    bcc !sumFits+
    lda #FARTHEST - 1
!sumFits:
    sta distance
    cmp slotDistance + ENEMY_SLOTS - 1
    bcs !next+
    ldy #ENEMY_SLOTS - 1
!shift:
    lda slotDistance - 1,y
    cmp distance
    bcc !place+
    beq !place+
    sta slotDistance,y
    lda slotEnemy - 1,y
    sta slotEnemy,y
    dey
    bne !shift-
!place:
    lda distance
    sta slotDistance,y
    txa
    sta slotEnemy,y
!next:
    dex
    bpl !enemy-
    rts

checkEnemyCollisions:
    ldy #ENEMY_SLOTS - 1
!slot:
    ldx slotEnemy,y
    bmi !next+
    lda playerXLow
    sec
    sbc enemyStartXLow,x
    sta distance
    lda playerXHigh
    sbc enemyStartXHigh,x
    beq !rightOfSpike+
    cmp #$ff
    bne !next+
    lda distance
    cmp #<(-HIT_REACH_X)
    bcc !next+
    bcs !checkHeight+
!rightOfSpike:
    lda distance
    cmp #HIT_REACH_X + 1
    bcs !next+
!checkHeight:
    lda playerYLow
    sec
    sbc enemyYLow,x
    sta distance
    lda playerYHigh
    sbc enemyYHigh,x
    beq !belowTop+
    cmp #$ff
    bne !next+
    lda distance
    cmp #<(-HIT_REACH_ABOVE)
    bcc !next+
    jmp killPlayer
!belowTop:
    lda distance
    cmp #HIT_REACH_BELOW + 1
    bcs !next+
    jmp killPlayer
!next:
    dey
    bpl !slot-
    rts

placeEnemySprites:
    lda #0
    sta enemySpriteBits
    sta enemyHighXBits
    ldy #ENEMY_SLOTS - 1
!slot:
    sty slotIndex
    tya
    asl
    sta registerIndex
    ldx slotEnemy,y
    bpl *+5
    jmp !next+
    lda enemyState,x
    cmp #STATE_SHAKING
    beq !shaking+
    lda #0
    beq !shakeKnown+
!shaking:
    lda enemyTimer,x
    and #SHAKE_BIT
!shakeKnown:
    clc
    adc enemyStartXLow,x
    sta spriteXLow
    lda enemyStartXHigh,x
    adc #0
    sta spriteXHigh
    lda spriteXLow
    sec
    sbc cameraXLow
    sta spriteXLow
    lda spriteXHigh
    sbc cameraXHigh
    sta spriteXHigh
    lda spriteXLow
    clc
    adc #SPRITE_X_OFFSET
    sta spriteXLow
    lda spriteXHigh
    adc #0
    sta spriteXHigh
    bpl *+5
    jmp !next+
    cmp #>SPRITE_RIGHT_LIMIT
    bcc !xVisible+
    beq *+5
    jmp !next+
    lda spriteXLow
    cmp #<SPRITE_RIGHT_LIMIT
    bcc *+5
    jmp !next+
!xVisible:
    lda enemyYLow,x
    sec
    sbc cameraY
    sta spriteY
    lda enemyYHigh,x
    sbc #0
    sta spriteYHigh
    lda spriteY
    clc
    adc #SPRITE_Y_OFFSET
    sta spriteY
    lda spriteYHigh
    adc #0
    beq *+5
    jmp !next+
    lda spriteY
    ldy registerIndex
    sta $d005,y
    lda spriteXLow
    sta $d004,y
    ldy slotIndex
    lda enemyKind,x
    clc
    adc #SPRITE_POINTER_BASE + FRAME_STALACTITE
    sta SCREEN_A + SPRITE_POINTER_OFFSET + FIRST_ENEMY_SPRITE,y
    sta SCREEN_B + SPRITE_POINTER_OFFSET + FIRST_ENEMY_SPRITE,y
    lda enemyKind,x
    tax
    lda kindColor,x
    sta $d029,y
    lda slotBit,y
    ora enemySpriteBits
    sta enemySpriteBits
    lda spriteXHigh
    bne *+5
    jmp !next+
    lda slotBit,y
    ora enemyHighXBits
    sta enemyHighXBits
!next:
    ldy slotIndex
    dey
    bmi !allPlaced+
    jmp !slot-
!allPlaced:
    lda $d010
    and #PLAYER_SPRITE_BITS
    ora enemyHighXBits
    sta $d010
    lda enemySpriteBits
    ora playerSpriteBits
    sta $d015
    rts

slotBit:
    .fill ENEMY_SLOTS, 1 << (FIRST_ENEMY_SPRITE + i)
kindColor:
    .byte STALACTITE_COLOR, STALAGMITE_COLOR

playerColumn:
    .byte 0
playerRow:
    .byte 0
distance:
    .byte 0
slotIndex:
    .byte 0
registerIndex:
    .byte 0
spriteXLow:
    .byte 0
spriteXHigh:
    .byte 0
spriteY:
    .byte 0
spriteYHigh:
    .byte 0
enemySpriteBits:
    .byte 0
enemyHighXBits:
    .byte 0
playerSpriteBits:
    .byte PLAYER_SPRITE_BITS
slotEnemy:
    .fill ENEMY_SLOTS, NO_ENEMY
slotDistance:
    .fill ENEMY_SLOTS, FARTHEST

enemyYLow:
    .fill ENEMY_COUNT, 0
enemyYHigh:
    .fill ENEMY_COUNT, 0
enemyYFraction:
    .fill ENEMY_COUNT, 0
enemyYSpeed:
    .fill ENEMY_COUNT, 0
enemyState:
    .fill ENEMY_COUNT, 0
enemyTimer:
    .fill ENEMY_COUNT, 0
enemyRow:
    .fill ENEMY_COUNT, 0
