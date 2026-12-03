.const WIRE_LINKS = %00001111
.const WIRE_SOCKET = %00010000
.const WIRE_BUG_TRACK = %00100000
.const WIRE_LIVE = %01000000
.const WIRE_SOLID = %10000000

.const LINK_NORTH = %0001
.const LINK_EAST = %0010
.const LINK_SOUTH = %0100
.const LINK_WEST = %1000
.const LINKS_HORIZONTAL = LINK_EAST | LINK_WEST
.const LINKS_VERTICAL = LINK_NORTH | LINK_SOUTH

.const DIRECTION_NORTH = 0
.const DIRECTION_SOUTH = 1

.const FIRST_SLOT_COLUMN = COLUMN_LEFT_POWERLINE + 1
.const LAST_SLOT_COLUMN = COLUMN_RIGHT_POWERLINE - 1
.const SOCKET_REACH = 3

wireRowLow:
    .fill MAX_MAP_ROWS, <(WIRE_MAP + i * SCREEN_COLUMNS)
wireRowHigh:
    .fill MAX_MAP_ROWS, >(WIRE_MAP + i * SCREEN_COLUMNS)

initWireMap:
    ldx #0
!row:
    lda mapRowLow,x
    sta zpMapRow
    lda mapRowHigh,x
    sta zpMapRow + 1
    lda wireRowLow,x
    sta zpWireRow
    lda wireRowHigh,x
    sta zpWireRow + 1
    ldy #SCREEN_COLUMNS - 1
!column:
    lda (zpMapRow),y
    jsr wireCellFromChar
    sta (zpWireRow),y
    dey
    bpl !column-
    inx
    cpx #MAX_MAP_ROWS
    bne !row-
    jmp markBugTracks

markBugTracks:
    ldx #0
!row:
    stx trackRow
    ldy #FIRST_SLOT_COLUMN
!column:
    sty trackColumn
    ldx trackRow
    jsr wireCellAt
    and #WIRE_SOLID | WIRE_SOCKET
    bne !nextColumn+
    lda #3
    sta trackNeighbour
!neighbour:
    ldx trackNeighbour
    lda trackRow
    clc
    adc headingRowDelta,x
    sta trackNeighbourRow
    lda trackColumn
    clc
    adc headingColumnDelta,x
    tay
    ldx trackNeighbourRow
    jsr wireCellAt
    and #WIRE_SOLID | WIRE_SOCKET
    bne !mark+
    dec trackNeighbour
    bpl !neighbour-
    jmp !nextColumn+
!mark:
    ldx trackRow
    ldy trackColumn
    jsr wireCellAt
    ora #WIRE_BUG_TRACK
    sta (zpWireRow),y
!nextColumn:
    ldy trackColumn
    iny
    cpy #LAST_SLOT_COLUMN + 1
    bne !column-
    ldx trackRow
    inx
    cpx #MAX_MAP_ROWS
    bne !row-
    rts

headingRowDelta:
    .byte $ff, 0, 1, 0
headingColumnDelta:
    .byte 0, 1, 0, $ff

wireCellFromChar:
    cmp #CH_SPACE
    bne !notSpace+
    lda #0
    rts
!notSpace:
    cmp #CH_SOCKET_FLOOR
    beq !socket+
    cmp #CH_SOCKET_CEILING
    beq !socket+
    lda #WIRE_SOLID
    rts
!socket:
    lda #WIRE_SOCKET
    rts

wireCellAt:
    cpx #MAX_MAP_ROWS
    bcs !outside+
    cpy #SCREEN_COLUMNS
    bcs !outside+
    lda wireRowLow,x
    sta zpWireRow
    lda wireRowHigh,x
    sta zpWireRow + 1
    lda (zpWireRow),y
    rts
!outside:
    lda #WIRE_SOLID
    rts

updateWire:
    lda inputState
    and #INPUT_FIRE
    beq !done+
    jsr findSlotUnderPlayer
    bcc !done+
    lda inputPressed
    and #INPUT_FIRE | INPUT_UP | INPUT_DOWN
    beq !horizontalOnly+
    lda inputState
    and #INPUT_UP
    beq !notUp+
    lda #DIRECTION_NORTH
    jsr connectSocket
    bcc !horizontalOnly+
    lda #SOUND_SOCKET
    jsr playEffect
    lda #JUNCTION_POINTS
    jsr addScore
    lda #POSE_REACH_UP
    jmp startPose
