#import "santa-text.asm"

.const COLOR_RAM = $d800
.const SCREEN = $4400
.const BITMAP = $6000
.const KOALA_SCREEN = BITMAP + 8000
.const KOALA_COLOR = KOALA_SCREEN + 1000
.const KOALA_BACKGROUND = KOALA_COLOR + 1000

.const WAIT_RASTER_LINE = 250

BasicUpstart2(start)

* = $0810 "Code"
start:
        sei
        jsr showPicture
        :TypedTextPrepareColors(santaText, SCREEN, COLOR_RAM)

typingLoop:
        jsr eraseText
        ldx #SANTA_START_DELAY_FRAMES
        jsr waitFrames
        jsr drawK
        ldx #SANTA_CHAR_DELAY_FRAMES
        jsr waitFrames
        jsr drawAmpersand
        ldx #SANTA_CHAR_DELAY_FRAMES
        jsr waitFrames
        jsr drawA
        ldx #SANTA_CHAR_DELAY_FRAMES
        jsr waitFrames
        jsr drawPlus
        ldx #SANTA_END_DELAY_FRAMES
        jsr waitFrames
        jmp typingLoop

waitFrames:
!:      lda $d012
        cmp #WAIT_RASTER_LINE
        bne !-
!:      lda $d012
        cmp #WAIT_RASTER_LINE
        beq !-
        dex
        bne waitFrames
        rts

showPicture:
        lda #$0b
        sta $d011
        ldx #0
!:
        .for (var i = 0; i < 4; i++) {
            lda KOALA_SCREEN + i * 250, x
            sta SCREEN + i * 250, x
            lda KOALA_COLOR + i * 250, x
            sta COLOR_RAM + i * 250, x
        }
        inx
        cpx #250
        bne !-
        lda KOALA_BACKGROUND
        sta $d021
        lda #BLACK
        sta $d020
        lda $dd00
        and #%11111100
        ora #%00000010
        sta $dd00
        lda #$18
        sta $d018
        sta $d016
        lda #$3b
        sta $d011
        rts

drawK:
        :TypedTextDrawGlyph(santaText, 0, BITMAP)
        rts

drawAmpersand:
        :TypedTextDrawGlyph(santaText, 1, BITMAP)
        rts

drawA:
        :TypedTextDrawGlyph(santaText, 2, BITMAP)
        rts

drawPlus:
        :TypedTextDrawGlyph(santaText, 3, BITMAP)
        rts

eraseText:
        :TypedTextErase(santaText, BITMAP)
        rts
codeEnd:

.assert "Code must end below the screen", codeEnd <= SCREEN, true
.assert "Picture must load at the bitmap", santaPicture.uget(0) + santaPicture.uget(1) * 256 == BITMAP, true

* = BITMAP "Picture"
        .fill santaPicture.getSize() - 2, santaPicture.uget(i + 2)
