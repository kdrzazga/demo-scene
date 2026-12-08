.const HUD_SHOW_FRAMES = 50
.const IDLE_FRAMES_BEFORE_HUD = 250
.const MOVE_INPUTS = INPUT_LEFT | INPUT_RIGHT | JUMP_INPUTS
.const HUD_SCREEN_ROW = 1
.const HUD_SCREEN_COLUMN = 1
.const HUD_LINE_ONE_OFFSET = HUD_SCREEN_ROW * SCREEN_COLUMNS + HUD_SCREEN_COLUMN
.const HUD_LINE_TWO_OFFSET = HUD_LINE_ONE_OFFSET + SCREEN_COLUMNS
.const HUD_LEVEL_POSITION = 7
.const HUD_KEYS_POSITION = 14
.const HUD_SCORE_POSITION = HUD_LINE_LENGTH + 6
.const HUD_SPACE = HUD_FONT_FIRST_CHAR + $20
.const SCREEN_CODE_ZERO = $30

.function hudText(text) {
    .var codes = List()
    .for (var i = 0; i < text.size(); i++) {
        .var symbol = text.charAt(i)
        .var code = 0
        .if (symbol >= ' ' && symbol <= '?') .eval code = $20 + symbol - ' '
        .if (symbol >= 'A' && symbol <= 'Z') .eval code = 1 + symbol - 'A'
        .eval codes.add(HUD_FONT_FIRST_CHAR + code)
    }
    .return codes
}

copyRomFont:
    lda #ROM_CHARSET_IN
    sta $01
    ldx #0
!copy:
    lda ROM_FONT,x
    sta CHARSET + HUD_FONT_FIRST_CHAR * 8,x
    lda ROM_FONT + $100,x
    sta CHARSET + HUD_FONT_FIRST_CHAR * 8 + $100,x
    inx
    bne !copy-
    lda #ROM_BASIC_OFF
    sta $01
    rts

initHud:
    jsr printLevel
    jsr printKeys
    jsr printScore
    lda #HUD_SHOW_FRAMES
    sta hudTimer
    rts

showHud:
    lda #HUD_SHOW_FRAMES
    sta hudTimer
redrawHud:
    lda #NOTHING_DRAWN
    sta drawnRow
    rts

updateHudTimer:
    jsr updateIdleHud
    lda hudTimer
    beq !done+
    dec hudTimer
    beq redrawHud
!done:
    rts

updateIdleHud:
    lda inputState
    and #MOVE_INPUTS
    ora xVelocity
    ora dyingTimer
    bne !moving+
    lda onGround
    beq !moving+
    lda idleFrames
    cmp #IDLE_FRAMES_BEFORE_HUD
    beq !done+
    inc idleFrames
    cmp #IDLE_FRAMES_BEFORE_HUD - 1
    bne !done+
    lda #1
    sta hudPinned
    bne redrawHud
!moving:
    lda #0
    sta idleFrames
    lda hudPinned
    beq !done+
    lda #0
    sta hudPinned
    beq redrawHud
!done:
    rts

isHudShown:
    lda hudTimer
    ora hudPinned
    rts

stampHud:
    jsr isHudShown
    beq !done+
    lda #<HUD_LINE_ONE_OFFSET
    sta zpText
    lda bufferPage,x
    clc
    adc #>HUD_LINE_ONE_OFFSET
    sta zpText + 1
    ldy #HUD_LINE_LENGTH - 1
!lineOne:
    lda hudLines,y
    cmp #HUD_SPACE
    beq !skip+
    sta (zpText),y
!skip:
    dey
    bpl !lineOne-
    lda #<HUD_LINE_TWO_OFFSET
    sta zpText
    lda bufferPage,x
    clc
    adc #>HUD_LINE_TWO_OFFSET
    sta zpText + 1
    ldy #HUD_LINE_LENGTH - 1
!lineTwo:
    lda hudLines + HUD_LINE_LENGTH,y
    cmp #HUD_SPACE
    beq !skip+
    sta (zpText),y
!skip:
    dey
    bpl !lineTwo-
!done:
    rts

addHudColorWrites:
    jsr isHudShown
    beq !done+
    ldy #0
!cell:
    lda hudLines,y
    cmp #HUD_SPACE
    beq !next+
    lda hudCellColorLow,y
    sta colorWriteLow,x
    lda hudCellColorHigh,y
    sta colorWriteHigh,x
    lda #HUD_TEXT_COLOR
    sta colorWriteValue,x
    sty hudIndex
    ldy litCount
    lda colorWriteLow,x
    sta litLow,y
    lda colorWriteHigh,x
    sta litHigh,y
    inc litCount
    ldy hudIndex
    inx
!next:
    iny
    cpy #HUD_CELLS
    bne !cell-
!done:
    rts

printLevel:
    lda level
    ldx #HUD_LEVEL_POSITION
    jmp printNumber

printKeys:
    lda keys
    ldx #HUD_KEYS_POSITION
    jmp printNumber

printNumber:
    ldy #0
!tens:
    cmp #10
    bcc !ones+
    sbc #10
    iny
    bne !tens-
!ones:
    pha
    tya
    beq !singleDigit+
    jsr putHudDigit
    inx
!singleDigit:
    pla
    jsr putHudDigit
    lda #HUD_SPACE
    sta hudLines + 1,x
    rts

printScore:
    ldx #HUD_SCORE_POSITION
    lda scoreHigh
    jsr printBcdPair
    lda scoreLow
printBcdPair:
    pha
    lsr
    lsr
    lsr
    lsr
    jsr putHudDigit
    inx
    pla
    and #%00001111
    jsr putHudDigit
    inx
    rts

putHudDigit:
    clc
    adc #HUD_FONT_FIRST_CHAR + SCREEN_CODE_ZERO
    sta hudLines,x
    rts

.var lineOne = hudText("LEVEL: 1 KEYS:0 ")
.var lineTwo = hudText("SCORE:0000      ")
.if (lineOne.size() != HUD_LINE_LENGTH || lineTwo.size() != HUD_LINE_LENGTH) .error "hud lines must be " + HUD_LINE_LENGTH + " wide"

hudLines:
    .fill HUD_LINE_LENGTH, lineOne.get(i)
    .fill HUD_LINE_LENGTH, lineTwo.get(i)

hudCellColorLow:
    .fill HUD_CELLS, <(COLOR_RAM + HUD_LINE_ONE_OFFSET + floor(i / HUD_LINE_LENGTH) * SCREEN_COLUMNS + mod(i, HUD_LINE_LENGTH))
hudCellColorHigh:
    .fill HUD_CELLS, >(COLOR_RAM + HUD_LINE_ONE_OFFSET + floor(i / HUD_LINE_LENGTH) * SCREEN_COLUMNS + mod(i, HUD_LINE_LENGTH))

hudTimer:
    .byte 0
hudPinned:
    .byte 0
idleFrames:
    .byte 0
hudIndex:
    .byte 0
level:
    .byte 1
keys:
    .byte 0
scoreLow:
    .byte 0
scoreHigh:
    .byte 0
