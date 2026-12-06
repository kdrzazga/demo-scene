.encoding "screencode_upper"

.const MAX_SLABS = 8
.const MAX_SOCKETS = 24
.const NO_SLAB = $ff
.const KWH_DIAL_COUNT = 6
.const KWH_DIALS = SCREEN + SCREEN_COLUMNS + 9
.const DIAL_NEEDLE_UP = 0
.const DIAL_NEEDLE_RIGHT = 1
.const DIAL_NEEDLE_LEFT = 3
.const LIVE_WIRE_COLOR = YELLOW
.const DEAD_WIRE_COLOR = GREEN
.const LIVE_SOCKET_COLOR = MULTICOLOR + YELLOW
.const DEAD_SOCKET_COLOR = MULTICOLOR + RED
.const LEVEL_COMPLETE_FRAMES = 150
.const LEVEL_COMPLETE_MESSAGE_COLUMN = SCREEN_COLUMNS + 28

resetCircuitTables:
    lda #0
    sta slabCount
    sta socketCount
    sta levelCompleteTimer
    ldx #MAX_MAP_ROWS - 1
!row:
    sta rowConnectionRewarded,x
    dex
    bpl !row-
    lda #1
    sta wiresDirty
    rts

recordSlab:
    ldx slabCount
    cpx #MAX_SLABS
    bcs !full+
    lda slabTop
    sta slabTopRow,x
    lda slabBottom
    sta slabBottomRow,x
    lda slabLeft
    sta slabLeftColumn,x
    lda slabRight
    sta slabRightColumn,x
    lda #0
    sta slabSocketCount,x
    sta slabPoweredCount,x
    sta slabLit,x
    inc slabCount
!full:
    rts

recordSocket:
    sta recordedChar
    stx recordedRow
    cmp #CH_SOCKET_FLOOR
    beq !socket+
    cmp #CH_SOCKET_CEILING
    bne !done+
!socket:
    ldx socketCount
    cpx #MAX_SOCKETS
    bcs !done+
    lda recordedRow
    sta socketRows,x
    lda charColumn
    sta socketColumns,x
    inc socketCount
!done:
    ldx recordedRow
    lda recordedChar
    rts

assignSocketsToSlabs:
    ldy #0
!socket:
    cpy socketCount
    beq !done+
    ldx #0
!slab:
    cpx slabCount
    beq !noSlab+
    lda socketRows,y
    cmp slabTopRow,x
    bcc !nextSlab+
    lda slabBottomRow,x
    cmp socketRows,y
    bcc !nextSlab+
    lda socketColumns,y
    cmp slabLeftColumn,x
    bcc !nextSlab+
    lda slabRightColumn,x
    cmp socketColumns,y
    bcc !nextSlab+
    txa
    sta socketSlab,y
    inc slabSocketCount,x
    jmp !nextSocket+
!nextSlab:
    inx
    jmp !slab-
!noSlab:
    lda #NO_SLAB
    sta socketSlab,y
!nextSocket:
    iny
    jmp !socket-
!done:
    rts

checkCircuits:
    lda wiresDirty
    bne !check+
    rts
!check:
    lda #0
    sta wiresDirty
    ldx #0
!row:
    stx circuitRow
    jsr isRowComplete
    lda #0
    bcc !rowDead+
    jsr rewardConnectedRow
    lda #WIRE_LIVE
!rowDead:
    sta rowSocketLiveBit
    sta rowLiveBit
    ldy #FIRST_SLOT_COLUMN
!slot:
    sty circuitColumn
    ldx circuitRow
    jsr wireCellAt
    sta slotLinks
    and #LINKS_HORIZONTAL
    beq !nextSlot+
    jsr applyLiveState
    lda slotLinks
    and #LINK_NORTH
    beq !noNorthBranch+
    lda #DIRECTION_NORTH
    jsr applyLiveAlongBranch
!noNorthBranch:
    lda slotLinks
    and #LINK_SOUTH
    beq !nextSlot+
    lda #DIRECTION_SOUTH
    jsr applyLiveAlongBranch
