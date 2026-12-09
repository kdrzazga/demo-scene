.const CAMERA_MAX_X = (MAP_COLUMNS - VISIBLE_COLUMNS) * 8
.const CAMERA_MAX_Y = MAP_ROWS * 8 - VISIBLE_PIXEL_ROWS
.const CAMERA_FOCUS_X = VISIBLE_COLUMNS * 8 / 2 - BOX_MIDDLE
.const CAMERA_FOCUS_Y = floor(VISIBLE_PIXEL_ROWS / 2) - PLAYER_HEIGHT / 2
.const MAX_LIT_ITEMS = 24
.const MAX_LIT_CELLS = MAX_LIT_ITEMS + HUD_CELLS
.const NOTHING_DRAWN = $ff

.if (CAMERA_MAX_Y > 255) .error "vertical camera range must fit in a byte"

initCamera:
    lda #NOTHING_DRAWN
    sta drawnColumn
    sta drawnRow
    lda #0
    sta frontBuffer
    jmp updateCamera

applyScroll:
    ldx frontBuffer
    lda bufferD018,x
    sta $d018
    lda cameraXLow
    and #%00000111
    eor #%00000111
    ora #D016_MULTICOLOR_38_COLUMNS
    sta $d016
    lda cameraY
    and #%00000111
    eor #%00000111
    ora #D011_SCREEN_ON_24_ROWS
    sta $d011
    lda colorWritesReady
    beq !done+
    lda #0
    sta colorWritesReady
    jmp applyColorWrites
!done:
    rts

updateCamera:
    lda playerXLow
    sec
    sbc #<CAMERA_FOCUS_X
    tax
    lda playerXHigh
    sbc #>CAMERA_FOCUS_X
    bcs !notLeftOfMap+
    lda #0
    tax
!notLeftOfMap:
    cmp #>CAMERA_MAX_X
    bcc !storeX+
    bne !clampRight+
    cpx #<(CAMERA_MAX_X + 1)
    bcc !storeX+
!clampRight:
    ldx #<CAMERA_MAX_X
    lda #>CAMERA_MAX_X
!storeX:
    stx cameraXLow
    sta cameraXHigh

    lda playerYLow
    sec
    sbc #<CAMERA_FOCUS_Y
    tax
    lda playerYHigh
    sbc #>CAMERA_FOCUS_Y
    bcs !notAboveMap+
    ldx #0
    beq !storeY+
!notAboveMap:
    bne !clampBottom+
    cpx #CAMERA_MAX_Y + 1
    bcc !storeY+
!clampBottom:
    ldx #CAMERA_MAX_Y
!storeY:
    stx cameraY

    lda cameraXHigh
    sta zpShift
    lda cameraXLow
    lsr zpShift
    ror
    lsr zpShift
    ror
    lsr zpShift
    ror
    sta wantedColumn
    lda cameraY
    lsr
    lsr
    lsr
    sta wantedRow
    cmp drawnRow
    bne drawBackBuffer
    lda wantedColumn
    cmp drawnColumn
    bne drawBackBuffer
    rts

drawBackBuffer:
    ldx wantedRow
    ldy #0
!pointRow:
    lda mapRowLow,x
    clc
    adc wantedColumn
    sta zpRowSources,y
    lda mapRowHigh,x
    adc #0
    sta zpRowSources + 1,y
    inx
    iny
    iny
    cpy #SCREEN_ROWS * 2
    bne !pointRow-
    lda frontBuffer
    bne !drawIntoA+
    jsr copyRowsToScreenB
    jmp !flip+
!drawIntoA:
    jsr copyRowsToScreenA
!flip:
    lda frontBuffer
    eor #1
    tax
    jsr stampHud
    jsr buildColorWrites
    lda frontBuffer
    eor #1
    sta frontBuffer
    lda wantedColumn
    sta drawnColumn
    lda wantedRow
    sta drawnRow
    rts

.macro CopyRowsToScreen(screen) {
    ldy #SCREEN_COLUMNS - 1
!column:
    .for (var row = 0; row < SCREEN_ROWS; row++) {
        lda (zpRowSources + row * 2),y
        sta screen + row * SCREEN_COLUMNS,y
    }
    dey
    bmi !done+
    jmp !column-
!done:
    rts
}

