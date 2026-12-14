readInput:
    lda inputState
    sta previousInput
    lda #$ff
    sta $dc00
    lda $dc00
    eor #$ff
    and #%00011111
    sta inputState

    lda #%11111101
    sta $dc00
    lda $dc01
    sta keyboardRow
    and #%00000010
    bne !notW+
    lda #INPUT_UP
    jsr addInput
!notW:
    lda keyboardRow
    and #%00000100
    bne !notA+
    lda #INPUT_LEFT
    jsr addInput
!notA:
    lda keyboardRow
    and #%00100000
    bne !notS+
    lda #INPUT_DOWN
    jsr addInput
!notS:
    lda keyboardRow
    eor #$ff
    and #%10000000
    sta shiftHeld
    lda #%11111011
    sta $dc00
    lda $dc01
    and #%00000100
    bne !notD+
    lda #INPUT_RIGHT
    jsr addInput
!notD:
    lda #%10111111
    sta $dc00
    lda $dc01
    eor #$ff
    and #%00010000
    ora shiftHeld
    sta shiftHeld
    lda #%01111111
    sta $dc00
    lda $dc01
    and #%00010000
    bne !notSpace+
    lda #INPUT_FIRE
    jsr addInput
!notSpace:
    jsr readJump
    jsr readShiftTap
    lda #$ff
    sta $dc00
    lda previousInput
    eor #$ff
    and inputState
    sta inputPressed
    rts

readJump:
    lda inputState
    and #INPUT_UP | INPUT_FIRE
    ora shiftHeld
    tax
    ldy #0
    lda jumpHeld
    bne !stored+
    txa
    beq !stored+
    iny
!stored:
    sty jumpPressed
    stx jumpHeld
    rts

readShiftTap:
    lda shiftHeld
    beq !released+
    sta shiftWasHeld
    lda #FUNCTION_AND_DIGIT_COLUMNS
    sta $dc00
    lda $dc01
    and #FUNCTION_AND_DIGIT_ROWS
    cmp #FUNCTION_AND_DIGIT_ROWS
    beq !done+
    lda #1
    sta shiftUsedWithKey
!done:
    rts
!released:
    lda shiftWasHeld
    beq !done-
    lda shiftUsedWithKey
    bne !forget+
    lda #INPUT_FIRE
    jsr addInput
!forget:
    lda #0
    sta shiftWasHeld
    sta shiftUsedWithKey
    rts

addInput:
    ora inputState
    sta inputState
    rts

inputState:
    .byte 0
previousInput:
    .byte 0
inputPressed:
    .byte 0
keyboardRow:
    .byte 0
shiftHeld:
    .byte 0
shiftWasHeld:
    .byte 0
shiftUsedWithKey:
    .byte 0
jumpHeld:
    .byte 0
jumpPressed:
    .byte 0
