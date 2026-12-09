.const FACING_RIGHT = 0
.const FACING_LEFT = 1

.const HEAD_ROWS = 12
.const BODY_ROWS = 8
.const PLAYER_HEIGHT = HEAD_ROWS + BODY_ROWS
.const BOX_LEFT = 4
.const BOX_MIDDLE = 12
.const BOX_RIGHT = 19
.const PLAYER_START_X = 3 * 8
.const PLAYER_START_Y = 48 * 8 - PLAYER_HEIGHT

.const WALK_ACCELERATION = 3
.const WALK_FRICTION = 2
.const WALK_MAX_SPEED = 22
.const GRAVITY = 4
.const MAX_FALL_SPEED = 64
.const JUMP_SPEED = 66
.const JUMP_CUT_SPEED = 20
.const DOUBLE_JUMP_SPEED = 58
.const AIR_JUMPS = 1
.const WALL_JUMP_SPEED = 60
.const WALL_KICK_SPEED = 22
.const WALL_KICK_FRAMES = 10
.const WALL_SLIDE_SPEED = 14
.const STEP_DISTANCE = 80

.const HEAD_LOWEST = 48
.const HEAD_HIGHEST = 32
.const HEAD_MAX_SPEED = 48
.const HEAD_STEP_PUSH = 10
.const HEAD_JUMP_PUSH = 22
.const HEAD_DOUBLE_JUMP_PUSH = 32
.const HEAD_WALL_JUMP_PUSH = 26
.const HEAD_BONK_PUSH = 28
.const HEAD_LANDING_BASE_PUSH = 6
.const HEAD_BREATH_PUSH = 5
.const BREATH_INTERVAL_MASK = %00111111
.const DYING_FRAMES = 60
.const DYING_BLINK_BIT = %00000100
.const HEAD_DEATH_PUSH = 40
.const HEAD_DOOR_PUSH = <(-12)

.macro ShiftRightSigned(times) {
    .for (var i = 0; i < times; i++) {
        cmp #$80
        ror
    }
}

initPlayer:
    lda #SPRITE_OUTLINE_COLOR
    sta $d025
    lda #SPRITE_SKIN_COLOR
    sta $d026
    lda #HAT_COLOR
    sta $d027
    lda #SHIRT_COLOR
    sta $d028
    lda #%11111111
    sta $d01c
    lda #PLAYER_SPRITE_BITS
    sta $d015
    sta playerSpriteBits

placePlayerAtStart:
    lda #<PLAYER_START_X
    sta playerXLow
    lda #>PLAYER_START_X
    sta playerXHigh
    lda #<PLAYER_START_Y
    sta playerYLow
    lda #>PLAYER_START_Y
    sta playerYHigh
    lda #0
    sta xFraction
    sta yFraction
    sta xVelocity
    sta yVelocity
    sta headOffset
    sta headVelocity
    sta walkPhase
    sta walkDistance
    sta breathTimer
    lda #FACING_RIGHT
    sta facing
    lda #BODY_STAND
    sta bodyFrame
    lda #0
    sta airJumpsLeft
    sta wallKickTimer
    sta dyingTimer
    lda #1
    sta onGround
    rts

updateLife:
    lda dyingTimer
    bne !dying+
    jsr updatePlayer
    jsr tryOpenDoor
    jsr collectItems
    jmp checkEnemyCollisions
!dying:
    dec dyingTimer
    beq !respawn+
    and #DYING_BLINK_BIT
    beq !hidden+
    lda #PLAYER_SPRITE_BITS
!hidden:
    sta playerSpriteBits
    jmp updateHeadSpring
!respawn:
    lda #PLAYER_SPRITE_BITS
    sta playerSpriteBits
    lda #BORDER_COLOR
    sta $d020
    jmp placePlayerAtStart

tryOpenDoor:
    lda keys
    beq !done+
    lda inputState
    and #INPUT_LEFT
    beq !checkRight+
    lda #BOX_LEFT - 1
    bne !probeDoor+
!checkRight:
    lda inputState
    and #INPUT_RIGHT
    beq !done+
    lda #BOX_RIGHT + 1
!probeDoor:
    jsr setProbeColumn
    ldx #2
!probe:
    lda bodyRowOffsets,x
    jsr setProbeRow
    jsr tileAt
    jsr isDoorChar
    bcs openDoor
    dex
    bpl !probe-
!done:
    rts

openDoor:
    ldy #0
!findTop:
    lda zpTile
    sec
    sbc #MAP_COLUMNS
    sta zpTile
    bcs !noBorrow+
    dec zpTile + 1
