.const STATE_WALK = 0
.const STATE_CLIMB = 1
.const STATE_JUMP = 2
.const STATE_FALL = 3

.const FACING_RIGHT = 0
.const FACING_LEFT = 1

.const PLAYER_HEIGHT = 21
.const PLAYER_CENTRE = 12
.const PLAYER_BODY_LEFT = 4
.const PLAYER_BODY_RIGHT = 19
.const PLAYER_MAX_X = 320 - 24
.const PLAYER_START_X = 60
.const POSE_FRAMES = 20
.const PLAYER_DYING_FRAMES = 80
.const PLAYER_SAFE_FRAMES = 100
.const TOUCH_DISTANCE = 12
.const SLOW_FALL_FRAMES = 10
.const AIRBORNE_EXTRA_PIXEL_FRACTION = 85
.const LEDGE_TOLERANCE = 35
.const SLAB_HEIGHT = 4 * 8
.const HEAD_OVERLAP_TOLERANCE = floor(SLAB_HEIGHT / 4)
.const JUMP_END = $ff

.var footCheckOffsets = List().add(PLAYER_BODY_LEFT, PLAYER_CENTRE, PLAYER_BODY_RIGHT).lock()
.var bodyCheckOffsets = List().add(HEAD_OVERLAP_TOLERANCE, 10, PLAYER_HEIGHT - 1).lock()

.const LEFT_LADDER_X = COLUMN_LEFT_LADDER * 8 + 8 - PLAYER_CENTRE
.const RIGHT_LADDER_X = COLUMN_RIGHT_LADDER * 8 + 8 - PLAYER_CENTRE

initPlayer:
    lda #<PLAYER_START_X
    sta playerXLow
    lda #>PLAYER_START_X
    sta playerXHigh
    lda groundRow
    sta playerYLow
    lda #0
    sta playerYHigh
    asl playerYLow
    rol playerYHigh
    asl playerYLow
    rol playerYHigh
    asl playerYLow
    rol playerYHigh
    lda playerYLow
    sec
    sbc #PLAYER_HEIGHT
    sta playerYLow
    lda playerYHigh
    sbc #0
    sta playerYHigh
    lda #STATE_WALK
    sta playerState
    lda #FACING_RIGHT
    sta playerFacing
    lda #0
    sta horizontalStep
    sta walkDistance
    sta poseTimer
    sta playerDyingTimer
    lda #PLAYER_SAFE_FRAMES
    sta playerSafeTimer
    lda #PLAYER_SKIN_COLOR
    sta $d025
    lda #PLAYER_DETAIL_COLOR
    sta $d026
    lda #PLAYER_SPRITE_COLOR
    sta $d027
    lda $d01c
    ora #%00000001
    sta $d01c
    lda $d015
    ora #%00000001
    sta $d015
    jmp placePlayerSprite

updatePlayer:
    lda playerDyingTimer
    beq !alive+
    dec playerDyingTimer
    beq !dead+
    lda playerDyingTimer
    and #%00000100
    beq !normalColor+
    lda #WHITE
    sta $d027
    rts
!normalColor:
    lda #PLAYER_SPRITE_COLOR
    sta $d027
    rts
!dead:
    jmp loseLife
!alive:
    lda playerSafeTimer
    beq !notSafe+
    dec playerSafeTimer
!notSafe:
    lda poseTimer
    beq !noPose+
    dec poseTimer
!noPose:
    lda playerState
    cmp #STATE_WALK
    bne !notWalk+
    jsr updateWalk
    jmp placePlayerSprite
!notWalk:
    cmp #STATE_CLIMB
    bne !notClimb+
    jsr updateClimb
    jmp placePlayerSprite
!notClimb:
    cmp #STATE_JUMP
    bne !notJump+
    jsr updateJump
    jmp placePlayerSprite
!notJump:
    jsr updateFall
    jmp placePlayerSprite

updateWalk:
    lda poseTimer
    beq !notPosing+
    lda #0
    sta walkDistance
    rts
!notPosing:
    lda inputState
    and #INPUT_FIRE
    bne !notDown+
    lda inputState
    and #INPUT_UP
    beq !notUp+
    jsr findLadder
    bcc !jumpOnTheSpot+
    jmp startClimb
!jumpOnTheSpot:
    jsr horizontalFromInput
    sta horizontalStep
    jmp startJump
!notUp:
    lda inputState
    and #INPUT_DOWN
    beq !notDown+
    jsr findLadder
    bcc !notDown+
    jmp startClimb
