.const ALPHABET_BITMAP = $2000
.const ALPHABET_SCREEN = $0400
.const ALPHABET_CODE_START = $4000

.const BORDER = $d020
.const SCREEN_CONTROL = $d011
.const HORIZONTAL_CONTROL = $d016
.const MEMORY_SETUP = $d018
.const HIRES_BITMAP_MODE = $3b
.const SINGLE_COLOR_40_COLUMNS = $08
.const SCREEN_0400_BITMAP_2000 = $18
.const BITMAP_PAGES = 32
.const SCREEN_PAGES = 4

.const CAPTION = @"COMMODORE\n64"

BasicUpstart2(start)

*=ALPHABET_CODE_START "Alphabet"
#import "alphabet.asm"

.const BLACK_INK_ON_PAPER = BLACK << 4 | ALPHABET_PAPER

*=$0810 "Code"
start:
    sei
    lda #ALPHABET_PAPER
    sta BORDER

    lda #>ALPHABET_BITMAP
    sta clearBitmapPage + 2
    lda #0
    ldx #BITMAP_PAGES
    ldy #0
clearBitmapPage:
    sta ALPHABET_BITMAP,y
    iny
    bne clearBitmapPage
    inc clearBitmapPage + 2
    dex
    bne clearBitmapPage

    lda #>ALPHABET_SCREEN
    sta paintScreenPage + 2
    lda #BLACK_INK_ON_PAPER
    ldx #SCREEN_PAGES
paintScreenPage:
    sta ALPHABET_SCREEN,y
    iny
    bne paintScreenPage
    inc paintScreenPage + 2
    dex
    bne paintScreenPage

    lda #HIRES_BITMAP_MODE
    sta SCREEN_CONTROL
    lda #SINGLE_COLOR_40_COLUMNS
    sta HORIZONTAL_CONTROL
    lda #SCREEN_0400_BITMAP_2000
    sta MEMORY_SETUP

    DrawAlphabetCaption(caption, alphabetCenteredRow(CAPTION))
    cli
idle:
    jmp idle

caption:
    AlphabetCaptionText(CAPTION)