copyRowsToScreenA:
    CopyRowsToScreen(SCREEN_A)
copyRowsToScreenB:
    CopyRowsToScreen(SCREEN_B)

buildColorWrites:
    ldx #0
    ldy #0
!resetLit:
    cpy litCount
    beq !findVisible+
    lda litLow,y
    sta colorWriteLow,x
    lda litHigh,y
    sta colorWriteHigh,x
    lda #BRICK_SHADOW_COLOR | MULTICOLOR
    sta colorWriteValue,x
    inx
    iny
    bne !resetLit-
!findVisible:
    lda #0
    sta litCount
    ldy #$ff
!next:
    iny
    cpy #ITEM_COUNT
    bne !checkRoom+
    jmp !done+
!checkRoom:
    lda litCount
    cmp #MAX_LIT_ITEMS
    bne !checkItem+
    jmp !done+
!checkItem:
    lda itemColumn,y
    sec
    sbc wantedColumn
    bcc !next-
    cmp #SCREEN_COLUMNS
    bcs !next-
    sta itemScreenColumn
    lda itemRow,y
    sec
    sbc wantedRow
    bcc !next-
    cmp #SCREEN_ROWS
    bcs !next-
    sty itemIndex
    tay
    lda colorRowLow,y
    clc
    adc itemScreenColumn
    sta itemColorLow
    lda colorRowHigh,y
    adc #0
    sta itemColorHigh
    ldy itemIndex
    lda itemRow,y
    tay
    lda mapRowLow,y
    sta zpTile
    lda mapRowHigh,y
    sta zpTile + 1
    ldy itemIndex
    lda itemColumn,y
    tay
    lda (zpTile),y
    ldy itemIndex
    cmp #FIRST_ITEM_CHAR
    bcc !next-
    cmp #LAST_ITEM_CHAR + 1
    bcs !next-
    sty itemIndex
    tay
    lda itemColors - FIRST_ITEM_CHAR,y
    sta colorWriteValue,x
    lda itemColorLow
    sta colorWriteLow,x
    lda itemColorHigh
    sta colorWriteHigh,x
    inx
    ldy litCount
    lda itemColorLow
    sta litLow,y
    lda itemColorHigh
    sta litHigh,y
    inc litCount
    ldy itemIndex
    jmp !next-
!done:
    jsr addHudColorWrites
    stx colorWriteCount
    lda #1
    sta colorWritesReady
    rts

applyColorWrites:
    ldx #0
!write:
    cpx colorWriteCount
    beq !done+
    lda colorWriteLow,x
    sta zpColorTarget
    lda colorWriteHigh,x
    sta zpColorTarget + 1
    lda colorWriteValue,x
    ldy #0
    sta (zpColorTarget),y
    inx
    bne !write-
!done:
    rts

itemColors:
    .byte GEM_RED_COLOR, GEM_GREEN_COLOR, GEM_PURPLE_COLOR, KEY_COLOR, GOAL_COLOR

colorRowLow:
    .fill SCREEN_ROWS, <(COLOR_RAM + i * SCREEN_COLUMNS)
colorRowHigh:
    .fill SCREEN_ROWS, >(COLOR_RAM + i * SCREEN_COLUMNS)

bufferD018:
    .byte SCREEN_A_D018, SCREEN_B_D018

cameraXLow:
    .byte 0
cameraXHigh:
    .byte 0
cameraY:
    .byte 0
wantedColumn:
    .byte 0
wantedRow:
    .byte 0
drawnColumn:
    .byte 0
drawnRow:
    .byte 0
frontBuffer:
    .byte 0
itemIndex:
    .byte 0
itemScreenColumn:
    .byte 0
itemColorLow:
    .byte 0
itemColorHigh:
    .byte 0
litCount:
    .byte 0
litLow:
    .fill MAX_LIT_CELLS, 0
litHigh:
    .fill MAX_LIT_CELLS, 0
colorWriteCount:
    .byte 0
colorWritesReady:
    .byte 0
colorWriteLow:
    .fill MAX_LIT_CELLS * 2, 0
colorWriteHigh:
    .fill MAX_LIT_CELLS * 2, 0
colorWriteValue:
    .fill MAX_LIT_CELLS * 2, 0