!notUp:
    lda inputState
    and #INPUT_DOWN
    beq !horizontalOnly+
    lda #DIRECTION_SOUTH
    jsr connectSocket
    bcc !horizontalOnly+
    lda #SOUND_SOCKET
    jsr playEffect
    lda #JUNCTION_POINTS
    jsr addScore
    lda #POSE_DUCK
    jmp startPose
!horizontalOnly:
    ldx slotRow
    ldy slotColumn
    jsr wireCellAt
    and #LINKS_HORIZONTAL
    cmp #LINKS_HORIZONTAL
    beq !done+
    lda #SOUND_WIRE_TICK
    jsr playEffect
    lda #WIRE_SECTION_POINTS
    jsr addScore
    lda #LINKS_HORIZONTAL
    jmp addLinksToSlot
!done:
    rts

findSlotUnderPlayer:
    lda playerDyingTimer
    bne !noSlot+
    lda playerState
    cmp #STATE_WALK
    bne !noSlot+
    lda #PLAYER_HAND_OFFSET
    jsr rowAtOffset
    sta slotRow
    lda #PLAYER_CENTRE
    jsr columnAtOffset
    sta slotColumn
    cmp #FIRST_SLOT_COLUMN
    bcc !noSlot+
    cmp #LAST_SLOT_COLUMN + 1
    bcs !noSlot+
    ldx slotRow
    ldy slotColumn
    jsr wireCellAt
    and #WIRE_SOLID | WIRE_SOCKET
    bne !noSlot+
    sec
    rts
!noSlot:
    clc
    rts

connectSocket:
    sta socketDirection
    jsr findSocket
    bcc !notFound+
    ldx socketDirection
    lda directionLink,x
    ora #LINKS_HORIZONTAL
    jsr addLinksToSlot
    lda slotRow
    sta probeRow
!between:
    dec socketDistance
    beq !reachSocket+
    jsr advanceProbe
    ldx probeRow
    ldy slotColumn
    lda #LINKS_VERTICAL
    jsr addLinksAt
    jmp !between-
!reachSocket:
    jsr advanceProbe
    ldx socketDirection
    lda oppositeLink,x
    ldx probeRow
    ldy slotColumn
    jsr addLinksAt
    sec
!notFound:
    rts

findSocket:
    lda slotRow
    sta probeRow
    lda #0
    sta socketDistance
!probe:
    jsr advanceProbe
    inc socketDistance
    ldx probeRow
    ldy slotColumn
    jsr wireCellAt
    sta cellByte
    and #WIRE_SOCKET
    bne !socketFound+
    lda cellByte
    and #WIRE_SOLID
    bne !notFound+
    lda socketDistance
    cmp #SOCKET_REACH
    bcc !probe-
!notFound:
    clc
    rts
!socketFound:
    lda cellByte
    and #WIRE_LINKS
    bne !notFound-
    sec
    rts

advanceProbe:
    ldx socketDirection
    lda probeRow
    clc
    adc directionRowDelta,x
    sta probeRow
    rts

addLinksToSlot:
    ldx slotRow
    ldy slotColumn

addLinksAt:
    sta linksToAdd
    jsr wireCellAt
    ora linksToAdd
    sta (zpWireRow),y
    lda #1
    sta wiresDirty

redrawWireCell:
    jsr wireCellAt
    sta cellByte
    and #WIRE_SOLID | WIRE_SOCKET
    bne !keepChar+
    lda cellByte
    and #WIRE_LINKS
    beq !empty+
    clc
    adc #CH_WIRE
    jmp drawCellChar
!empty:
    lda #CH_SPACE
    jmp drawCellChar
!keepChar:
    rts

directionRowDelta:
    .byte $ff, 1
directionLink:
    .byte LINK_NORTH, LINK_SOUTH
oppositeLink:
    .byte LINK_SOUTH, LINK_NORTH

slotRow:
    .byte 0
trackRow:
    .byte 0
trackColumn:
    .byte 0
trackNeighbour:
    .byte 0
trackNeighbourRow:
    .byte 0
slotColumn:
    .byte 0
socketDirection:
    .byte 0
socketDistance:
    .byte 0
probeRow:
    .byte 0
cellByte:
    .byte 0
linksToAdd:
    .byte 0
