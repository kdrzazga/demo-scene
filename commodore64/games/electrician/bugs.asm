.const BUG_SLOTS = 5
.const BUG_LIMIT = 3
.const FIRST_BUG_SPRITE = 1
.const BUG_SPRITE_MASK = %00111110
.const BUG_COLOR = GREEN
.const BUG_SPAWN_FRAMES = 180
.const BUG_BITE_FRAMES = 50
.const BUG_FRY_FRAMES = 40
.const BUG_KEEP_STRAIGHT_CHANCE = 170
.const BUG_SPRITE_X_SHIFT = SPRITE_X_OFFSET - 8
.const BUG_SPRITE_Y_SHIFT = SPRITE_Y_OFFSET - 7
.const BRANCH_SEARCH_REACH = 3
.const MAX_WIRE_ROWS = 8

.const HEADING_NORTH = 0
.const HEADING_EAST = 1
.const HEADING_SOUTH = 2
.const HEADING_WEST = 3

.const BUG_CRAWL = 0
.const BUG_BITE = 1
.const BUG_FRY = 2

resetBugs:
    ldx #BUG_SLOTS - 1
    lda #0
!slot:
    sta bugActive,x
    dex
    bpl !slot-
    lda #BUG_SPAWN_FRAMES
    sta bugSpawnTimer
    lda $d015
    and #$ff - BUG_SPRITE_MASK
    sta $d015
    lda $d01c
    ora #BUG_SPRITE_MASK
    sta $d01c
    jmp collectWireRows

collectWireRows:
    lda #0
    sta wireRowCount
    ldx #0
!slab:
    cpx slabCount
    beq !ground+
    lda slabTopRow,x
    cmp #3
    bcc !nextSlab+
    sec
    sbc #2
    jsr addWireRow
!nextSlab:
    inx
    jmp !slab-
!ground:
    lda groundRow
    sec
    sbc #2

addWireRow:
    ldy wireRowCount
    cpy #MAX_WIRE_ROWS
    bcs !full+
    sta wireRows,y
    inc wireRowCount
!full:
    rts

updateBugs:
    jsr spawnBugs
    ldx #BUG_SLOTS - 1
!bug:
    stx bugIndex
    lda bugActive,x
    beq !next+
    lda bugState,x
    cmp #BUG_CRAWL
    bne !notCrawling+
    jsr crawlBug
    jmp !draw+
!notCrawling:
    cmp #BUG_BITE
    bne !frying+
    jsr biteWire
    jmp !draw+
!frying:
    jsr fryBug
!draw:
    ldx bugIndex
    lda bugActive,x
    beq !next+
    jsr placeBugSprite
!next:
    ldx bugIndex
    dex
    bpl !bug-
    rts

spawnBugs:
    dec bugSpawnTimer
    bne !done+
    lda #BUG_SPAWN_FRAMES
    sta bugSpawnTimer
    ldx #BUG_SLOTS - 1
    ldy #0
!count:
    lda bugActive,x
    beq !free+
    iny
!free:
    dex
    bpl !count-
    cpy bugLimit
    bcs !done+
    ldx bugLimit
    dex
!findSlot:
    lda bugActive,x
    beq !spawn+
    dex
    bpl !findSlot-
!done:
    rts
!spawn:
    stx bugIndex
    lda viewTopRow
    sta bugRow,x
    lda #0
    sta bugProgress,x
    sta bugOnCeiling,x
    lda #BUG_CRAWL
    sta bugState,x
    lda #HEADING_SOUTH
    sta bugHeading,x
    jsr nextRandom
    ldx bugIndex
    and #1
    beq !rightWall+
    lda #FIRST_SLOT_COLUMN
    jmp !columnChosen+
!rightWall:
    lda #LAST_SLOT_COLUMN
!columnChosen:
    sta bugColumn,x
    lda #1
    sta bugActive,x
    lda #BUG_COLOR
    sta $d027 + FIRST_BUG_SPRITE,x
    lda $d015
    ora bugSpriteBits,x
    sta $d015
    rts

crawlBug:
    lda frameCounter
    and #1
    bne !done+
    inc bugProgress,x
    lda bugProgress,x
    cmp #8
    bne !done+
    lda #0
    sta bugProgress,x
    ldy bugHeading,x
    lda bugRow,x
    clc
    adc headingRowDelta,y
    sta bugRow,x
    lda bugColumn,x
    clc
    adc headingColumnDelta,y
    sta bugColumn,x
    jmp arriveAtCell
