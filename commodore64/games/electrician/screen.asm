charColors:
    .var colorOfChar = List()
    .for (var i = 0; i < 256; i++) .eval colorOfChar.add(YELLOW)
    .eval colorOfChar.set(CH_SPACE, BLACK)
    .eval colorOfChar.set(CH_LADDER_LEFT, WHITE)
    .eval colorOfChar.set(CH_LADDER_RIGHT, WHITE)
    .eval colorOfChar.set(CH_POWERLINE, MULTICOLOR + RED)
    .eval colorOfChar.set(CH_TAP, MULTICOLOR + GREEN)
    .eval colorOfChar.set(CH_GROUND, MULTICOLOR + BLACK)
    .for (var i = CH_SLAB_TOP_LEFT; i <= CH_SLAB_BOTTOM_RIGHT; i++) .eval colorOfChar.set(i, MULTICOLOR + BLACK)
    .eval colorOfChar.set(CH_SOCKET_FLOOR, MULTICOLOR + RED)
    .eval colorOfChar.set(CH_SOCKET_CEILING, MULTICOLOR + RED)
    .eval colorOfChar.set(CH_SLAB_LIT, MULTICOLOR + YELLOW)
    .for (var i = CH_DIAL; i < CH_DIAL + 4; i++) .eval colorOfChar.set(i, WHITE)
    .for (var i = CH_WIRE; i < CH_WIRE + 16; i++) .eval colorOfChar.set(i, GREEN)
    .for (var i = 0; i < 256; i++) .byte colorOfChar.get(i)

copyRomCharacters:
    lda #$33
    sta $01
    ldx #0
!copy:
    .for (var page = 0; page < ROM_CHARACTER_COUNT * 8 / 256; page++) {
        lda $d000 + page * $100,x
        sta CHARSET + page * $100,x
    }
    inx
    bne !copy-
    lda #$35
    sta $01
    rts

screenRowLow:
    .fill PLAY_ROWS, <(SCREEN + (HUD_ROWS + i) * SCREEN_COLUMNS)
screenRowHigh:
    .fill PLAY_ROWS, >(SCREEN + (HUD_ROWS + i) * SCREEN_COLUMNS)
colorRowHigh:
    .fill PLAY_ROWS, >(COLOR_RAM + (HUD_ROWS + i) * SCREEN_COLUMNS)

.const VIEW_SCREEN = SCREEN + HUD_ROWS * SCREEN_COLUMNS
.const VIEW_COLOR_RAM = COLOR_RAM + HUD_ROWS * SCREEN_COLUMNS
.const CAMERA_TOP_MARGIN = 6 * 8
.const CAMERA_BOTTOM_MARGIN = 14 * 8
.const CAMERA_SPEED = 2
.const UNUSABLE_FINE_POSITION = 1
.const COPY_WINDOW_START = 92
.const COPY_WINDOW_END = 200

.macro AdvanceOperandByRow(instruction) {
    lda instruction + 1
    clc
    adc #SCREEN_COLUMNS
    sta instruction + 1
    bcc !noCarry+
    inc instruction + 2
!noCarry:
}

initColorMap:
    ldx #0
!row:
    lda mapRowLow,x
    sta zpMapRow
    lda mapRowHigh,x
    sta zpMapRow + 1
    lda colorMapRowLow,x
    sta zpColorMapRow
    lda colorMapRowHigh,x
    sta zpColorMapRow + 1
    stx colorMapRowIndex
    ldy #SCREEN_COLUMNS - 1
!column:
    lda (zpMapRow),y
    tax
    lda charColors,x
    sta (zpColorMapRow),y
    dey
    bpl !column-
    ldx colorMapRowIndex
    inx
    cpx #MAX_MAP_ROWS
    bne !row-
    rts

placeViewAtBottom:
    lda maxViewPixel
    sta viewPixel
    jsr splitViewPixel
    lda newViewTopRow
    sta viewTopRow
    jmp applyFineScroll

resetPlayScroll:
    lda #0
    sta newFineScroll
    jmp applyFineScroll

splitViewPixel:
    lda viewPixel
    clc
    adc #7
    lsr
    lsr
    lsr
    sta newViewTopRow
    asl
    asl
    asl
    sec
    sbc viewPixel
    sta newFineScroll
    rts

applyFineScroll:
    lda newFineScroll
    sta fineScrollDown
    clc
    adc #3
    and #7
    ora #PLAY_D011_BASE
    sta playD011
    rts

updateCamera:
    lda playerYLow
    clc
    adc #PLAYER_HAND_OFFSET
    sta handInView
    lda playerYHigh
    adc #0
    sta handInViewHigh
    lda handInView
    sec
    sbc viewPixel
    sta handInView
    lda handInViewHigh
    sbc #0
    bmi !moveUp+
    bne !moveDown+
    lda handInView
    cmp #CAMERA_TOP_MARGIN
    bcc !moveUp+
    cmp #CAMERA_BOTTOM_MARGIN + 1
    bcs !moveDown+
    rts
