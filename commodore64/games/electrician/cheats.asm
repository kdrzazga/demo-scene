.const CHEAT_KEY_NONE = $ff
.const CHEAT_KEY_L = $80
.const CHEAT_KEY_E = $81
.const CHEAT_KEY_V = $82
.const CHEAT_WORD_LENGTH = 5

updateCheats:
    jsr readCheatKey
    cmp lastCheatKey
    beq !done+
    sta lastCheatKey
    cmp #CHEAT_KEY_NONE
    beq !done+
    ldx cheatProgress
    cpx #CHEAT_WORD_LENGTH
    beq !expectLevelDigit+
    cmp cheatWord,x
    bne !restart+
    inc cheatProgress
!done:
    rts
!expectLevelDigit:
    cmp #1
    bcc !restart+
    cmp #levelTableHigh - levelTableLow + 1
    bcs !restart+
    sec
    sbc #1
    sta levelIndex
    lda #1
    sta levelJumpRequested
    lda #0
    sta cheatProgress
    rts
!restart:
    ldx #0
    cmp #CHEAT_KEY_L
    bne !progressKnown+
    ldx #1
!progressKnown:
    stx cheatProgress
    rts

readCheatKey:
    ldx #cheatKeyRows - cheatKeyColumns - 1
!key:
    lda cheatKeyColumns,x
    sta $dc00
    lda $dc01
    and cheatKeyRows,x
    beq !pressed+
    dex
    bpl !key-
    lda #CHEAT_KEY_NONE
    jmp !release+
!pressed:
    lda cheatKeyCodes,x
!release:
    ldy #$ff
    sty $dc00
    rts

resetCheats:
    lda #0
    sta cheatProgress
    sta levelJumpRequested
    lda #CHEAT_KEY_NONE
    sta lastCheatKey
    rts

cheatWord:
    .byte CHEAT_KEY_L, CHEAT_KEY_E, CHEAT_KEY_V, CHEAT_KEY_E, CHEAT_KEY_L

cheatKeyColumns:
    .byte %11011111, %11111101, %11110111
    .byte %01111111, %01111111, %11111101, %11111101, %11111011, %11111011, %11110111, %11110111, %11101111
cheatKeyRows:
    .byte %00000100, %01000000, %10000000
    .byte %00000001, %00001000, %00000001, %00001000, %00000001, %00001000, %00000001, %00001000, %00000001
cheatKeyCodes:
    .byte CHEAT_KEY_L, CHEAT_KEY_E, CHEAT_KEY_V
    .byte 1, 2, 3, 4, 5, 6, 7, 8, 9

cheatProgress:
    .byte 0
lastCheatKey:
    .byte CHEAT_KEY_NONE
levelJumpRequested:
    .byte 0