!done:
    rts

arriveAtCell:
    jsr chooseHeading
    jsr findSurface
    ldx bugIndex
    ldy bugColumn,x
    lda bugRow,x
    tax
    jsr wireCellAt
    ldx bugIndex
    sta bugCellByte
    and #WIRE_LINKS
    beq !done+
    lda bugCellByte
    and #WIRE_LIVE
    beq !bite+
    jmp startFry
!bite:
    lda #BUG_BITE
    sta bugState,x
    lda #BUG_BITE_FRAMES
    sta bugTimer,x
    lda #SOUND_BITE
    jsr playEffect
!done:
    rts

findSurface:
    ldx bugIndex
    lda #0
    sta bugOnCeiling,x
    ldy bugColumn,x
    lda bugRow,x
    tax
    inx
    jsr wireCellAt
    and #WIRE_SOLID | WIRE_SOCKET
    bne !done+
    ldx bugIndex
    ldy bugColumn,x
    lda bugRow,x
    tax
    dex
    jsr wireCellAt
    and #WIRE_SOLID | WIRE_SOCKET
    beq !done+
    ldx bugIndex
    lda #1
    sta bugOnCeiling,x
!done:
    ldx bugIndex
    rts

chooseHeading:
    lda #0
    sta candidateCount
    sta straightIsCandidate
    sta probeHeading
!heading:
    ldx bugIndex
    lda probeHeading
    eor #2
    cmp bugHeading,x
    beq !skip+
    ldy probeHeading
    lda bugColumn,x
    clc
    adc headingColumnDelta,y
    sta probeColumn
    lda bugRow,x
    clc
    adc headingRowDelta,y
    tax
    ldy probeColumn
    jsr wireCellAt
    and #WIRE_BUG_TRACK
    beq !skip+
    ldy candidateCount
    lda probeHeading
    sta headingCandidates,y
    inc candidateCount
    ldx bugIndex
    cmp bugHeading,x
    bne !skip+
    lda #1
    sta straightIsCandidate
!skip:
    inc probeHeading
    lda probeHeading
    cmp #4
    bne !heading-
    ldx bugIndex
    lda candidateCount
    bne !someWay+
    lda bugHeading,x
    eor #2
    sta bugHeading,x
    rts
!someWay:
    lda straightIsCandidate
    beq !pickRandom+
    jsr nextRandom
    cmp #BUG_KEEP_STRAIGHT_CHANCE
    bcc !keep+
!pickRandom:
    jsr nextRandom
    and #%00111111
!modulo:
    cmp candidateCount
    bcc !picked+
    sec
    sbc candidateCount
    jmp !modulo-
!picked:
    tay
    ldx bugIndex
    lda headingCandidates,y
    sta bugHeading,x
!keep:
    ldx bugIndex
    rts

biteWire:
    ldy bugColumn,x
    lda bugRow,x
    tax
    jsr wireCellAt
    ldx bugIndex
    and #WIRE_LIVE
    beq !stillDead+
    jmp startFry
!stillDead:
    dec bugTimer,x
    bne !done+
    lda #BUG_CRAWL
    sta bugState,x
    jsr cutWireUnderBug
    ldx bugIndex
!done:
    rts

cutWireUnderBug:
    ldy bugColumn,x
    sty biteColumn
    lda bugRow,x
    sta biteRow
    tax
    jsr wireCellAt
    and #LINKS_HORIZONTAL
    beq !branch+
    ldx biteRow
    ldy biteColumn
    jmp cutSlot
!branch:
    lda #DIRECTION_NORTH
    jsr findSlotAlongBranch
    bcs !cut+
    lda #DIRECTION_SOUTH
    jsr findSlotAlongBranch
    bcc !done+
!cut:
    ldx probeRow
    ldy biteColumn
    jmp cutSlot
!done:
    rts

findSlotAlongBranch:
    sta socketDirection
    lda biteRow
    sta probeRow
    lda #BRANCH_SEARCH_REACH
    sta branchStepsLeft