!noBorrow:
    lda (zpTile),y
    jsr isDoorChar
    bcs !findTop-
!removeDown:
    lda zpTile
    clc
    adc #MAP_COLUMNS
    sta zpTile
    bcc !noCarry+
    inc zpTile + 1
!noCarry:
    lda (zpTile),y
    jsr isDoorChar
    bcc !opened+
    lda #CH_EMPTY
    sta (zpTile),y
    beq !removeDown-
!opened:
    dec keys
    jsr printKeys
    lda #HEAD_DOOR_PUSH
    jsr pushHead
    jmp showHud

killPlayer:
#if CRACKED
    lda invincible
    beq !mortal+
    rts
!mortal:
#endif
    sed
    clc
    lda deathsLow
    adc #1
    sta deathsLow
    lda deathsHigh
    adc #0
    sta deathsHigh
    cld
    lda #DYING_FRAMES
    sta dyingTimer
    lda #0
    sta xVelocity
    sta yVelocity
    lda #DEATH_BORDER_COLOR
    sta $d020
    lda #HEAD_DEATH_PUSH
    jmp pushHead

updatePlayer:
    jsr updateWalkSpeed
    jsr moveHorizontally
    jsr updateJump
    jsr updateVertical
    jsr updateBodyFrame
    jmp updateHeadSpring

updateWalkSpeed:
    lda wallKickTimer
    beq !steer+
    dec wallKickTimer
    rts
!steer:
    lda inputState
    and #INPUT_LEFT
    beq !notLeft+
    lda #FACING_LEFT
    sta facing
    lda xVelocity
    sec
    sbc #WALK_ACCELERATION
    bpl !storeLeft+
    cmp #<(-WALK_MAX_SPEED)
    bcs !storeLeft+
    lda #<(-WALK_MAX_SPEED)
!storeLeft:
    sta xVelocity
    rts
!notLeft:
    lda inputState
    and #INPUT_RIGHT
    beq !applyFriction+
    lda #FACING_RIGHT
    sta facing
    lda xVelocity
    clc
    adc #WALK_ACCELERATION
    bmi !storeRight+
    cmp #WALK_MAX_SPEED + 1
    bcc !storeRight+
    lda #WALK_MAX_SPEED
!storeRight:
    sta xVelocity
    rts
!applyFriction:
    lda xVelocity
    beq !done+
    bmi !slowLeftward+
    sec
    sbc #WALK_FRICTION
    bpl !storeFriction+
    lda #0
    beq !storeFriction+
!slowLeftward:
    clc
    adc #WALK_FRICTION
    bmi !storeFriction+
    lda #0
!storeFriction:
    sta xVelocity
!done:
    rts

moveHorizontally:
    lda xFraction
    clc
    adc xVelocity
    tax
    and #$0f
    sta xFraction
    txa
    ShiftRightSigned(4)
    sta pixelSteps
    beq !done+
    bmi !stepLeft+
!stepRight:
    jsr isBlockedRight
    bcs stopHorizontally
    inc playerXLow
    bne !moved+
    inc playerXHigh
!moved:
    dec pixelSteps
    bne !stepRight-
    rts
!stepLeft:
    jsr isBlockedLeft
    bcs stopHorizontally
    lda playerXLow
    bne !noBorrow+
    dec playerXHigh
!noBorrow:
    dec playerXLow
    inc pixelSteps
    bne !stepLeft-
!done:
    rts

stopHorizontally:
    lda #0
    sta xVelocity
    sta xFraction
    rts

updateJump:
    lda onGround
    beq !airborne+
    lda #AIR_JUMPS
    sta airJumpsLeft
    lda #0
    sta wallKickTimer
    lda inputPressed
    and #JUMP_INPUTS
    beq !done+
    lda #<(-JUMP_SPEED)
    sta yVelocity
    lda #0
    sta onGround
    sta yFraction
    lda #HEAD_JUMP_PUSH
    jmp pushHead
!airborne:
    lda inputPressed
    and #JUMP_INPUTS
    beq !jumpCut+
    jsr isBlockedLeft
    bcc !checkRightWall+
    lda #WALL_KICK_SPEED
    ldx #FACING_RIGHT
    jmp wallJump
!checkRightWall:
    jsr isBlockedRight
    bcc !doubleJump+
    lda #<(-WALL_KICK_SPEED)
    ldx #FACING_LEFT
    jmp wallJump