!moveUp:
    lda #CAMERA_SPEED
    sta cameraPixelsLeft
!stepUp:
    lda viewPixel
    beq !commit+
    dec viewPixel
    lda viewPixel
    and #7
    cmp #UNUSABLE_FINE_POSITION
    beq !stepUp-
    dec cameraPixelsLeft
    bne !stepUp-
    jmp !commit+
!moveDown:
    lda #CAMERA_SPEED
    sta cameraPixelsLeft
!stepDown:
    lda viewPixel
    cmp maxViewPixel
    bcs !commit+
    inc viewPixel
    lda viewPixel
    and #7
    cmp #UNUSABLE_FINE_POSITION
    beq !stepDown-
    dec cameraPixelsLeft
    bne !stepDown-
!commit:
    jsr splitViewPixel
    lda newViewTopRow
    cmp viewTopRow
    bne !newRow+
    jmp applyFineScroll
!newRow:
    sta viewTopRow
    jsr waitForCopyWindow
    jsr applyFineScroll
    jmp copyRowsToScreen

copyViewToScreen:
    jsr waitForCopyWindow

copyRowsToScreen:
    ldx viewTopRow
    lda mapRowLow,x
    sta rowCharSource + 1
    lda mapRowHigh,x
    sta rowCharSource + 2
    lda colorMapRowLow,x
    sta rowColorSource + 1
    lda colorMapRowHigh,x
    sta rowColorSource + 2
    lda #<VIEW_SCREEN
    sta rowCharTarget + 1
    lda #>VIEW_SCREEN
    sta rowCharTarget + 2
    lda #<VIEW_COLOR_RAM
    sta rowColorTarget + 1
    lda #>VIEW_COLOR_RAM
    sta rowColorTarget + 2
    lda #PLAY_ROWS
    sta rowsLeftToCopy
!row:
    ldx #SCREEN_COLUMNS - 1
!column:
rowCharSource:
    lda $ffff,x
rowCharTarget:
    sta $ffff,x
rowColorSource:
    lda $ffff,x
rowColorTarget:
    sta $ffff,x
    dex
    bpl !column-
    AdvanceOperandByRow(rowCharSource)
    AdvanceOperandByRow(rowCharTarget)
    AdvanceOperandByRow(rowColorSource)
    AdvanceOperandByRow(rowColorTarget)
    dec rowsLeftToCopy
    bne !row-
    rts

waitForCopyWindow:
    lda $d011
    bmi waitForCopyWindow
    lda $d012
    cmp #COPY_WINDOW_START
    bcc waitForCopyWindow
    cmp #COPY_WINDOW_END
    bcc !inWindow+
!waitForWrap:
    lda $d011
    bpl !waitForWrap-
    jmp waitForCopyWindow
!inWindow:
    rts

drawCellChar:
    sta drawChar
    stx drawRow
    lda mapRowLow,x
    sta zpMapRow
    lda mapRowHigh,x
    sta zpMapRow + 1
    lda drawChar
    sta (zpMapRow),y
    tax
    lda charColors,x
    ldx drawRow
    jsr setCellColor
    txa
    sec
    sbc viewTopRow
    cmp #PLAY_ROWS
    bcs !hidden+
    tax
    lda screenRowLow,x
    sta zpScreenRow
    lda screenRowHigh,x
    sta zpScreenRow + 1
    lda drawChar
    sta (zpScreenRow),y
!hidden:
    ldx drawRow
    rts

setCellColor:
    sta drawColor
    stx colorRow
    lda colorMapRowLow,x
    sta zpColorMapRow
    lda colorMapRowHigh,x
    sta zpColorMapRow + 1
    lda drawColor
    sta (zpColorMapRow),y
    txa
    sec
    sbc viewTopRow
    cmp #PLAY_ROWS
    bcs !hidden+
    tax
    lda screenRowLow,x
    sta zpColorRow
    lda colorRowHigh,x
    sta zpColorRow + 1
    lda drawColor
    sta (zpColorRow),y
!hidden:
    ldx colorRow
    rts

viewTopRow:
    .byte 0
viewPixel:
    .byte 0
fineScrollDown:
    .byte 0
newViewTopRow:
    .byte 0
newFineScroll:
    .byte 0
handInView:
    .byte 0
handInViewHigh:
    .byte 0
cameraPixelsLeft:
    .byte 0
rowsLeftToCopy:
    .byte 0
colorMapRowIndex:
    .byte 0
drawChar:
    .byte 0
drawRow:
    .byte 0
drawColor:
    .byte 0
colorRow:
    .byte 0