!probe:
    jsr advanceProbe
    ldx probeRow
    ldy biteColumn
    jsr wireCellAt
    sta cellByte
    and #WIRE_SOLID | WIRE_SOCKET
    bne !notFound+
    lda cellByte
    and #LINKS_HORIZONTAL
    bne !found+
    lda cellByte
    and #WIRE_LINKS
    beq !notFound+
    dec branchStepsLeft
    bne !probe-
!notFound:
    clc
    rts
!found:
    sec
    rts

startFry:
    lda #SOUND_FRY
    jsr playEffect
    lda #BUG_FRY
    sta bugState,x
    lda #BUG_FRY_FRAMES
    sta bugTimer,x
    jsr showZapAtBug
    ldx bugIndex
    rts

fryBug:
    lda bugTimer,x
    and #%00000100
    beq !white+
    lda #YELLOW
    jmp !color+
!white:
    lda #WHITE
!color:
    sta $d027 + FIRST_BUG_SPRITE,x
    dec bugTimer,x
    bne !done+
    lda #0
    sta bugActive,x
    lda bugSpriteBits,x
    eor #$ff
    and $d015
    sta $d015
    lda #FRIED_BUG_POINTS
    jsr addScore
    ldx bugIndex
!done:
    rts

placeBugSprite:
    lda bugState,x
    cmp #BUG_CRAWL
    bne !chewing+
    lda bugProgress,x
    lsr
    lsr
    jmp !phaseKnown+
!chewing:
    lda frameCounter
    lsr
    lsr
    lsr
!phaseKnown:
    and #1
    sta bugAnimationPhase
    lda bugHeading,x
    asl
    ora bugOnCeiling,x
    tay
    lda bugFrameBase,y
    clc
    adc bugAnimationPhase
    adc #SPRITE_POINTER_BASE
    sta SPRITE_POINTERS + FIRST_BUG_SPRITE,x
    lda #0
    sta bugPixelOffsetX
    sta bugPixelOffsetY
    ldy bugHeading,x
    cpy #HEADING_EAST
    bne !notEast+
    lda bugProgress,x
    sta bugPixelOffsetX
!notEast:
    cpy #HEADING_WEST
    bne !notWest+
    lda #0
    sec
    sbc bugProgress,x
    sta bugPixelOffsetX
!notWest:
    cpy #HEADING_SOUTH
    bne !notSouth+
    lda bugProgress,x
    sta bugPixelOffsetY
!notSouth:
    cpy #HEADING_NORTH
    bne !notNorth+
    lda #0
    sec
    sbc bugProgress,x
    sta bugPixelOffsetY
!notNorth:
    lda bugColumn,x
    sta bugSpriteXLow
    lda #0
    sta bugSpriteXHigh
    asl bugSpriteXLow
    rol bugSpriteXHigh
    asl bugSpriteXLow
    rol bugSpriteXHigh
    asl bugSpriteXLow
    rol bugSpriteXHigh
    lda bugPixelOffsetX
    clc
    adc #BUG_SPRITE_X_SHIFT
    clc
    adc bugSpriteXLow
    sta bugSpriteXLow
    lda #0
    adc bugSpriteXHigh
    sta bugSpriteXHigh
    lda bugRow,x
    sec
    sbc viewTopRow
    cmp #PLAY_ROWS
    bcc !visible+
    lda #0
    sta bugSpriteY
    jmp !yKnown+
!visible:
    asl
    asl
    asl
    clc
    adc fineScrollDown
    clc
    adc bugPixelOffsetY
    clc
    adc #BUG_SPRITE_Y_SHIFT
    sta bugSpriteY
!yKnown:
    txa
    asl
    tay
    lda bugSpriteY
    sta $d001 + FIRST_BUG_SPRITE * 2,y
    lda bugSpriteXLow
    sta $d000 + FIRST_BUG_SPRITE * 2,y
    lda bugSpriteXHigh
    and #1
    bne !highX+
    lda bugSpriteBits,x
    eor #$ff
    and $d010
    sta $d010
    rts
!highX:
    lda bugSpriteBits,x
    ora $d010
    sta $d010
    rts

