resetGame:
    ldx #gameStateEnd - gameState - 1
    lda #0
!clear:
    sta gameState,x
    dex
    bpl !clear-
    lda #MAXIMUM_LIVES
    sta lives
    lda #2
    sta heroLane
    lda laneCenters + 2
    sta basketPosition
    lda #FIRST_LAY_INTERVAL
    sta layInterval
    sta layTimer
    lda #<FIRST_EGG_SPEED
    sta eggSpeed
    lda #>FIRST_EGG_SPEED
    sta eggSpeed + 1
    rts

updateHero:
    lda inputState
    and #INPUT_UP
    beq !notUp+
    lda #1
    sta basketRaised
!notUp:
    lda inputState
    and #INPUT_DOWN
    beq !notDown+
    lda #0
    sta basketRaised
!notDown:
    ldx heroLane
    lda basketPosition
    cmp laneCenters,x
    beq !standing+
    bcc !goRight+
    sec
    sbc #HERO_SPEED
    cmp laneCenters,x
    bcs !arrived+
    lda laneCenters,x
    jmp !arrived+
!goRight:
    clc
    adc #HERO_SPEED
    cmp laneCenters,x
    bcc !arrived+
    lda laneCenters,x
!arrived:
    sta basketPosition
    inc walkTimer
    rts
!standing:
    lda inputState
    and #INPUT_LEFT
    beq !notLeft+
    lda #1
    sta facesLeft
    cpx #0
    beq !rest+
    dec heroLane
    rts
!notLeft:
    lda inputState
    and #INPUT_RIGHT
    beq !rest+
    lda #0
    sta facesLeft
    cpx #CART_LANE
    beq !rest+
    inc heroLane
    rts
!rest:
    lda #0
    sta walkTimer
    rts

updateCart:
    lda basketPosition
    cmp laneCenters + CART_LANE
    bne !done+
    lda basketCount
    cmp #BASKET_CAPACITY
    bne !done+
    lda #0
    sta basketCount
    lda #$10
    jsr addPoints
    lda #SOUND_CART
    jsr playEffect
    inc fullBaskets
    lda fullBaskets
    cmp #FULL_BASKETS_PER_LIFE
    bne !done+
    lda #0
    sta fullBaskets
    lda lives
    cmp #MAXIMUM_LIVES
    bcs !done+
    inc lives
!done:
    rts

updateHens:
    lda cluckTimer
    beq !quiet+
    dec cluckTimer
    bne !done+
    jsr drawRestingHen
    jmp layEgg
!quiet:
    lda layTimer
    beq !ready+
    dec layTimer
!done:
    rts
!ready:
    lda basketCount
    ldx #EGG_SLOTS - 1
!count:
    ldy eggState,x
    cpy #EGG_FALLING
    bne !next+
    ldy eggKind,x
    cpy #KIND_ROTTEN
    beq !next+
    clc
    adc #1
!next:
    dex
    bpl !count-
    cmp #BASKET_CAPACITY
    bcs !done-
    jsr findFreeSlot
    bmi !done-
!anotherLane:
    jsr nextRandom
    and #7
    cmp #HEN_COUNT
    bcs !anotherLane-
    sta cluckLane
    ldy #KIND_PAINTED
    jsr nextRandom
    cmp #GOLDEN_CHANCE
    bcs !notGolden+
    ldy #KIND_GOLDEN
    bne !kindChosen+
!notGolden:
    cmp #ROTTEN_CHANCE
    bcs !kindChosen+
    lda wave
    beq !kindChosen+
    ldy #KIND_ROTTEN
!kindChosen:
    sty cluckKind
    lda #CLUCK_FRAMES
    sta cluckTimer
    lda layInterval
    sta layTimer
    lda #SOUND_CLUCK
    jsr playEffect
    jmp drawCluckingHen

findFreeSlot:
    ldx #EGG_SLOTS - 1
!slot:
    lda eggState,x
    beq !found+
    dex
    bpl !slot-
!found:
    txa
    rts

layEgg:
    jsr findFreeSlot
    bmi !done+
    lda #EGG_FALLING
    sta eggState,x
    lda cluckLane
    sta eggLane,x
    lda cluckKind
    sta eggKind,x
    lda #EGG_START_Y
    sta eggY,x
    lda #0
    sta eggFraction,x
!done:
    rts

updateEggs:
    ldx #EGG_SLOTS - 1
!egg:
    lda eggState,x
    beq !next+
    cmp #EGG_SPLAT
    beq !splat+
    jsr dropEgg
    jmp !next+
!splat:
    dec splatTimer,x
    bne !next+
    lda #EGG_ABSENT
    sta eggState,x
!next:
    dex
    bpl !egg-
    rts

dropEgg:
    clc
    lda eggFraction,x
    adc eggSpeed
    sta eggFraction,x
    lda eggY,x
    adc eggSpeed + 1
    sta eggY,x
    cmp #EGG_GROUND_Y
    bcs smashEgg
    ldy basketRaised
    cmp catchStarts,y
    bcc !done+
    cmp catchEnds,y
    bcs !done+
    lda basketCount
    cmp #BASKET_CAPACITY
    beq !done+
    ldy eggLane,x
    lda basketPosition
    sec
    sbc laneCenters,y
    bcs !distance+
    eor #$ff
    adc #1
!distance:
    cmp #CATCH_HALF_WIDTH
    bcc catchEgg
!done:
    rts

smashEgg:
    lda #EGG_GROUND_Y
    sta eggY,x
    lda #EGG_SPLAT
    sta eggState,x
    lda #SPLAT_FRAMES
    sta splatTimer,x
    lda #SOUND_BREAK
    jsr playEffect
    lda eggKind,x
    cmp #KIND_ROTTEN
    bne loseLife
    rts

catchEgg:
    lda #EGG_ABSENT
    sta eggState,x
    lda eggKind,x
    cmp #KIND_ROTTEN
    bne !edible+
#if CRACKED
    lda rottenEggsPay
    beq !harmful+
    lda basketRaised
    ora #KIND_ROTTEN * 2
    tay
    lda eggPoints,y
    jsr addPoints
    lda #SOUND_CATCH
    jmp playEffect
!harmful:
#endif
    lda #SOUND_BREAK
    jsr playEffect
    jmp loseLife
!edible:
    asl
    ora basketRaised
    tay
    lda eggPoints,y
    jsr addPoints
    lda #SOUND_CATCH
    jsr playEffect
    inc basketCount
    inc eggsInWave
    lda eggsInWave
    cmp #EGGS_PER_WAVE
    bne !done+
    lda #0
    sta eggsInWave
    inc wave
    bne !waveCounted+
    dec wave
!waveCounted:
    lda eggSpeed + 1
    cmp #FASTEST_EGG_SPEED_HIGH
    bcs !fastest+
    lda eggSpeed
    clc
    adc #EGG_SPEED_STEP
    sta eggSpeed
    bcc !fastest+
    inc eggSpeed + 1
!fastest:
    lda layInterval
    sec
    sbc #LAY_INTERVAL_STEP
    cmp #SHORTEST_LAY_INTERVAL
    bcs !store+
    lda #SHORTEST_LAY_INTERVAL
!store:
    sta layInterval
!done:
    rts

loseLife:
#if CRACKED
    lda unlimitedLives
    bne !done+
#endif
    lda lives
    beq !done+
    dec lives
!done:
    rts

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

nextRandom:
    lda randomState
    asl
    bcc !noFeedback+
    eor #$1d
!noFeedback:
    sta randomState
    eor frameCounter
    rts

setupSprites:
    lda #%00000111
    sta $d01c
    lda #0
    sta $d017
    sta $d01d
    sta $d01b
    lda #LIGHT_RED
    sta $d025
    lda #BLACK
    sta $d026
    lda #ORANGE
    sta $d027
    lda #RED
    sta $d028
    lda #PURPLE
    sta $d029
    rts

hideSprites:
    lda #0
    sta $d015
    rts

drawSprites:
    lda #0
    sta spriteHighBits
    lda #%00000111
    sta spritesEnabled

    ldx #0
    lda basketPosition
    jsr setSpriteX
    ldy basketRaised
    lda basketHeights,y
    sta $d001
    lda basketCount
    clc
    adc #3
    lsr
    lsr
    clc
    adc #SPRITE_BASKET
    sta SPRITE_POINTERS

    lda basketPosition
    ldy basketRaised
    bne !bodyPlaced+
    ldy facesLeft
    bne !bodyOnRight+
    sec
    sbc #BODY_TO_BASKET
    jmp !bodyPlaced+
!bodyOnRight:
    clc
    adc #BODY_TO_BASKET
!bodyPlaced:
    sta bodyPosition
    ldx #1
    jsr setSpriteX
    lda bodyPosition
    ldx #2
    jsr setSpriteX
    lda #HERO_UPPER_Y
    sta $d003
    lda #HERO_LOWER_Y
    sta $d005
    ldy facesLeft
    lda heroFrames,y
    clc
    adc basketRaised
    sta SPRITE_POINTERS + 1
    lda walkTimer
    lsr
    lsr
    and #1
    clc
    adc heroFrames,y
    adc #FRAME_STANDING
    sta SPRITE_POINTERS + 2

    ldx #EGG_SLOTS - 1
!egg:
    lda eggState,x
    beq !next+
    jsr drawEgg
!next:
    dex
    bpl !egg-

    lda spriteHighBits
    sta $d010
    lda spritesEnabled
    sta $d015
    rts

drawEgg:
    stx eggSlot
    ldy #SPRITE_SPLAT
    cmp #EGG_SPLAT
    beq !pictureChosen+
    ldy #SPRITE_PLAIN_EGG
    lda eggKind,x
    bne !pictureChosen+
    ldy #SPRITE_PAINTED_EGG
!pictureChosen:
    tya
    sta SPRITE_POINTERS + 3,x
    ldy eggKind,x
    lda kindColors,y
    cpy #KIND_PAINTED
    bne !colorChosen+
    ldy eggLane,x
    lda paintedColors,y
!colorChosen:
    sta $d027 + 3,x
    ldy spriteRegisters + 3,x
    lda eggY,x
    sta $d001,y
    lda spriteBits + 3,x
    ora spritesEnabled
    sta spritesEnabled
    ldy eggLane,x
    lda laneCenters,y
    inx
    inx
    inx
    jsr setSpriteX
    ldx eggSlot
    rts

setSpriteX:
    ldy #0
    asl
    bcc !lowHalf+
    iny
!lowHalf:
    clc
    adc #12
    bcc !noCarry+
    iny
!noCarry:
    sty spriteIsFarRight
    ldy spriteRegisters,x
    sta $d000,y
    lda spriteIsFarRight
    beq !done+
    lda spriteBits,x
    ora spriteHighBits
    sta spriteHighBits
!done:
    rts

laneCenters:
    .byte 16, 40, 64, 88, 112, 144
catchStarts:
    .byte LOWERED_CATCH_Y, RAISED_CATCH_Y
catchEnds:
    .byte LOWERED_CATCH_END_Y, RAISED_CATCH_END_Y
basketHeights:
    .byte LOWERED_BASKET_Y, RAISED_BASKET_Y
eggPoints:
    .byte $01, $02, $05, $10
#if CRACKED
    .byte $01, $02
#endif
heroFrames:
    .byte SPRITE_HERO_RIGHT, SPRITE_HERO_LEFT
paintedColors:
    .byte WHITE, LIGHT_RED, CYAN, WHITE, LIGHT_RED
kindColors:
    .byte WHITE, YELLOW, LIGHT_GREEN
spriteRegisters:
    .fill 8, i * 2
spriteBits:
    .fill 8, 1 << i

randomState:
    .byte $a7
frameCounter:
    .byte 0
bestScore:
    .byte 0, 0, 0
spriteHighBits:
    .byte 0
spritesEnabled:
    .byte 0
spriteIsFarRight:
    .byte 0
bodyPosition:
    .byte 0
eggSlot:
    .byte 0

gameState:
score:
    .byte 0, 0, 0
lives:
    .byte 0
wave:
    .byte 0
heroLane:
    .byte 0
basketPosition:
    .byte 0
basketRaised:
    .byte 0
facesLeft:
    .byte 0
walkTimer:
    .byte 0
basketCount:
    .byte 0
fullBaskets:
    .byte 0
eggsInWave:
    .byte 0
eggSpeed:
    .word 0
layInterval:
    .byte 0
layTimer:
    .byte 0
cluckTimer:
    .byte 0
cluckLane:
    .byte 0
cluckKind:
    .byte 0
eggState:
    .fill EGG_SLOTS, 0
eggLane:
    .fill EGG_SLOTS, 0
eggKind:
    .fill EGG_SLOTS, 0
eggY:
    .fill EGG_SLOTS, 0
eggFraction:
    .fill EGG_SLOTS, 0
splatTimer:
    .fill EGG_SLOTS, 0
gameStateEnd:
