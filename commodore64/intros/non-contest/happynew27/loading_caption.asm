.macro DrawLoadingCaption(bitmap, screen) {
    ldx #112
!copyBitmap:
    lda loadingCaptionRow0 - 1,x
    sta bitmap + 6920 - 1,x
    dex
    bne !copyBitmap-
    ldx #14
    lda #$66
!paintScreen:
    sta screen + 865 - 1,x
    dex
    bne !paintScreen-
    ldx #112
!copyBitmap:
    lda loadingCaptionRow1 - 1,x
    sta bitmap + 7240 - 1,x
    dex
    bne !copyBitmap-
    ldx #14
    lda #$66
!paintScreen:
    sta screen + 905 - 1,x
    dex
    bne !paintScreen-
    ldx #112
!copyBitmap:
    lda loadingCaptionRow2 - 1,x
    sta bitmap + 7560 - 1,x
    dex
    bne !copyBitmap-
    ldx #14
    lda #$66
!paintScreen:
    sta screen + 945 - 1,x
    dex
    bne !paintScreen-
}
loadingCaptionRow0:
    .byte $00, $00, $a0, $a0, $a0, $a0, $a0, $a0, $00, $00, $00, $00, $00, $00, $00, $00
    .byte $00, $00, $0a, $0a, $0a, $a0, $a0, $a0, $00, $00, $00, $00, $00, $a0, $a0, $a0
    .byte $00, $00, $0a, $0a, $0a, $a0, $a0, $a0, $00, $00, $00, $00, $00, $a0, $a0, $a0
    .byte $00, $00, $aa, $aa, $aa, $a0, $a0, $a0, $00, $00, $00, $00, $00, $a0, $a0, $a0
    .byte $00, $00, $aa, $aa, $aa, $0a, $0a, $0a, $00, $00, $a0, $a0, $a0, $00, $00, $00
    .byte $00, $00, $a0, $a0, $a0, $aa, $aa, $aa, $00, $00, $0a, $0a, $0a, $0a, $0a, $0a
    .byte $00, $00, $00, $00, $00, $0a, $0a, $0a, $00, $00, $aa, $aa, $aa, $00, $00, $00
loadingCaptionRow1:
    .byte $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $00, $00, $00, $00, $00, $00, $00, $00
    .byte $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0
    .byte $a0, $a0, $a0, $aa, $aa, $aa, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0
    .byte $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0
    .byte $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $00, $00, $00, $00, $00, $00, $00, $00
    .byte $aa, $aa, $aa, $a0, $a0, $a0, $a0, $a0, $0a, $0a, $0a, $aa, $aa, $aa, $aa, $aa
    .byte $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $00, $00, $00, $0a, $0a, $0a, $0a, $0a
loadingCaptionRow2:
    .byte $a0, $a0, $a0, $a0, $aa, $aa, $aa, $00, $00, $00, $00, $00, $a0, $a0, $a0, $00
    .byte $a0, $a0, $a0, $a0, $0a, $0a, $0a, $00, $a0, $a0, $a0, $a0, $00, $00, $00, $00
    .byte $a0, $a0, $a0, $a0, $a0, $a0, $a0, $00, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $00
    .byte $a0, $a0, $a0, $a0, $aa, $aa, $aa, $00, $a0, $a0, $a0, $a0, $00, $00, $00, $00
    .byte $0a, $0a, $0a, $0a, $aa, $aa, $aa, $00, $00, $00, $00, $00, $a0, $a0, $a0, $00
    .byte $a0, $a0, $a0, $a0, $a0, $a0, $a0, $00, $aa, $0a, $0a, $0a, $0a, $0a, $0a, $00
    .byte $0a, $0a, $0a, $0a, $00, $00, $00, $00, $0a, $0a, $0a, $0a, $aa, $aa, $aa, $00