checkBugTouchesPlayer:
    lda bugState,x
    cmp #BUG_FRY
    beq !safe+
    lda playerDyingTimer
    ora playerSafeTimer
    bne !safe+
    lda #PLAYER_CENTRE
    jsr columnAtOffset
    sta playerCentreColumn
    lda bugColumn,x
    sec
    sbc playerCentreColumn
    clc
    adc #1
    cmp #3
    bcs !safe+
    lda #2
    jsr rowAtOffset
    cmp bugRow,x
    beq !touching+
    bcs !safe+
    lda #PLAYER_HEIGHT - 2
    jsr rowAtOffset
    cmp bugRow,x
    bcc !safe+
!touching:
    jmp killPlayer
!safe:
    rts

cutSlot:
    stx cutRow
    sty cutColumn
    jsr wireCellAt
    sta cutLinks
    and #LINK_NORTH
    beq !noNorth+
    lda #DIRECTION_NORTH
    jsr cutBranch
!noNorth:
    lda cutLinks
    and #LINK_SOUTH
    beq !noSouth+
    lda #DIRECTION_SOUTH
    jsr cutBranch
!noSouth:
    ldx cutRow
    ldy cutColumn
    jsr wireCellAt
    and #$ff - WIRE_LINKS - WIRE_LIVE
    sta (zpWireRow),y
    jsr redrawWireCell
    lda #1
    sta wiresDirty
    rts

cutBranch:
    sta socketDirection
    lda cutRow
    sta probeRow
!cell:
    jsr advanceProbe
    ldx probeRow
    ldy cutColumn
    jsr wireCellAt
    sta cellByte
    and #WIRE_SOCKET
    bne !socket+
    lda cellByte
    and #WIRE_LINKS
    beq !done+
    lda cellByte
    and #$ff - WIRE_LINKS - WIRE_LIVE
    sta (zpWireRow),y
    jsr redrawWireCell
    jmp !cell-
!socket:
    lda cellByte
    and #$ff - WIRE_LINKS - WIRE_LIVE
    sta (zpWireRow),y
    lda #DEAD_SOCKET_COLOR
    jsr setCellColor
!done:
    rts

nextRandom:
    lda randomSeed
    asl
    bcc !noFeedback+
    eor #$1d
!noFeedback:
    eor frameCounter
    bne !keep+
    lda #$a5
!keep:
    sta randomSeed
    rts

bugFrameBase:
    .byte FRAME_BUG_CLIMB_UP, FRAME_BUG_CLIMB_UP
    .byte FRAME_BUG_FLOOR_RIGHT, FRAME_BUG_CEILING_RIGHT
    .byte FRAME_BUG_CLIMB_DOWN, FRAME_BUG_CLIMB_DOWN
    .byte FRAME_BUG_FLOOR_LEFT, FRAME_BUG_CEILING_LEFT

bugSpriteBits:
    .fill BUG_SLOTS, 1 << (FIRST_BUG_SPRITE + i)

bugActive:
    .fill BUG_SLOTS, 0
bugState:
    .fill BUG_SLOTS, 0
bugRow:
    .fill BUG_SLOTS, 0
bugColumn:
    .fill BUG_SLOTS, 0
bugHeading:
    .fill BUG_SLOTS, 0
bugProgress:
    .fill BUG_SLOTS, 0
bugOnCeiling:
    .fill BUG_SLOTS, 0
bugTimer:
    .fill BUG_SLOTS, 0

headingCandidates:
    .byte 0, 0, 0, 0
wireRows:
    .fill MAX_WIRE_ROWS, 0
wireRowCount:
    .byte 0
bugSpawnTimer:
    .byte 0
bugIndex:
    .byte 0
bugCellByte:
    .byte 0
bugSpriteY:
    .byte 0
bugSpriteXLow:
    .byte 0
bugSpriteXHigh:
    .byte 0
bugPixelOffsetX:
    .byte 0
bugPixelOffsetY:
    .byte 0
bugAnimationPhase:
    .byte 0
candidateCount:
    .byte 0
straightIsCandidate:
    .byte 0
probeHeading:
    .byte 0
probeColumn:
    .byte 0
playerCentreColumn:
    .byte 0
biteRow:
    .byte 0
biteColumn:
    .byte 0
branchStepsLeft:
    .byte 0
cutRow:
    .byte 0
cutColumn:
    .byte 0
cutLinks:
    .byte 0
randomSeed:
    .byte $5a
bugLimit:
    .byte BUG_LIMIT
