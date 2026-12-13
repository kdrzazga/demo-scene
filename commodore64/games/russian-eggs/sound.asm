initSound:
    ldx #$18
    lda #0
!clear:
    sta $d400,x
    dex
    bpl !clear-
    sta effectTimer
    lda #$08
    sta $d403
    lda #$02
    sta $d405
    lda #$a8
    sta $d406
    lda #$0f
    sta $d418
    rts

playEffect:
    stx effectSavedX
    tax
    lda effectLow,x
    sta zpEffect
    lda effectHigh,x
    sta zpEffect + 1
    ldy #0
    lda (zpEffect),y
    sta effectWave
    iny
    sty effectIndex
    sty effectTimer
    ldx effectSavedX
    rts

updateSound:
    lda effectTimer
    beq !done+
    dec effectTimer
    bne !done+
    ldy effectIndex
    lda (zpEffect),y
    beq !stop+
    sta $d401
    lda effectWave
    ora #1
    sta $d404
    iny
    lda (zpEffect),y
    sta effectTimer
    iny
    sty effectIndex
!done:
    rts
!stop:
    lda effectWave
    sta $d404
    rts

effectLow:
    .byte <cluckEffect, <catchEffect, <breakEffect, <cartEffect, <startEffect
effectHigh:
    .byte >cluckEffect, >catchEffect, >breakEffect, >cartEffect, >startEffect

cluckEffect:
    .byte WAVE_TRIANGLE, $28, 2, $38, 2, $2c, 2, 0
catchEffect:
    .byte WAVE_PULSE, $22, 2, $2b, 2, $33, 2, $44, 3, 0
breakEffect:
    .byte WAVE_NOISE, $30, 2, $18, 3, $0c, 4, $06, 5, 0
cartEffect:
    .byte WAVE_PULSE, $19, 4, $1f, 4, $26, 4, $33, 8, 0
startEffect:
    .byte WAVE_PULSE, $13, 5, $19, 5, $1c, 5, $26, 10, 0

effectWave:
    .byte 0
effectTimer:
    .byte 0
effectIndex:
    .byte 0
effectSavedX:
    .byte 0
