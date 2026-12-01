installRasterIrq:
    lda #<hudIrq
    sta $fffe
    lda #>hudIrq
    sta $ffff
    lda #<ignoreNmi
    sta $fffa
    lda #>ignoreNmi
    sta $fffb
    lda #RASTER_HUD_START
    sta $d012
    lda $d011
    and #%01111111
    sta $d011
    lda #%00000001
    sta $d01a
    sta $d019
    rts

hudIrq:
    pha
    lda #HUD_D011
    sta $d011
    lda #HUD_BACKGROUND
    sta $d021
    lda #<playIrq
    sta $fffe
    lda #>playIrq
    sta $ffff
    lda #RASTER_BEFORE_PLAY
    sta $d012
    lda #%00000001
    sta $d019
    pla
ignoreNmi:
    rti

playIrq:
    pha
    lda playD011
    sta $d011
    txa
    pha
    ldx #PLAY_BACKGROUND
    lda #RASTER_PLAY_START
!waitForPlayLine:
    cmp $d012
    bne !waitForPlayLine-
    stx $d021
    lda #<hudIrq
    sta $fffe
    lda #>hudIrq
    sta $ffff
    lda #RASTER_HUD_START
    sta $d012
    lda #%00000001
    sta $d019
    inc frameCounter
    pla
    tax
    pla
    rti

frameCounter:
    .byte 0
playD011:
    .byte HUD_D011

waitForFrame:
    lda frameCounter
!wait:
    cmp frameCounter
    beq !wait-
    rts