!doubleJump:
    lda airJumpsLeft
    beq !jumpCut+
    dec airJumpsLeft
    lda #<(-DOUBLE_JUMP_SPEED)
    sta yVelocity
    lda #0
    sta yFraction
    lda #HEAD_DOUBLE_JUMP_PUSH
    jmp pushHead
!jumpCut:
    lda yVelocity
    bpl !done+
    lda inputState
    and #JUMP_INPUTS
    bne !done+
    lda yVelocity
    cmp #<(-JUMP_CUT_SPEED)
    bcs !done+
    lda #<(-JUMP_CUT_SPEED)
    sta yVelocity
!done:
    rts

wallJump:
    sta xVelocity
    stx facing
    lda #<(-WALL_JUMP_SPEED)
    sta yVelocity
    lda #0
    sta xFraction
    sta yFraction
    lda #WALL_KICK_FRAMES
    sta wallKickTimer
    lda #AIR_JUMPS
    sta airJumpsLeft
    lda #HEAD_WALL_JUMP_PUSH
    jmp pushHead

limitWallSlide:
    lda yVelocity
    bmi !done+
    cmp #WALL_SLIDE_SPEED + 1
    bcc !done+
    lda inputState
    and #INPUT_LEFT
    beq !checkRightWall+
    jsr isBlockedLeft
    bcs !slide+
    rts
!checkRightWall:
    lda inputState
    and #INPUT_RIGHT
    beq !done+
    jsr isBlockedRight
    bcc !done+
!slide:
    lda #WALL_SLIDE_SPEED
    sta yVelocity
!done:
    rts

updateVertical:
    lda onGround
    beq !fall+
    jsr isBlockedBelow
    bcs !standing+
    lda #0
    sta onGround
!fall:
    lda yVelocity
    clc
    adc #GRAVITY
    bmi !storeSpeed+
    cmp #MAX_FALL_SPEED + 1
    bcc !storeSpeed+
    lda #MAX_FALL_SPEED
!storeSpeed:
    sta yVelocity
    jsr limitWallSlide
    jmp moveVertically
!standing:
    rts

moveVertically:
    lda yFraction
    clc
    adc yVelocity
    tax
    and #$0f
    sta yFraction
    txa
    ShiftRightSigned(4)
    sta pixelSteps
    beq !done+
    bmi !stepUp+
!stepDown:
    jsr isBlockedBelow
    bcs land
    inc playerYLow
    bne !moved+
    inc playerYHigh
!moved:
    dec pixelSteps
    bne !stepDown-
    rts
!stepUp:
    jsr isBlockedAbove
    bcs bonkHead
    lda playerYLow
    bne !noBorrow+
    dec playerYHigh
!noBorrow:
    dec playerYLow
    inc pixelSteps
    bne !stepUp-
!done:
    rts

land:
    lda yVelocity
    lsr
    clc
    adc #HEAD_LANDING_BASE_PUSH
    pha
    lda #0
    sta yVelocity
    sta yFraction
    lda #1
    sta onGround
    pla
    jmp pushHead

bonkHead:
    lda #0
    sta yVelocity
    sta yFraction
    lda #HEAD_BONK_PUSH
    jmp pushHead

isBlockedRight:
    lda #BOX_RIGHT + 1
    jmp isColumnBlocked
isBlockedLeft:
    lda #BOX_LEFT - 1
isColumnBlocked:
    jsr setProbeColumn
    ldx #2
!probe:
    lda bodyRowOffsets,x
    jsr setProbeRow
    jsr isSolidAt
    bcs !blocked+
    dex
    bpl !probe-
    clc
!blocked:
    rts

isBlockedBelow:
    lda #PLAYER_HEIGHT
    jsr setProbeRow
    jmp isRowBlocked
isBlockedAbove:
    lda playerYLow
    sec
    sbc #1
    sta probeYLow
    lda playerYHigh
    sbc #0
    sta probeYHigh
isRowBlocked:
    ldx #2
!probe:
    lda footColumnOffsets,x
    jsr setProbeColumn
    jsr isSolidAt
    bcs !blocked+
    dex
    bpl !probe-
    clc
!blocked:
    rts

setProbeRow:
    clc
    adc playerYLow
    sta probeYLow
    lda playerYHigh
    adc #0
    sta probeYHigh
    rts

setProbeColumn:
    clc
    adc playerXLow
    sta probeXLow
    lda playerXHigh
    adc #0
    sta probeXHigh
    rts

updateBodyFrame:
    lda onGround
    bne !grounded+
    lda #BODY_JUMP
    sta bodyFrame
    rts