!nextSlot:
    ldy circuitColumn
    iny
    cpy #LAST_SLOT_COLUMN + 1
    bne !slot-
    ldx circuitRow
    inx
    cpx #MAX_MAP_ROWS
    bne !row-
    jsr countPoweredSockets
    jsr updateLitSlabs
    jsr updateKwhDials
    jmp checkLevelComplete

isRowComplete:
    ldy #FIRST_SLOT_COLUMN
!slot:
    jsr wireCellAt
    and #LINKS_HORIZONTAL
    cmp #LINKS_HORIZONTAL
    bne !incomplete+
    iny
    cpy #LAST_SLOT_COLUMN + 1
    bne !slot-
    sec
    rts
!incomplete:
    clc
    rts

applyLiveAlongBranch:
    sta branchDirection
    lda circuitRow
    sta branchRow
!cell:
    ldx branchDirection
    lda branchRow
    clc
    adc directionRowDelta,x
    sta branchRow
    tax
    ldy circuitColumn
    jsr wireCellAt
    sta branchCell
    and #WIRE_LINKS
    beq !done+
    jsr applyLiveState
    lda branchCell
    and #WIRE_SOCKET
    beq !cell-
!done:
    rts

applyLiveState:
    stx liveCellRow
    jsr wireCellAt
    sta liveCellByte
    and #WIRE_SOCKET
    bne !socketBit+
    lda rowLiveBit
    jmp !bitChosen+
!socketBit:
    lda rowSocketLiveBit
!bitChosen:
    sta appliedLiveBit
    lda liveCellByte
    and #$ff - WIRE_LIVE
    ora appliedLiveBit
    sta (zpWireRow),y
    and #WIRE_SOCKET
    bne !socket+
    lda #DEAD_WIRE_COLOR
    ldx appliedLiveBit
    beq !color+
    lda #LIVE_WIRE_COLOR
    jmp !color+
!socket:
    lda #DEAD_SOCKET_COLOR
    ldx appliedLiveBit
    beq !color+
    lda #LIVE_SOCKET_COLOR
!color:
    ldx liveCellRow
    jmp setCellColor

countPoweredSockets:
    ldx #0
    lda #0
!clearSlab:
    cpx slabCount
    beq !slabsCleared+
    sta slabPoweredCount,x
    inx
    jmp !clearSlab-
!slabsCleared:
    sta poweredSocketTotal
    ldy #0
!socket:
    cpy socketCount
    beq !done+
    sty socketIndex
    ldx socketRows,y
    lda socketColumns,y
    tay
    jsr wireCellAt
    ldy socketIndex
    and #WIRE_LIVE
    beq !nextSocket+
    inc poweredSocketTotal
    ldx socketSlab,y
    cpx #NO_SLAB
    beq !nextSocket+
    inc slabPoweredCount,x
!nextSocket:
    iny
    jmp !socket-
!done:
    rts

rewardConnectedRow:
    ldx circuitRow
    lda rowConnectionRewarded,x
    bne !alreadyRewarded+
    lda #1
    sta rowConnectionRewarded,x
    lda #CONNECTED_LINE_POINTS_HUNDREDS
    jmp addScoreHundreds
!alreadyRewarded:
    rts

updateLitSlabs:
    ldx #0
!slab:
    cpx slabCount
    beq !done+
    ldy slabSocketCount,x
    beq !unlit+
    tya
    cmp slabPoweredCount,x
    bne !unlit+
    lda #1
    jmp !decided+
!unlit:
    lda #0
!decided:
    cmp slabLit,x
    beq !nextSlab+
    sta slabLit,x
    stx slabIndex
    tay
    lda #CH_SLAB_INSIDE
    cpy #0
    beq !fill+
    lda #ROOM_LIT_POINTS_HUNDREDS
    jsr addScoreHundreds
    ldx slabIndex
    lda #CH_SLAB_LIT
!fill:
    jsr fillSlabInterior
    ldx slabIndex
!nextSlab:
    inx
    jmp !slab-
!done:
    rts

