.filenamespace anniversary

resetScroller:
    ldx #0
    stx visibleBuffer
    stx backBufferReady
    stx volumeStepFramesLeft
    stx blankRowsLeft
    stx messageFinished
    lda #FULL_VOLUME
    sta volume
    lda #FRAMES_PER_PIXEL
    sta framesUntilPixel
    lda startWithMath
    bne !fineScrollChosen+
    ldx #MAX_FINE_SCROLL
!fineScrollChosen:
    stx fineScroll
    rts

startWithMath: .byte 0
