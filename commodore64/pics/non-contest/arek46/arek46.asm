#import "logo.asm"

.var music = LoadSid("hb.sid")

.const ALPHABET_BITMAP = $2000
.const ALPHABET_SCREEN = $0400
.const KOALA_LOAD = $6000
.const KOALA_BITMAP = KOALA_LOAD
.const KOALA_SCREEN_DATA = KOALA_LOAD + 8000
.const KOALA_COLOR_DATA = KOALA_LOAD + 9000
.const KOALA_BACKGROUND = KOALA_LOAD + 10000
.const PICTURE_SCREEN = $5c00
.const SPRITE_DATA = $5000
.const SPRITE_POINTERS = PICTURE_SCREEN + $3f8
.const SPRITE_FIRST_POINTER = (SPRITE_DATA - $4000) / 64
.const ALPHABET_CODE = $8800
.const COLOR_RAM = $d800

.const IRQ_VECTOR = $0314
.const IRQ_EXIT = $ea81
.const RASTER_LINE = 251
.const MEMORY_BASIC_OFF = $36

.const VIC_BANK_0 = %11
.const VIC_BANK_1 = %10
.const TEXT_MEMORY_SETUP = $18
.const PICTURE_MEMORY_SETUP = ((PICTURE_SCREEN - $4000) / $400) << 4 | %1000
.const BITMAP_MODE = $3b
.const HIRES = $08
.const MULTICOLOR = $18

.const FRAMES_PER_LETTER = 15
.const TEXT_HOLD_FRAMES = 100
.const BLACK_ON_BLACK = $00
.const INK_FOR_BLACK_GLYPHS = WHITE

.const TYPED_LINES = List().add("KOMEK", "LEVEL", "46").lock()

.const LOGO_COLUMN_WIDTH = 24
.const LOGO_ROW_HEIGHT = 21
.const LOGO_WIDTH = KNA_SPRITE_COLUMNS * LOGO_COLUMN_WIDTH
.const LOGO_VISIBLE_HEIGHT = knaVisibleRows()
.const LOGO_FIRST_LEFT = 24
.const LOGO_LAST_LEFT = 24 + 320 - LOGO_WIDTH
.const LOGO_TOP = 50
.const LOGO_BOTTOM = 50 + 200 - LOGO_VISIBLE_HEIGHT
.const LOGO_PATH_STEPS = 170
.const PICTURE_FRAMES = 2 * LOGO_PATH_STEPS
.const LOGO_CORNER_RADIUS = 40
.const LOGO_TOP_RUN_LENGTH = LOGO_LAST_LEFT - LOGO_CORNER_RADIUS - LOGO_FIRST_LEFT
.const LOGO_CORNER_LENGTH = PI * LOGO_CORNER_RADIUS / 2
.const LOGO_DIVE_LENGTH = LOGO_BOTTOM - LOGO_TOP - LOGO_CORNER_RADIUS
.const LOGO_PATH_LENGTH = LOGO_TOP_RUN_LENGTH + LOGO_CORNER_LENGTH + LOGO_DIVE_LENGTH

.const LOGO_SHOULDER_LIFT = 22
.const LOGO_PARK_LEFT = LOGO_LAST_LEFT
.const LOGO_PARK_TOP = LOGO_BOTTOM - LOGO_SHOULDER_LIFT
.const LOGO_PARK_STEP = LOGO_PATH_STEPS
.const KEYBOARD_COLUMNS = $dc00
.const KEYBOARD_ROWS = $dc01
.const KEY_P_COLUMN = %11011111
.const KEY_P_ROW = %00000010
.const KEYBOARD_IDLE = $7f

.function smoothStep(t) { .return t * t * (3 - 2 * t) }
.function logoDistance(step) { .return LOGO_PATH_LENGTH * smoothStep(step / (LOGO_PATH_STEPS - 1)) }
.function logoCornerAngle(distance) { .return (distance - LOGO_TOP_RUN_LENGTH) / LOGO_CORNER_RADIUS }
.function logoPathLeft(step) {
    .if (step == LOGO_PARK_STEP) .return LOGO_PARK_LEFT
    .var distance = logoDistance(step)
    .if (distance <= LOGO_TOP_RUN_LENGTH) .return round(LOGO_FIRST_LEFT + distance)
    .if (distance <= LOGO_TOP_RUN_LENGTH + LOGO_CORNER_LENGTH) .return round(LOGO_LAST_LEFT - LOGO_CORNER_RADIUS + LOGO_CORNER_RADIUS * sin(logoCornerAngle(distance)))
    .return LOGO_LAST_LEFT
}
.function logoPathTop(step) {
    .if (step == LOGO_PARK_STEP) .return LOGO_PARK_TOP
    .var distance = logoDistance(step)
    .if (distance <= LOGO_TOP_RUN_LENGTH) .return LOGO_TOP
    .if (distance <= LOGO_TOP_RUN_LENGTH + LOGO_CORNER_LENGTH) .return round(LOGO_TOP + LOGO_CORNER_RADIUS - LOGO_CORNER_RADIUS * cos(logoCornerAngle(distance)))
    .return round(LOGO_TOP + LOGO_CORNER_RADIUS + distance - LOGO_TOP_RUN_LENGTH - LOGO_CORNER_LENGTH)
}