fillSlabInterior:
    sta interiorChar
    lda slabTopRow,x
    sta interiorRow
    inc interiorRow
    lda slabBottomRow,x
    sta interiorLastRow
    lda slabLeftColumn,x
    sta interiorFirstColumn
    inc interiorFirstColumn
    lda slabRightColumn,x
    sta interiorEndColumn
!row:
    lda interiorRow
    cmp interiorLastRow
    bcs !done+
    ldy interiorFirstColumn
!column:
    ldx interiorRow
    lda interiorChar
    jsr drawCellChar
    iny
    cpy interiorEndColumn
    bne !column-
    inc interiorRow
    jmp !row-
!done:
    rts

updateKwhDials:
    ldx #0
!dial:
    lda #CH_SPACE
    cpx slabCount
    bcs !draw+
    lda #CH_DIAL + DIAL_NEEDLE_LEFT
    ldy slabPoweredCount,x
    beq !draw+
    tya
    cmp slabSocketCount,x
    lda #CH_DIAL + DIAL_NEEDLE_UP
    bcc !draw+
    lda #CH_DIAL + DIAL_NEEDLE_RIGHT
!draw:
    sta dialChar
    txa
    asl
    tay
    lda dialChar
    sta KWH_DIALS,y
    inx
    cpx #KWH_DIAL_COUNT
    bne !dial-
    rts

checkLevelComplete:
    lda levelCompleteTimer
    bne !done+
    lda socketCount
    beq !done+
    cmp poweredSocketTotal
    bne !done+
    lda #SOUND_POWER_ON
    jsr playEffect
    lda #LEVEL_COMPLETE_FRAMES
    sta levelCompleteTimer
    lda #BUILDING_POWERED_POINTS_HUNDREDS
    jsr addScoreHundreds
    lda #BUILDING_POWERED_POINTS
    jsr addScore
    ldx #levelCompleteMessageEnd - levelCompleteMessage - 1
!letter:
    lda levelCompleteMessage,x
    sta SCREEN + LEVEL_COMPLETE_MESSAGE_COLUMN,x
    lda #WHITE
    sta COLOR_RAM + LEVEL_COMPLETE_MESSAGE_COLUMN,x
    dex
    bpl !letter-
!done:
    rts

levelCompleteMessage:
    .text "POWER ON!"
levelCompleteMessageEnd:

slabCount:
    .byte 0
slabTopRow:
    .fill MAX_SLABS, 0
slabBottomRow:
    .fill MAX_SLABS, 0
slabLeftColumn:
    .fill MAX_SLABS, 0
slabRightColumn:
    .fill MAX_SLABS, 0
slabSocketCount:
    .fill MAX_SLABS, 0
slabPoweredCount:
    .fill MAX_SLABS, 0
slabLit:
    .fill MAX_SLABS, 0

socketCount:
    .byte 0
socketRows:
    .fill MAX_SOCKETS, 0
socketColumns:
    .fill MAX_SOCKETS, 0
socketSlab:
    .fill MAX_SOCKETS, 0

wiresDirty:
    .byte 0
levelCompleteTimer:
    .byte 0
poweredSocketTotal:
    .byte 0
recordedChar:
    .byte 0
recordedRow:
    .byte 0
circuitRow:
    .byte 0
circuitColumn:
    .byte 0
rowLiveBit:
    .byte 0
slotLinks:
    .byte 0
branchDirection:
    .byte 0
branchRow:
    .byte 0
branchCell:
    .byte 0
cellColor:
    .byte 0
socketIndex:
    .byte 0
slabIndex:
    .byte 0
interiorChar:
    .byte 0
interiorRow:
    .byte 0
interiorLastRow:
    .byte 0
interiorFirstColumn:
    .byte 0
interiorEndColumn:
    .byte 0
dialChar:
    .byte 0
liveCellRow:
    .byte 0
liveCellByte:
    .byte 0
appliedLiveBit:
    .byte 0
rowSocketLiveBit:
    .byte 0
rowConnectionRewarded:
    .fill MAX_MAP_ROWS, 0