!grounded:
    lda xVelocity
    bne !walking+
    sta walkDistance
    lda #BODY_STAND
    sta bodyFrame
    inc breathTimer
    lda breathTimer
    and #BREATH_INTERVAL_MASK
    bne !done+
    lda #HEAD_BREATH_PUSH
    jmp pushHead
!walking:
    bpl !speedKnown+
    eor #$ff
    clc
    adc #1
!speedKnown:
    clc
    adc walkDistance
    sta walkDistance
    cmp #STEP_DISTANCE
    bcc !showStep+
    sbc #STEP_DISTANCE
    sta walkDistance
    inc walkPhase
    lda #HEAD_STEP_PUSH
    jsr pushHead
!showStep:
    lda walkPhase
    and #1
    tax
    lda walkFrames,x
    sta bodyFrame
!done:
    rts

updateHeadSpring:
    lda headOffset
    ShiftRightSigned(2)
    sta springPull
    lda headVelocity
    sec
    sbc springPull
    sta headVelocity
    ShiftRightSigned(3)
    sta springPull
    lda headVelocity
    sec
    sbc springPull
    sta headVelocity
    clc
    adc headOffset
    bmi !raised+
    cmp #HEAD_LOWEST + 1
    bcc !store+
    lda #HEAD_LOWEST
    bne !store+
!raised:
    cmp #<(-HEAD_HIGHEST)
    bcs !store+
    lda #<(-HEAD_HIGHEST)
!store:
    sta headOffset
    rts

pushHead:
    clc
    adc headVelocity
    bmi !upward+
    cmp #HEAD_MAX_SPEED + 1
    bcc !store+
    lda #HEAD_MAX_SPEED
    bne !store+
!upward:
    cmp #<(-HEAD_MAX_SPEED)
    bcs !store+
    lda #<(-HEAD_MAX_SPEED)
!store:
    sta headVelocity
    rts

placePlayerSprites:
    lda playerXLow
    sec
    sbc cameraXLow
    tax
    lda playerXHigh
    sbc cameraXHigh
    tay
    txa
    clc
    adc #SPRITE_X_OFFSET
    sta $d000
    sta $d002
    tya
    adc #0
    beq !lowX+
    lda $d010
    ora #%00000011
    bne !storeHighX+
!lowX:
    lda $d010
    and #%11111100
!storeHighX:
    sta $d010
    lda playerYLow
    sec
    sbc cameraY
    sta spriteTop
    lda headOffset
    ShiftRightSigned(4)
    clc
    adc spriteTop
    clc
    adc #SPRITE_Y_OFFSET
    sta $d001
    lda spriteTop
    clc
    adc #SPRITE_Y_OFFSET + HEAD_ROWS
    sta $d003
    lda facing
    clc
    adc #SPRITE_POINTER_BASE + FRAME_HEAD_RIGHT
    sta SCREEN_A + SPRITE_POINTER_OFFSET
    sta SCREEN_B + SPRITE_POINTER_OFFSET
    lda facing
    asl
    asl
    clc
    adc bodyFrame
    adc #SPRITE_POINTER_BASE + FRAME_BODY_RIGHT
    sta SCREEN_A + SPRITE_POINTER_OFFSET + 1
    sta SCREEN_B + SPRITE_POINTER_OFFSET + 1
    rts

bodyRowOffsets:
    .byte 0, PLAYER_HEIGHT / 2, PLAYER_HEIGHT - 1
footColumnOffsets:
    .byte BOX_LEFT, BOX_MIDDLE, BOX_RIGHT
walkFrames:
    .byte BODY_STRIDE, BODY_PASS

playerXLow:
    .byte 0
playerXHigh:
    .byte 0
playerYLow:
    .byte 0
playerYHigh:
    .byte 0
xFraction:
    .byte 0
yFraction:
    .byte 0
xVelocity:
    .byte 0
yVelocity:
    .byte 0
onGround:
    .byte 0
facing:
    .byte 0
bodyFrame:
    .byte 0
walkPhase:
    .byte 0
walkDistance:
    .byte 0
breathTimer:
    .byte 0
headOffset:
    .byte 0
headVelocity:
    .byte 0
airJumpsLeft:
    .byte 0
wallKickTimer:
    .byte 0
dyingTimer:
    .byte 0
#if CRACKED
invincible:
    .byte 0
#endif
deathsLow:
    .byte 0
deathsHigh:
    .byte 0
springPull:
    .byte 0
pixelSteps:
    .byte 0
spriteTop:
    .byte 0
