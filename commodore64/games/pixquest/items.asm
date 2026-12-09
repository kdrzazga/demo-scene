.const HEAD_COLLECT_PUSH = <(-14)

collectItems:
    ldx #collectRowOffsets - collectColumnOffsets - 1
!probe:
    stx probeIndex
    lda collectColumnOffsets,x
    jsr setProbeColumn
    lda collectRowOffsets,x
    jsr setProbeRow
    jsr tileAt
    cmp #FIRST_ITEM_CHAR
    bcc !next+
    cmp #LAST_ITEM_CHAR + 1
    bcs !next+
    jsr collectTile
!next:
    ldx probeIndex
    dex
    bpl !probe-
    rts

collectTile:
    cmp #CH_GOAL
    bne !collect+
    sta gameWon
    rts
!collect:
    pha
    lda #CH_EMPTY
    ldy #0
    sta (zpTile),y
    lda tileRow
    sec
    sbc drawnRow
    bcc !reward+
    cmp #SCREEN_ROWS
    bcs !reward+
    tay
    lda tileColumn
    sec
    sbc drawnColumn
    bcc !reward+
    cmp #SCREEN_COLUMNS
    bcs !reward+
    clc
    adc screenOffsetLow,y
    sta zpTile
    lda screenOffsetHigh,y
    adc #0
    ldx frontBuffer
    clc
    adc bufferPage,x
    sta zpTile + 1
    lda #CH_EMPTY
    ldy #0
    sta (zpTile),y
!reward:
    lda #HEAD_COLLECT_PUSH
    jsr pushHead
    pla
    cmp #CH_KEY
    beq !key+
    sec
    sbc #CH_GEM_RED
    tax
    lda gemPoints,x
    sed
    clc
    adc scoreLow
    sta scoreLow
    lda scoreHigh
    adc #0
    sta scoreHigh
    cld
    jsr printScore
    jmp showHud
!key:
    inc keys
    jsr printKeys
    jmp showHud

collectColumnOffsets:
    .byte BOX_LEFT, BOX_MIDDLE, BOX_RIGHT
    .byte BOX_LEFT, BOX_MIDDLE, BOX_RIGHT
    .byte BOX_LEFT, BOX_MIDDLE, BOX_RIGHT
collectRowOffsets:
    .byte 0, 0, 0
    .byte PLAYER_HEIGHT / 2, PLAYER_HEIGHT / 2, PLAYER_HEIGHT / 2
    .byte PLAYER_HEIGHT - 1, PLAYER_HEIGHT - 1, PLAYER_HEIGHT - 1

gemPoints:
    .byte GEM_RED_POINTS, GEM_GREEN_POINTS, GEM_PURPLE_POINTS

screenOffsetLow:
    .fill SCREEN_ROWS, <(i * SCREEN_COLUMNS)
screenOffsetHigh:
    .fill SCREEN_ROWS, >(i * SCREEN_COLUMNS)
bufferPage:
    .byte >SCREEN_A, >SCREEN_B

probeIndex:
    .byte 0
gameWon:
    .byte 0
