.encoding "screencode_upper"

.const TITLE_END = $ff
.const TEXT_END = $ff
.const TITLE_AREA = SCREEN + HUD_ROWS * SCREEN_COLUMNS
.const TITLE_COLOR_AREA = COLOR_RAM + HUD_ROWS * SCREEN_COLUMNS
.const TITLE_AREA_SIZE = PLAY_ROWS * SCREEN_COLUMNS
.const TITLE_CLEAR_CHUNK = TITLE_AREA_SIZE / 4

.macro TitleLine(row, color, text) {
    .byte row, floor((SCREEN_COLUMNS - text.size()) / 2), color
    .text text
    .byte TEXT_END
}

fullScreenRowLow:
    .fill 25, <(SCREEN + i * SCREEN_COLUMNS)
fullScreenRowHigh:
    .fill 25, >(SCREEN + i * SCREEN_COLUMNS)
fullColorRowHigh:
    .fill 25, >(COLOR_RAM + i * SCREEN_COLUMNS)

drawTitle:
    lda #0
    sta $d015
    sta $d020
    ldx #TITLE_CLEAR_CHUNK - 1
!clear:
    .for (var chunk = 0; chunk < 4; chunk++) {
        lda #CH_SPACE
        sta TITLE_AREA + chunk * TITLE_CLEAR_CHUNK,x
        lda #YELLOW
        sta TITLE_COLOR_AREA + chunk * TITLE_CLEAR_CHUNK,x
    }
    dex
    cpx #$ff
    bne !clear-
    lda #<titleLines
    sta zpSource
    lda #>titleLines
    sta zpSource + 1
!line:
    ldy #0
    lda (zpSource),y
    cmp #TITLE_END
    beq !done+
    tax
    iny
    lda (zpSource),y
    clc
    adc fullScreenRowLow,x
    sta zpScreenRow
    sta zpColorRow
    lda fullScreenRowHigh,x
    adc #0
    sta zpScreenRow + 1
    lda fullColorRowHigh,x
    adc #0
    sta zpColorRow + 1
    iny
    lda (zpSource),y
    sta titleLineColor
    lda zpSource
    clc
    adc #3
    sta zpSource
    bcc !noCarry+
    inc zpSource + 1
!noCarry:
    ldy #0
!char:
    lda (zpSource),y
    cmp #TEXT_END
    beq !endOfText+
    sta (zpScreenRow),y
    lda titleLineColor
    sta (zpColorRow),y
    iny
    jmp !char-
!endOfText:
    iny
    tya
    clc
    adc zpSource
    sta zpSource
    bcc !line-
    inc zpSource + 1
    jmp !line-
!done:
    rts

titleLines:
    TitleLine(5, WHITE, "E L E C T R I C I A N")
    TitleLine(8, YELLOW, "CONNECT EVERY FLOOR TO THE POWER")
    TitleLine(10, CYAN, "JOYSTICK PORT 2  OR  W A S D")
    TitleLine(11, CYAN, "FIRE  =  SPACE  OR  SHIFT")
    TitleLine(13, YELLOW, "FIRE + WALK    LAY WIRE")
    TitleLine(14, YELLOW, "FIRE + UP    CEILING SOCKET")
    TitleLine(15, YELLOW, "FIRE + DOWN    FLOOR SOCKET ")
    TitleLine(17, GREEN, "FILL A ROW FROM LINE TO LINE")
    TitleLine(18, GREEN, "LIVE WIRE FRIES THE BUGS")
    TitleLine(19, GREEN, "WIRE 1  JUNCTION 2  BUG 10")
    TitleLine(22, WHITE, "PRESS FIRE TO START")
    .byte TITLE_END

titleLineColor:
    .byte 0
