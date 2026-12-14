placeMonster:
    lda #START_X
    sta monsterX
    lda #GROUND_STAND_Y
    sta monsterY
    lda #PROTECTED_FRAMES
    sta protectedTimer
    ldx #monsterMotionEnd - monsterMotion - 1
    lda #0
!clear:
    sta monsterMotion,x
    dex
    bpl !clear-
    rts

updateMonster:
    jsr walkMonster
    jsr startJump
    jsr dropThroughPlatform
    jsr applyGravity
    jsr landMonster
    lda eatingTimer
    beq !notEating+
    dec eatingTimer
!notEating:
    lda monsterY
    cmp #PIT_Y
    bcc !done+
    jsr fallIntoPit
!done:
    rts

walkMonster:
    lda inputState
    and #INPUT_LEFT
    beq !notLeft+
    lda #1
    sta facesLeft
    inc walkTimer
    lda monsterXFraction
    sec
    sbc #WALK_SPEED
    sta monsterXFraction
    lda monsterX
    sbc #0
    bcs !store+
    lda #0
    beq !stopAtEdge+
!notLeft:
    lda inputState
    and #INPUT_RIGHT
    beq !resting+
    lda #0
    sta facesLeft
    inc walkTimer
    lda monsterXFraction
    clc
    adc #WALK_SPEED
    sta monsterXFraction
    lda monsterX
    adc #0
    cmp #RIGHTMOST_X
    bcc !store+
    lda #RIGHTMOST_X
!stopAtEdge:
    ldx #0
    stx monsterXFraction
!store:
    sta monsterX
    rts
!resting:
    lda #0
    sta walkTimer
    rts

startJump:
    lda jumpPressed
    beq !noNewPress+
    lda #JUMP_BUFFER_FRAMES
    sta jumpBuffer
!noNewPress:
    lda jumpBuffer
    beq !shorten+
    dec jumpBuffer
    lda isOnGround
    beq !shorten+
    lda #0
    sta jumpBuffer
    sta isOnGround
    lda #<JUMP_VELOCITY
    sta velocity
    lda #>JUMP_VELOCITY
    sta velocity + 1
    lda #SOUND_JUMP
    jmp playEffect
!shorten:
    lda jumpHeld
    bne !done+
    lda velocity + 1
    bpl !done+
    cmp #SHORT_JUMP_VELOCITY_HIGH
    bcs !done+
    lda #SHORT_JUMP_VELOCITY_HIGH
    sta velocity + 1
    lda #0
    sta velocity
!done:
    rts

dropThroughPlatform:
    lda isOnGround
    beq !done+
    lda inputPressed
    and #INPUT_DOWN
    beq !done+
    lda monsterY
    cmp #GROUND_STAND_Y
    bcs !done+
    inc monsterY
!done:
    rts

applyGravity:
    ldx level
    lda velocity
    clc
    adc levelGravity,x
    sta velocity
    lda velocity + 1
    adc #0
    sta velocity + 1
    bmi !rising+
    cmp #FASTEST_FALL
    bcc !rising+
    lda #FASTEST_FALL
    sta velocity + 1
    lda #0
    sta velocity
!rising:
    lda monsterY
    sec
    sbc #FEET_OFFSET
    sta previousFeetLine
    lda monsterYFraction
    clc
    adc velocity
    sta monsterYFraction
    lda monsterY
    adc velocity + 1
    sta monsterY
    rts

landMonster:
    lda #0
    sta isOnGround
    lda velocity + 1
    bmi !done+
    lda monsterY
    sec
    sbc #FEET_OFFSET
    and #%11111000
    sta surfaceLine
    cmp previousFeetLine
    bcc !done+
    lsr
    lsr
    lsr
    cmp #GROUND_ROW + 1
    bcs !done+
    jsr pointAtScreenRow
    ldx #2
!foot:
    lda monsterX
    clc
    adc footOffsets,x
    lsr
    lsr
    tay
    lda (zpScreen),y
    cmp #CH_GRASS
    bcc !noSupport+
    cmp #CH_PLATFORM_END
    bcc !land+
!noSupport:
    dex
    bpl !foot-
!done:
    rts
!land:
    lda surfaceLine
    clc
    adc #FEET_OFFSET
    sta monsterY
    lda #0
    sta monsterYFraction
    sta velocity
    sta velocity + 1
    lda #1
    sta isOnGround
    rts

