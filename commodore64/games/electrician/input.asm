readInput:
    lda #$ff
    sta $dc00
    lda $dc00
    eor #$ff
    and #INPUT_UP | INPUT_DOWN | INPUT_LEFT | INPUT_RIGHT | INPUT_FIRE
    sta inputState
    ldx #keyInputs - keyRows - 1
!key:
    lda keyColumns,x
    sta $dc00
    lda $dc01
    and keyRows,x
    bne !released+
    lda inputState
    ora keyInputs,x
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
    rts

inputState:
    .byte 0
inputPressed:
    .byte 0
previousInputState:
    .byte 0

keyColumns:
    .byte %11111101, %11111101, %11111101, %11111011, %01111111, %11111101, %10111111
keyRows:
    .byte %00000010, %00000100, %00100000, %00000100, %00010000, %10000000, %00010000
keyInputs:
    .byte INPUT_UP, INPUT_LEFT, INPUT_DOWN, INPUT_RIGHT, INPUT_FIRE, INPUT_FIRE, INPUT_FIRE
