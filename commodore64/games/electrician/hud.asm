.encoding "screencode_upper"

.const START_LIVES = 12
.const SCORE_DIGITS = SCREEN + 7
.const LIVES_DIGITS = SCREEN + 22
.const BUILDING_DIGITS = SCREEN + 2 * SCREEN_COLUMNS + 34
.const TOP_SCORE_COLUMN = 28
.const TOP_SCORE_DIGITS = SCREEN + TOP_SCORE_COLUMN + 4

hudText:
    .text " SCORE 000000   LIVES 12"
    .fill hudText + TOP_SCORE_COLUMN - *, CH_SPACE
    .text "TOP 002027"
    .fill hudText + SCREEN_COLUMNS - *, CH_SPACE
hudSecondRow:
    .text " KWH     "
    .for (var dial = 0; dial < 6; dial++) .byte CH_DIAL + mod(dial, 4), CH_SPACE
    .fill hudSecondRow + 28 - *, CH_SPACE
    .text "KEY   01"
    .fill hudSecondRow + SCREEN_COLUMNS - *, CH_SPACE
hudThirdRow:
    .text " BATTERY "
    .for (var dial = 0; dial < 4; dial++) .byte CH_DIAL + 1, CH_SPACE
    .fill hudThirdRow + 28 - *, CH_SPACE
    .text "BLDG  01"
    .fill hudThirdRow + SCREEN_COLUMNS - *, CH_SPACE

drawHud:
    ldx #HUD_ROWS * SCREEN_COLUMNS - 1
!cell:
    lda hudText,x
    sta SCREEN,x
    tay
    lda charColors,y
    sta COLOR_RAM,x
    dex
    cpx #$ff
    bne !cell-
    rts

resetScoreAndLives:
    lda #START_LIVES
    sta lives
    lda #0
    sta scoreBcd
    sta scoreBcd + 1
    sta scoreBcd + 2
    rts

addScoreHundreds:
    sed
    clc
    adc scoreBcd + 1
    sta scoreBcd + 1
    lda scoreBcd
    adc #0
    sta scoreBcd
    cld
    jmp drawScore

addScore:
    sed
    clc
    adc scoreBcd + 2
    sta scoreBcd + 2
    lda scoreBcd + 1
    adc #0
    sta scoreBcd + 1
    lda scoreBcd
    adc #0
    sta scoreBcd
    cld

drawScore:
    lda #<scoreBcd
    sta zpSource
    lda #>scoreBcd
    sta zpSource + 1
    lda #<SCORE_DIGITS
    sta zpScreenRow
    lda #>SCORE_DIGITS
    sta zpScreenRow + 1
    jsr drawSixDigits
    jsr updateTopScore
    lda #<topScoreBcd
    sta zpSource
    lda #>topScoreBcd
    sta zpSource + 1
    lda #<TOP_SCORE_DIGITS
    sta zpScreenRow
    lda #>TOP_SCORE_DIGITS
    sta zpScreenRow + 1
    jmp drawSixDigits

updateTopScore:
    ldx #0
!compare:
    lda scoreBcd,x
    cmp topScoreBcd,x
    bcc !notHigher+
    bne !higher+
    inx
    cpx #3
    bne !compare-
!notHigher:
    rts
!higher:
    ldx #2
!copy:
    lda scoreBcd,x
    sta topScoreBcd,x
    dex
    bpl !copy-
    rts

topScoreBcd:
    .byte $00, $20, $27

drawBuildingNumber:
    lda #'0'
    sta BUILDING_DIGITS
    lda levelIndex
    clc
    adc #'1'
    sta BUILDING_DIGITS + 1
    rts

levelIndex:
    .byte 0

drawLives:
    jsr livesAsDigits
    sta LIVES_DIGITS
    stx LIVES_DIGITS + 1
    rts

livesAsDigits:
    lda lives
    ldx #'0'
!tens:
    cmp #10
    bcc !onesLeft+
    sbc #10
    inx
    jmp !tens-
!onesLeft:
    ora #'0'
    sta onesDigit
    txa
    ldx onesDigit
    rts

onesDigit:
    .byte 0

loseLife:
    dec lives
    beq !gameOver+
    jsr drawLives
    jsr resetBattery
    jmp initPlayer
!gameOver:
    jsr drawLives
    lda #1
    sta gameOverRequested
    rts

gameOverRequested:
    .byte 0
allBuildingsPowered:
    .byte 0

lives:
    .byte 0
scoreBcd:
    .byte 0, 0, 0

.const BATTERY_DIALS = SCREEN + 2 * SCREEN_COLUMNS + 9
.const BATTERY_DIAL_COUNT = 4
.const BATTERY_UNITS_PER_DIAL = 4
.const BATTERY_FULL = BATTERY_DIAL_COUNT * BATTERY_UNITS_PER_DIAL
.const BATTERY_TICK_FRAMES = 225

resetBattery:
    lda #BATTERY_FULL
    sta batteryUnits
    lda #BATTERY_TICK_FRAMES
    sta batteryTickTimer

drawBattery:
    ldx #0
    lda batteryUnits
    sta unitsLeftToDraw
!dial:
    lda unitsLeftToDraw
    cmp #BATTERY_UNITS_PER_DIAL
    bcc !partial+
    lda #BATTERY_UNITS_PER_DIAL
!partial:
    tay
    lda unitsLeftToDraw
    sec
    sbc batteryUnitsShown,y
    sta unitsLeftToDraw
    lda batteryNeedleChar,y
    sta dialPosition
    txa
    asl
    tay
    lda dialPosition
    sta BATTERY_DIALS,y
    inx
    cpx #BATTERY_DIAL_COUNT
    bne !dial-
    rts

updateBattery:
    lda playerDyingTimer
    ora levelCompleteTimer
    bne !done+
    dec batteryTickTimer
    bne !done+
    lda #BATTERY_TICK_FRAMES
    sta batteryTickTimer
    dec batteryUnits
    jsr drawBattery
    lda batteryUnits
    bne !done+
    jmp killPlayer
!done:
    rts

batteryUnitsShown:
    .byte 0, 1, 2, 3, 4
batteryNeedleChar:
    .byte CH_SPACE, CH_DIAL + 2, CH_DIAL + 3, CH_DIAL + 0, CH_DIAL + 1

batteryUnits:
    .byte 0
batteryTickTimer:
    .byte 0
unitsLeftToDraw:
    .byte 0
dialPosition:
    .byte 0
