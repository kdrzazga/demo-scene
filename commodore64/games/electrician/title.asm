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
    jsr clearPlayArea
    lda #<titleLines
    sta zpSource
    lda #>titleLines
    sta zpSource + 1
    jmp drawTextLines

clearPlayArea:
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
    rts

drawTextLines:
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
    TitleLine(20, GREEN, "FULL LINE 100  LIT ROOM 100")
    TitleLine(21, GREEN, "POWERED BUILDING 250")
    TitleLine(22, WHITE, "PRESS FIRE TO START")
    .byte TITLE_END

titleLineColor:
    .byte 0

.const CONGRATULATION_NUMBER_LINE_LENGTH = 20
.const CONGRATULATION_NUMBER_COLUMN = (SCREEN_COLUMNS + CONGRATULATION_NUMBER_LINE_LENGTH) / 2
.const LIVES_SPARED_ROW = 13
.const BONUS_ROW = 15
.const FINAL_SCORE_ROW = 18
.const BONUS_PER_LIFE_LOW = $50
.const BONUS_PER_LIFE_HIGH = $07

showCongratulations:
    jsr resetPlayScroll
    jsr clearPlayArea
    lda #<congratulationLines
    sta zpSource
    lda #>congratulationLines
    sta zpSource + 1
    jsr drawTextLines
    jsr computeLifeBonus
    jsr livesAsDigits
    sta SCREEN + LIVES_SPARED_ROW * SCREEN_COLUMNS + CONGRATULATION_NUMBER_COLUMN - 2
    stx SCREEN + LIVES_SPARED_ROW * SCREEN_COLUMNS + CONGRATULATION_NUMBER_COLUMN - 1
    lda #<lifeBonusBcd
    sta zpSource
    lda #>lifeBonusBcd
    sta zpSource + 1
    lda #<(SCREEN + BONUS_ROW * SCREEN_COLUMNS + CONGRATULATION_NUMBER_COLUMN - 6)
    sta zpScreenRow
    lda #>(SCREEN + BONUS_ROW * SCREEN_COLUMNS + CONGRATULATION_NUMBER_COLUMN - 6)
    sta zpScreenRow + 1
    jsr drawSixDigits
    jsr addLifeBonusToScore
    jsr drawScore
    lda #<scoreBcd
    sta zpSource
    lda #>scoreBcd
    sta zpSource + 1
    lda #<(SCREEN + FINAL_SCORE_ROW * SCREEN_COLUMNS + CONGRATULATION_NUMBER_COLUMN - 6)
    sta zpScreenRow
    lda #>(SCREEN + FINAL_SCORE_ROW * SCREEN_COLUMNS + CONGRATULATION_NUMBER_COLUMN - 6)
    sta zpScreenRow + 1
    jsr drawSixDigits
    lda #SOUND_POWER_ON
    jsr playEffect
!waitForFire:
    jsr waitForFrame
    jsr readInput
    jsr updateSound
    lda inputPressed
    and #INPUT_FIRE
    beq !waitForFire-
    rts

computeLifeBonus:
    lda #0
    sta lifeBonusBcd
    sta lifeBonusBcd + 1
    sta lifeBonusBcd + 2
    ldx lives
    beq !done+
    sed
!life:
    clc
    lda lifeBonusBcd + 2
    adc #BONUS_PER_LIFE_LOW
    sta lifeBonusBcd + 2
    lda lifeBonusBcd + 1
    adc #BONUS_PER_LIFE_HIGH
    sta lifeBonusBcd + 1
    lda lifeBonusBcd
    adc #0
    sta lifeBonusBcd
    dex
    bne !life-
    cld
!done:
    rts

addLifeBonusToScore:
    sed
    clc
    ldx #2
!byte:
    lda scoreBcd,x
    adc lifeBonusBcd,x
    sta scoreBcd,x
    dex
    bpl !byte-
    cld
    rts

drawSixDigits:
    ldx #0
    ldy #0
!byte:
    stx digitByteIndex
    txa
    pha
    ldy digitByteIndex
    lda (zpSource),y
    pha
    lsr
    lsr
    lsr
    lsr
    ora #'0'
    ldy digitScreenOffset
    sta (zpScreenRow),y
    iny
    pla
    and #$0f
    ora #'0'
    sta (zpScreenRow),y
    iny
    sty digitScreenOffset
    pla
    tax
    inx
    cpx #3
    bne !byte-
    lda #0
    sta digitScreenOffset
    rts

congratulationLines:
    TitleLine(6, WHITE, "C O N G R A T U L A T I O N S")
    TitleLine(9, YELLOW, "EVERY BUILDING HAS POWER")
    TitleLine(11, YELLOW, "750 FOR EVERY LIFE SPARED")
    TitleLine(LIVES_SPARED_ROW, CYAN, "LIVES SPARED      00")
    TitleLine(BONUS_ROW, CYAN, "LIFE BONUS    000000")
    TitleLine(FINAL_SCORE_ROW, WHITE, "FINAL SCORE   000000")
    TitleLine(22, WHITE, "PRESS FIRE")
    .byte TITLE_END

lifeBonusBcd:
    .byte 0, 0, 0
digitByteIndex:
    .byte 0
digitScreenOffset:
    .byte 0