!notDown:
    jsr horizontalFromInput
    beq !idle+
    jsr tryMoveHorizontal
    bcs !checkFloor+
    inc walkDistance
    jmp !checkFloor+
!idle:
    lda #0
    sta walkDistance
!checkFloor:
    jsr isStandingOnFloor
    bcs !standing+
    lda #0
    sta horizontalStep
    jmp startFall
!standing:
    rts

updateClimb:
    lda inputState
    and #INPUT_UP
    beq !notUp+
    jsr isPlayerAtTop
    beq !horizontal+
    jsr movePlayerUp
    jmp !horizontal+
!notUp:
    lda inputState
    and #INPUT_DOWN
    beq !horizontal+
    jsr isStandingOnFloor
    bcs !horizontal+
    jsr movePlayerDown
!horizontal:
    jsr horizontalFromInput
    beq !stayOnLadder+
    sta horizontalStep
    jsr isStandingOnFloor
    bcc !leapOff+
    lda #STATE_WALK
    sta playerState
    lda horizontalStep
    jmp tryMoveHorizontal
!leapOff:
    jmp startJump
!stayOnLadder:
    rts

updateJump:
    jsr moveAirborneHorizontally
    bcs !done+
    ldx jumpStep
    lda jumpRisePixels,x
    cmp #JUMP_END
    bne !rise+
    jmp startFall
!rise:
    inc jumpStep
    sta pixelsToMove
    cmp #0
    beq !done+
!pixel:
    jsr isPlayerAtTop
    beq !bumpedHead+
    lda #HEAD_OVERLAP_TOLERANCE - 1
    jsr rowAtOffset
    tax
    lda #PLAYER_CENTRE
    jsr columnAtOffset
    tay
    jsr isSolidAt
    bcs !bumpedHead+
    jsr movePlayerUp
    dec pixelsToMove
    bne !pixel-
!done:
    rts
!bumpedHead:
    jmp startFall

updateFall:
    jsr moveAirborneHorizontally
    bcs !done+
    lda inputState
    and #INPUT_UP | INPUT_DOWN
    beq !keepFalling+
    jsr findLadder
    bcc !keepFalling+
    jmp startClimb
!keepFalling:
    lda #1
    ldx fallFrames
    cpx #SLOW_FALL_FRAMES
    bcc !speedChosen+
    lda #2
    jmp !fall+
!speedChosen:
    inc fallFrames
!fall:
    sta pixelsToMove
!pixel:
    jsr isStandingOnFloor
    bcs !landed+
    jsr movePlayerDown
    dec pixelsToMove
    bne !pixel-
!done:
    rts
!landed:
    lda #STATE_WALK
    sta playerState
    lda #0
    sta horizontalStep
    sta walkDistance
    rts

isPlayerTouching:
    lda playerDyingTimer
    bne !apart+
    lda #PLAYER_HAND_OFFSET
    jsr rowAtOffset
    cmp touchRow
    bne !apart+
    lda #TOUCH_DISTANCE
    sta touchDistance

isPlayerNearX:
    lda playerXHigh
    bne !playerBeyond255+
    lda playerXLow
    sec
    sbc touchX
    bcs !distanceKnown+
    eor #$ff
    adc #1
!distanceKnown:
    cmp touchDistance
    bcs !apart+
    sec
    rts
!playerBeyond255:
    lda #0
    sec
    sbc touchDistance
    clc
    adc playerXLow
    bcs !apart+
    cmp touchX
    bcs !apart+
    sec
    rts
!apart:
    clc
    rts

killPlayer:
    lda #SOUND_DEATH
    jsr playEffect
    lda #PLAYER_DYING_FRAMES
    sta playerDyingTimer
    rts

startPose:
    sta playerPose
    lda #POSE_FRAMES
    sta poseTimer
    rts

startClimb:
    lda targetLadderXLow
    sta playerXLow
    lda targetLadderXHigh
    sta playerXHigh
    lda #STATE_CLIMB
    sta playerState
    lda #0
    sta horizontalStep
    rts

startJump:
    lda #STATE_JUMP
    sta playerState
    lda #0
    sta jumpStep
    lda horizontalStep
    beq !keepFacing+
    bmi !faceLeft+
    lda #FACING_RIGHT
    sta playerFacing
    rts
!faceLeft:
    lda #FACING_LEFT
    sta playerFacing
!keepFacing:
    rts

startFall:
    lda #STATE_FALL
    sta playerState
    lda #0
    sta fallFrames
    rts

moveAirborneHorizontally:
    lda airborneFraction
    clc
    adc #AIRBORNE_EXTRA_PIXEL_FRACTION
    sta airborneFraction
    lda #1
    adc #0
    sta airbornePixelsLeft