.function typedLetters() {
    .var letters = List()
    .var top = floor((ALPHABET_SCREEN_ROWS - TYPED_LINES.size() * ALPHABET_GLYPH_CELL_ROWS) / 2)
    .for (var line = 0; line < TYPED_LINES.size(); line++) {
        .var text = TYPED_LINES.get(line)
        .var column = floor((ALPHABET_SCREEN_COLUMNS - alphabetLineCellWidth(text)) / 2)
        .for (var index = 0; index < text.size(); index++) {
            .var code = alphabetCode(text.charAt(index))
            .eval letters.add(List().add(column, code, top + line * ALPHABET_GLYPH_CELL_ROWS))
            .eval column = column + ALPHABET_GLYPH_CELL_WIDTHS.get(code - 1)
        }
    }
    .return letters
}

* = ALPHABET_CODE "Alphabet"
#import "../../../intros/non-contest/happynew27/alphabet.asm"
.assert "Alphabet must end before the I/O area", * <= $d000, true

.var letters = typedLetters()
.const TYPED_LETTER_COUNT = letters.size()

BasicUpstart2(start)

* = $0810 "Code"
start:
        sei
        lda #MEMORY_BASIC_OFF
        sta $01
        lda #BLACK
        sta $d020
        sta $d021
        lda #0
        sta $d015
        jsr darkenGlyphPaper
        jsr preparePicture
        lda #0
        jsr music.init
        lda #$7f
        sta $dc0d
        lda $dc0d
        lda #<frameInterrupt
        sta IRQ_VECTOR
        lda #>frameInterrupt
        sta IRQ_VECTOR + 1
        lda #RASTER_LINE
        sta $d012
        lda #BITMAP_MODE
        sta $d011
        lda #1
        sta $d01a
        sta $d019
        cli

demoLoop:
        jsr showTextScreen
        lda #0
        sta typedLetter
typeNextLetter:
        ldx typedLetter
        jsr drawTypedLetter
        lda #<FRAMES_PER_LETTER
        ldy #>FRAMES_PER_LETTER
        jsr waitFrames
        inc typedLetter
        lda typedLetter
        cmp #TYPED_LETTER_COUNT
        bne typeNextLetter
        lda #<TEXT_HOLD_FRAMES
        ldy #>TEXT_HOLD_FRAMES
        jsr waitFrames
        jsr showPicture
        lda #<PICTURE_FRAMES
        ldy #>PICTURE_FRAMES
        jsr waitFrames
        jmp demoLoop

frameInterrupt:
        lda #1
        sta $d019
        jsr music.play
        inc frameCounter
        bne !+
        inc frameCounter + 1
!:
        lda pictureShown
        beq !+
        lda logoParked
        bne !+
        jsr parkLogoOnKeyP
        lda logoParked
        bne !+
        jsr moveLogo
!:
        jmp IRQ_EXIT

parkLogoOnKeyP:
        lda #KEY_P_COLUMN
        sta KEYBOARD_COLUMNS
        lda KEYBOARD_ROWS
        ldx #KEYBOARD_IDLE
        stx KEYBOARD_COLUMNS
        and #KEY_P_ROW
        bne !+
        lda #1
        sta logoParked
        lda #LOGO_PARK_STEP
        sta logoStep
        jsr placeLogo
!:
        rts

moveLogo:
        lda logoForward
        beq returning
        inc logoStep
        lda logoStep
        cmp #LOGO_PATH_STEPS
        bne placeLogo
        dec logoStep
        lda #0
        sta logoForward
        jmp placeLogo
returning:
        lda logoStep
        beq placeLogo
        dec logoStep

placeLogo:
        ldx logoStep
        lda logoPathTops, x
        .for (var sprite = 0; sprite < KNA_SPRITE_COLUMNS; sprite++) {
            sta $d001 + sprite * 2
        }
        clc
        adc #LOGO_ROW_HEIGHT
        .for (var sprite = KNA_SPRITE_COLUMNS; sprite < KNA_SPRITE_COUNT; sprite++) {
            sta $d001 + sprite * 2
        }
        lda #0
        sta logoHighBits
        .for (var column = 0; column < KNA_SPRITE_COLUMNS; column++) {
            lda logoPathLeftsLow, x
            clc
            adc #column * LOGO_COLUMN_WIDTH
            sta $d000 + column * 2
            sta $d000 + (column + KNA_SPRITE_COLUMNS) * 2
            lda logoPathLeftsHigh, x
            adc #0
            beq !+
            lda logoHighBits
            ora #(1 << column) | (1 << (column + KNA_SPRITE_COLUMNS))
            sta logoHighBits
!:
        }
        lda logoHighBits
        sta $d010
        rts