pointAtScreenRow:
    tax
    lda screenRowLow,x
    sta zpScreen
    lda screenRowHigh,x
    sta zpScreen + 1
    rts

eatFruits:
    ldx #bodyLinesEnd - bodyLines - 1
!line:
    stx bodyLineIndex
    lda monsterY
    clc
    adc bodyLines,x
    sec
    sbc #SPRITE_SCREEN_TOP
    bcc !nextLine+
    lsr
    lsr
    lsr
    cmp #MAP_FIRST_ROW + MAP_ROWS
    bcs !nextLine+
    jsr pointAtScreenRow
    ldx #bodyColumnsEnd - bodyColumns - 1
!column:
    lda monsterX
    clc
    adc bodyColumns,x
    lsr
    lsr
    tay
    lda (zpScreen),y
    cmp #CH_BANANA
    bcc !nextColumn+
    cmp #CH_FRUIT_END
    bcc eatFruit
!nextColumn:
    dex
    bpl !column-
!nextLine:
    ldx bodyLineIndex
    dex
    bpl !line-
    rts

eatFruit:
    sec
    sbc #CH_BANANA
    tax
    lsr
    lsr
    sta fruitKind
    txa
    lsr
    bcc !leftColumn+
    dey
!leftColumn:
    and #1
    beq !upperRow+
    lda zpScreen
    sec
    sbc #SCREEN_COLUMNS
    sta zpScreen
    bcs !upperRow+
    dec zpScreen + 1
!upperRow:
    lda #CH_SPACE
    sta (zpScreen),y
    iny
    sta (zpScreen),y
    tya
    clc
    adc #SCREEN_COLUMNS
    tay
    lda #CH_SPACE
    sta (zpScreen),y
    dey
    sta (zpScreen),y
    dec fruitsLeft
    lda #EATING_FRAMES
    sta eatingTimer
    ldx fruitKind
    lda fruitPoints,x
    jsr addPoints
    lda #SOUND_EAT
    jmp playEffect

fallIntoPit:
#if CRACKED
    lda invincibility
    beq hurtMonster
    lda #1
    sta isDying
    lda #SOUND_HURT
    jmp playEffect
#endif

hurtMonster:
    lda #1
    sta isDying
#if CRACKED
    lda unlimitedLives
    bne !livesKept+
#endif
    lda lives
    beq !livesKept+
    dec lives
!livesKept:
    lda #SOUND_HURT
    jmp playEffect

addPoints:
    sed
    clc
    adc score + 2
    sta score + 2
    lda score + 1
    adc #0
    sta score + 1
    lda score
    adc #0
    sta score
    cld
    rts

updateBestScore:
    ldx #0
!digits:
    lda score,x
    cmp bestScore,x
    bcc !done+
    bne !better+
    inx
    cpx #3
    bne !digits-
!done:
    rts
!better:
    ldx #2
!copy:
    lda score,x
    sta bestScore,x
    dex
    bpl !copy-
    rts

footOffsets:
    .byte 3, 6, 8
bodyColumns:
    .byte 2, 6, 9
bodyColumnsEnd:
bodyLines:
    .byte 4, 11, 18
bodyLinesEnd:
fruitPoints:
    .byte 3, 4, 5
screenRowLow:
    .fill 25, <(SCREEN + i * SCREEN_COLUMNS)
screenRowHigh:
    .fill 25, >(SCREEN + i * SCREEN_COLUMNS)

score:
    .byte 0, 0, 0
bestScore:
    .byte 0, 0, 0
lives:
    .byte 0
fruitsLeft:
    .byte 0
fruitKind:
    .byte 0
bodyLineIndex:
    .byte 0
surfaceLine:
    .byte 0
previousFeetLine:
    .byte 0
protectedTimer:
    .byte 0
monsterX:
    .byte 0
monsterY:
    .byte 0
monsterMotion:
monsterXFraction:
    .byte 0
monsterYFraction:
    .byte 0
velocity:
    .word 0
isOnGround:
    .byte 0
facesLeft:
    .byte 0
walkTimer:
    .byte 0
jumpBuffer:
    .byte 0
eatingTimer:
    .byte 0
isDying:
    .byte 0
monsterMotionEnd:
