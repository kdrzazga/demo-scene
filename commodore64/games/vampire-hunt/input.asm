readInput:
    lda #$ff
    sta $dc00
    lda $dc00
    eor #$ff
    and #INPUT_DIRECTIONS | INPUT_FIRE
    sta inputState
    lda #NONE
    sta heldKey
    ldx #KEY_COUNT + DIRECTION_KEYS - 1
!key:
    lda keyColumns,x
    sta $dc00
    lda $dc01
    and keyRows,x
    bne !released+
    cpx #KEY_COUNT
    bcs !directionKey+
    stx heldKey
    lda keyInputs,x
    ora inputState
    sta inputState
    jmp !released+
!directionKey:
    lda keyInputs,x
    ora inputState
    sta inputState
!released:
    dex
    bpl !key-
    lda #$ff
    sta $dc00
    lda previousInputState
    eor #$ff
    and inputState
    sta inputPressed
    lda inputState
    sta previousInputState
    lda heldKey
    cmp previousKey
    beq !sameKey+
    sta previousKey
    sta keyPressed
    rts
!sameKey:
    lda #NONE
    sta keyPressed
    rts

pollInput:
    jsr waitForFrame
    jmp readInput

waitForRelease:
    jsr pollInput
    lda inputState
    bne waitForRelease
    lda heldKey
    cmp #NONE
    bne waitForRelease
    rts

waitForFire:
    jsr waitForRelease
!wait:
    jsr pollInput
    lda inputPressed
    and #INPUT_FIRE
    beq !wait-
    PlaySfx(SFX_SELECT)
    rts

inputState:
    .byte 0
inputPressed:
    .byte 0
previousInputState:
    .byte 0
heldKey:
    .byte NONE
previousKey:
    .byte NONE
keyPressed:
    .byte NONE

keyColumns:
    .byte %01111111, %11111110, %01111111, %01111111, %11111101, %11111011, %11110111, %11011111
    .byte %11101111, %11111110
    .byte %11111101, %11111101, %11111101, %11111011
keyRows:
    .byte %00010000, %00000010, %00000001, %00001000, %00000001, %00100000, %00000100, %00000010
    .byte %00000100, %00000001
    .byte %00000010, %00000100, %00100000, %00000100
keyInputs:
    .byte INPUT_FIRE, INPUT_FIRE, 0, 0, 0, 0, 0, 0
    .byte 0, 0
    .byte INPUT_UP, INPUT_LEFT, INPUT_DOWN, INPUT_RIGHT