!pixel:
    lda horizontalStep
    beq !notGrabbed+
    jsr tryMoveHorizontal
    bcc !moved+
    jsr liftOntoLedge
    bcc !moved+
    lda #0
    sta horizontalStep
!notGrabbed:
    clc
    rts
!moved:
    jsr grabLadderOnArrival
    bcs !grabbed+
    dec airbornePixelsLeft
    bne !pixel-
    clc
!grabbed:
    rts

liftOntoLedge:
    lda playerYLow
    sta yBeforeLiftLow
    lda playerYHigh
    sta yBeforeLiftHigh
    lda #LEDGE_TOLERANCE
    sta liftPixelsLeft
!lift:
    jsr isPlayerAtTop
    beq !giveUp+
    jsr movePlayerUp
    lda horizontalStep
    jsr tryMoveHorizontal
    bcc !lifted+
    dec liftPixelsLeft
    bne !lift-
!giveUp:
    lda yBeforeLiftLow
    sta playerYLow
    lda yBeforeLiftHigh
    sta playerYHigh
    sec
    rts
!lifted:
    clc
    rts

grabLadderOnArrival:
    jsr findLadder
    bcc !notOnLadderCentre+
    lda playerXLow
    cmp targetLadderXLow
    bne !notOnLadderCentre+
    lda playerXHigh
    cmp targetLadderXHigh
    bne !notOnLadderCentre+
    jsr startClimb
    sec
    rts
!notOnLadderCentre:
    clc
    rts

horizontalFromInput:
    lda inputState
    and #INPUT_RIGHT
    beq !notRight+
    lda #1
    rts
!notRight:
    lda inputState
    and #INPUT_LEFT
    beq !none+
    lda #$ff
!none:
    rts

tryMoveHorizontal:
    cmp #0
    bmi !left+
    lda #FACING_RIGHT
    sta playerFacing
    lda playerXLow
    cmp #<PLAYER_MAX_X
    lda playerXHigh
    sbc #>PLAYER_MAX_X
    bcs !blocked+
    lda #PLAYER_BODY_RIGHT + 1
    jsr isBodyBlockedAtOffset
    bcs !blocked+
    inc playerXLow
    bne !moved+
    inc playerXHigh
!moved:
    clc
    rts
!left:
    lda #FACING_LEFT
    sta playerFacing
    lda playerXLow
    ora playerXHigh
    beq !blocked+
    lda #PLAYER_BODY_LEFT - 1
    jsr isBodyBlockedAtOffset
    bcs !blocked+
    lda playerXLow
    bne !decrementLow+
    dec playerXHigh
!decrementLow:
    dec playerXLow
    clc
    rts
!blocked:
    sec
    rts

isBodyBlockedAtOffset:
    jsr columnAtOffset
    tay
    ldx #bodyCheckOffsets.size() - 1
!check:
    stx bodyCheckIndex
    lda bodyCheckOffsetTable,x
    jsr rowAtOffset
    tax
    jsr isSolidAt
    bcs !blocked+
    ldx bodyCheckIndex
    dex
    bpl !check-
    clc
!blocked:
    rts

isStandingOnFloor:
    lda playerYLow
    clc
    adc #PLAYER_HEIGHT
    and #7
    bne !notOnFloor+
    lda #PLAYER_HEIGHT
    jsr rowAtOffset
    sta feetBoundary
    ldx #footCheckOffsets.size() - 1
!foot:
    stx footCheckIndex
    lda footCheckOffsetTable,x
    jsr columnAtOffset
    tay
    ldx feetBoundary
    jsr isSolidAt
    bcs !onFloor+
    ldx footCheckIndex
    dex
    bpl !foot-
!notOnFloor:
    clc
!onFloor:
    rts

findLadder:
    lda #PLAYER_CENTRE
    jsr columnAtOffset
    ldx #0
    cmp #COLUMN_LEFT_LADDER
    beq !found+
    cmp #COLUMN_LEFT_LADDER + 1
    beq !found+
    ldx #1
    cmp #COLUMN_RIGHT_LADDER
    beq !found+
    cmp #COLUMN_RIGHT_LADDER + 1
    beq !found+
    clc
    rts
!found:
    lda ladderXLow,x
    sta targetLadderXLow
    lda ladderXHigh,x
    sta targetLadderXHigh
    sec
    rts

columnAtOffset:
    clc
    adc playerXLow
    sta columnWork
    lda playerXHigh
    adc #0
    lsr
    lda columnWork
    ror
    lsr
    lsr
    rts

rowAtOffset:
    clc
    adc playerYLow
    sta rowWorkLow
    lda playerYHigh
    adc #0
    lsr
    ror rowWorkLow
    lsr
    ror rowWorkLow
    lsr
    ror rowWorkLow
    lda rowWorkLow
    rts

isPlayerAtTop:
    lda playerYLow
    ora playerYHigh
    rts

movePlayerUp:
    lda playerYLow
    bne !decrementLow+
    dec playerYHigh
!decrementLow:
    dec playerYLow
    rts

movePlayerDown:
    inc playerYLow
    bne !done+
    inc playerYHigh
!done:
    rts

mapCharAt:
    cpx #MAX_MAP_ROWS
    bcc !inside+
    lda #CH_GROUND
    rts
!inside:
    lda mapRowLow,x
    sta zpMapRow
    lda mapRowHigh,x
    sta zpMapRow + 1
    lda (zpMapRow),y
    rts

isSolidAt:
    jsr mapCharAt
    cmp #CH_GROUND
    bcc !open+
    cmp #CH_SLAB_LIT + 1
    bcs !open+
    sec
    rts
!open:
    clc
    rts

placePlayerSprite:
    lda poseTimer
    beq !noPose+
    lda playerPose
    clc
    adc playerFacing
    jmp !setFrame+
!noPose:
    lda playerState
    cmp #STATE_CLIMB
    bne !notClimbing+
    lda playerYLow
    lsr
    lsr
    and #1
    clc
    adc #FRAME_CLIMB
    jmp !setFrame+
!notClimbing:
    cmp #STATE_WALK
    bne !airborne+
    lda walkDistance
    lsr
    lsr
    and #3
    tax
    lda walkSequence,x
    ldx playerFacing
    beq !setFrame+
    clc
    adc #FRAME_WALK_LEFT
    jmp !setFrame+
!airborne:
    lda #FRAME_JUMP
    clc
    adc playerFacing
!setFrame:
    clc
    adc #SPRITE_POINTER_BASE
    sta SPRITE_POINTERS
    lda playerXLow
    clc
    adc #SPRITE_X_OFFSET
    sta $d000
    lda playerXHigh
    adc #0
    and #1
    sta spriteXHighBit
    lda $d010
    and #%11111110
    ora spriteXHighBit
    sta $d010
    lda playerYLow
    sec
    sbc viewPixel
    tax
    lda playerYHigh
    sbc #0
    beq !onScreen+
    ldx #0
    jmp !storeY+
!onScreen:
    txa
    clc
    adc #SPRITE_Y_OFFSET
    tax
!storeY:
    stx $d001
    rts

footCheckOffsetTable:
    .fill footCheckOffsets.size(), footCheckOffsets.get(i)

bodyCheckOffsetTable:
    .fill bodyCheckOffsets.size(), bodyCheckOffsets.get(i)

jumpRisePixels:
    .byte 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 0
    .byte 0, 0, 0, 0, 0, 0, 0, 0, JUMP_END

walkSequence:
    .byte 0, 1, 0, 2

ladderXLow:
    .byte <LEFT_LADDER_X, <RIGHT_LADDER_X
ladderXHigh:
    .byte >LEFT_LADDER_X, >RIGHT_LADDER_X

playerXLow:
    .byte 0
playerXHigh:
    .byte 0
playerYLow:
    .byte 0
playerYHigh:
    .byte 0
rowWorkLow:
    .byte 0
playerState:
    .byte 0
playerFacing:
    .byte 0
playerPose:
    .byte 0
poseTimer:
    .byte 0
playerDyingTimer:
    .byte 0
playerSafeTimer:
    .byte 0
touchRow:
    .byte 0
touchX:
    .byte 0
touchDistance:
    .byte TOUCH_DISTANCE
horizontalStep:
    .byte 0
walkDistance:
    .byte 0
jumpStep:
    .byte 0
fallFrames:
    .byte 0
airbornePixelsLeft:
    .byte 0
airborneFraction:
    .byte 0
yBeforeLiftLow:
    .byte 0
yBeforeLiftHigh:
    .byte 0
liftPixelsLeft:
    .byte 0
pixelsToMove:
    .byte 0
feetBoundary:
    .byte 0
columnWork:
    .byte 0
bodyCheckIndex:
    .byte 0
footCheckIndex:
    .byte 0
targetLadderXLow:
    .byte 0
targetLadderXHigh:
    .byte 0
spriteXHighBit:
    .byte 0
