.const JOYSTICK_BITS = INPUT_UP | INPUT_DOWN | INPUT_LEFT | INPUT_RIGHT | INPUT_FIRE

readInput:
    lda #$ff
    sta $dc00
    lda $dc00
    eor #$ff
    and #JOYSTICK_BITS
    sta inputState
    lda $dc01
    eor #$ff
    sta rowsHeldByPortOne
    and #JOYSTICK_BITS
    ora inputState
    sta inputState
    ldx #keyInputs - keyRows - 1
!key:
    lda keyColumns,x
    sta $dc00
    lda $dc01
    ora rowsHeldByPortOne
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
rowsHeldByPortOne:
    .byte 0

keyColumns:
    .byte %11111101, %11111101, %11111101, %11111011, %11111101
keyRows:
    .byte %00000010, %00000100, %00100000, %00000100, %10000000
keyInputs:
    .byte INPUT_UP, INPUT_LEFT, INPUT_DOWN, INPUT_RIGHT, INPUT_FIRE
