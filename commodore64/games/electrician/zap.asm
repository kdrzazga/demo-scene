.const ZAP_SPRITE = 7
.const ZAP_SPRITE_BIT = 1 << ZAP_SPRITE
.const ZAP_SIGN_FRAMES = 100

resetZap:
    lda #0
    sta zapSignTimer
    lda $d01c
    and #$ff - ZAP_SPRITE_BIT
    sta $d01c
    lda #SPRITE_POINTER_BASE + FRAME_ZAP_SIGN
    sta SPRITE_POINTERS + ZAP_SPRITE
    jmp hideZapSign

updateZap:
    lda zapSignTimer
    beq !done+
    dec zapSignTimer
    beq hideZapSign
    lda frameCounter
    and #%00000100
    beq !white+
    lda #YELLOW
    jmp !color+
!white:
    lda #WHITE
!color:
    sta $d027 + ZAP_SPRITE
!done:
    rts

showZapAtBug:
    txa
    asl
    tay
    lda $d000 + FIRST_BUG_SPRITE * 2,y
    sta $d000 + ZAP_SPRITE * 2
    lda $d001 + FIRST_BUG_SPRITE * 2,y
    sta $d001 + ZAP_SPRITE * 2
    lda $d010
    and bugSpriteBits,x
    beq !lowX+
    lda $d010
    ora #ZAP_SPRITE_BIT
    jmp !storeHighX+
!lowX:
    lda $d010
    and #$ff - ZAP_SPRITE_BIT
!storeHighX:
    sta $d010
    lda #ZAP_SIGN_FRAMES
    sta zapSignTimer
    lda $d015
    ora #ZAP_SPRITE_BIT
    sta $d015
    rts

hideZapSign:
    lda $d015
    and #$ff - ZAP_SPRITE_BIT
    sta $d015
    rts

zapSignTimer:
    .byte 0