waitFrames:
        clc
        adc frameCounter
        sta waitTarget
        tya
        adc frameCounter + 1
        sta waitTarget + 1
!:
        lda frameCounter
        cmp waitTarget
        bne !-
        lda frameCounter + 1
        cmp waitTarget + 1
        bne !-
        rts

waitNextFrame:
        lda frameCounter
!:
        cmp frameCounter
        beq !-
        rts

showTextScreen:
        jsr waitNextFrame
        lda #0
        sta pictureShown
        sta $d015
        ldx #0
        lda #BLACK_ON_BLACK
!:
        .for (var page = 0; page < 4; page++) {
            sta ALPHABET_SCREEN + page * 256, x
        }
        inx
        bne !-
        lda $dd00
        and #%11111100
        ora #VIC_BANK_0
        sta $dd00
        lda #TEXT_MEMORY_SETUP
        sta $d018
        lda #HIRES
        sta $d016
        lda #BLACK
        sta $d021
        lda #>ALPHABET_BITMAP
        sta clearBitmapPage + 2
        lda #0
        ldx #>8192
        ldy #0
clearBitmapPage:
        sta ALPHABET_BITMAP, y
        iny
        bne clearBitmapPage
        inc clearBitmapPage + 2
        dex
        bne clearBitmapPage
        rts

showPicture:
        jsr waitNextFrame
        lda KOALA_BACKGROUND
        sta $d021
        lda $dd00
        and #%11111100
        ora #VIC_BANK_1
        sta $dd00
        lda #PICTURE_MEMORY_SETUP
        sta $d018
        lda #MULTICOLOR
        sta $d016
        lda #0
        sta logoStep
        sta logoParked
        lda #1
        sta logoForward
        jsr placeLogo
        lda #1
        sta pictureShown
        lda #$ff
        sta $d015
        rts

drawTypedLetter:
        lda typedTextLow, x
        sta ALPHABET_TEXT_POINTER
        lda typedTextHigh, x
        sta ALPHABET_TEXT_POINTER + 1
        lda typedRows, x
        sta alphabetCursorRow
        jmp drawAlphabetCaption

darkenGlyphPaper:
        ldx #ALPHABET_CHARACTERS.size() - 1
!:
        lda alphabetGlyphColors, x
        and #$f0
        bne !+
        lda #INK_FOR_BLACK_GLYPHS << 4
!:
        sta alphabetGlyphColors, x
        dex
        bpl !--
        rts

preparePicture:
        ldx #0
!:
        .for (var page = 0; page < 4; page++) {
            lda KOALA_SCREEN_DATA + page * 250, x
            sta PICTURE_SCREEN + page * 250, x
            lda KOALA_COLOR_DATA + page * 250, x
            sta COLOR_RAM + page * 250, x
        }
        inx
        cpx #250
        bne !-
        lda #KNA_SHARED_COLOR_1
        sta $d025
        lda #KNA_SHARED_COLOR_2
        sta $d026
        lda #$ff
        sta $d01c
        lda #0
        sta $d017
        sta $d01d
        sta $d01b
        .for (var sprite = 0; sprite < KNA_SPRITE_COUNT; sprite++) {
            lda #SPRITE_FIRST_POINTER + sprite
            sta SPRITE_POINTERS + sprite
            lda #KNA_SPRITE_COLOR
            sta $d027 + sprite
        }
        rts

frameCounter:   .word 0
waitTarget:     .word 0
typedLetter:    .byte 0
pictureShown:   .byte 0
logoStep:       .byte 0
logoForward:    .byte 0
logoHighBits:   .byte 0
logoParked:     .byte 0

logoPathTops:
        .fill LOGO_PATH_STEPS + 1, logoPathTop(i)
logoPathLeftsLow:
        .fill LOGO_PATH_STEPS + 1, <logoPathLeft(i)
logoPathLeftsHigh:
        .fill LOGO_PATH_STEPS + 1, >logoPathLeft(i)

typedTextLow:
        .for (var i = 0; i < letters.size(); i++) { .byte <(typedTexts + i * 3) }
typedTextHigh:
        .for (var i = 0; i < letters.size(); i++) { .byte >(typedTexts + i * 3) }
typedRows:
        .for (var i = 0; i < letters.size(); i++) { .byte letters.get(i).get(2) }
typedTexts:
        .for (var i = 0; i < letters.size(); i++) { .byte letters.get(i).get(0), letters.get(i).get(1), ALPHABET_TEXT_END }

.assert "Code must end before the music", * <= music.location, true

* = music.location "Music"
        .fill music.size, music.getData(i)

* = SPRITE_DATA "Sprites"
        :KnaSprites()

* = KOALA_LOAD "Picture"
        .import binary "arek46.kla", 2

