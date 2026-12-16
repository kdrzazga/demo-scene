.const TOP_RASTER = 16

installIrq:
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #<topIrq
    sta $fffe
    lda #>topIrq
    sta $ffff
    lda #<ignoreNmi
    sta $fffa
    lda #>ignoreNmi
    sta $fffb
    lda #TOP_RASTER
    sta $d012
    lda #D011_TEXT
    sta $d011
    lda #%00000001
    sta $d01a
    sta $d019
    rts

topIrq:
    pha
    txa
    pha
    lda topD011
    sta $d011
    lda topD018
    sta $d018
    lda topBackground
    sta $d021
    inc frameCounter
    lda splitRaster
    beq !noSplit+
    sec
    sbc #1
    sta $d012
    lda #<splitIrq
    sta $fffe
    lda #>splitIrq
    sta $ffff
!noSplit:
    lda #%00000001
    sta $d019
    pla
    tax
    pla
ignoreNmi:
    rti

splitIrq:
    pha
    txa
    pha
    lda splitRaster
!waitForLine:
    cmp $d012
    bne !waitForLine-
    ldx #9
!delay:
    dex
    bne !delay-
    lda #D011_TEXT
    sta $d011
    lda #D018_TEXT
    sta $d018
    lda #BLACK
    sta $d021
    lda #<topIrq
    sta $fffe
    lda #>topIrq
    sta $ffff
    lda #TOP_RASTER
    sta $d012
    lda #%00000001
    sta $d019
    pla
    tax
    pla
    rti

setTextLayout:
    lda #D011_TEXT
    sta topD011
    lda #D018_TEXT
    sta topD018
    lda #BLACK
    sta topBackground
    lda #0
    sta splitRaster
    rts

setSplitLayout:
    asl
    asl
    asl
    clc
    adc #50
    sta pendingSplit
    jsr waitForFrame
    lda #D011_BITMAP
    sta topD011
    lda #D018_BITMAP
    sta topD018
    lda bitmapBackground
    sta topBackground
    lda pendingSplit
    sta splitRaster
    rts

waitForFrame:
    lda frameCounter
!wait:
    cmp frameCounter
    beq !wait-
    rts

waitFrames:
    pha
    jsr waitForFrame
    pla
    sec
    sbc #1
    bne waitFrames
    rts

frameCounter:
    .byte 0
topD011:
    .byte D011_TEXT
topD018:
    .byte D018_TEXT
topBackground:
    .byte BLACK
splitRaster:
    .byte 0
pendingSplit:
    .byte 0
bitmapBackground:
    .byte BLACK
