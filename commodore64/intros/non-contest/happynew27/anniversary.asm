.const ALPHABET_BITMAP = $6000
.const ALPHABET_SCREEN = $4400

.filenamespace anniversary

.const SECOND_BUFFER_OFFSET = $40
.const SECOND_BITMAP = ALPHABET_BITMAP + SECOND_BUFFER_OFFSET * 256
.const SECOND_SCREEN = ALPHABET_SCREEN + SECOND_BUFFER_OFFSET * 256

.const BORDER = $d020
.const SCREEN_CONTROL = $d011
.const RASTER = $d012
.const HORIZONTAL_CONTROL = $d016
.const MEMORY_SETUP = $d018
.const INTERRUPT_STATUS = $d019
.const INTERRUPT_ENABLE = $d01a
.const CIA1_INTERRUPT_CONTROL = $dc0d
.const CIA2_BANK_SELECT = $dd00
.const IRQ_VECTOR = $0314
.const IRQ_EXIT = $ea81
.const SID_VOLUME = $d418
.const RESET_VECTOR = $fffc
.const PROCESSOR_PORT = $01
.const RAM_UNDER_BASIC_KERNAL_AND_IO = $36

.const DISPLAY_OFF = 0
.const BITMAP_24_ROWS_MODE = $30
.const MAX_FINE_SCROLL = 7
.const FRAMES_PER_PIXEL = 2
.const FRAMES_PER_SECOND = 50
.const DELAY_BEFORE_MATH_FRAMES = 1 * FRAMES_PER_SECOND
.const FADE_BEFORE_RESET_FRAMES = 5 * FRAMES_PER_SECOND
.const FULL_VOLUME = 15
.const FADED_VOLUME = floor(FULL_VOLUME * 10 / 100)
.const LOWPASS_FILTER = $10
.const FRAMES_PER_VOLUME_STEP = floor(FADE_BEFORE_RESET_FRAMES / (FULL_VOLUME - FADED_VOLUME))
.const SINGLE_COLOR_40_COLUMNS = $08
.const SCREEN_0400_BITMAP_2000_IN_BANK = $18
.const BANK_BITS_MASK = %11111100
.const FIRST_BUFFER_BANK = %10
.const SECOND_BUFFER_BANK = %01
.const CIA_INTERRUPTS_OFF = $7f
.const RASTER_INTERRUPT_ON = $01
.const SCROLL_RASTER_LINE = $fb
.const BITMAP_PAGES = 32
.const SCREEN_PAGES = 4
.const BITMAP_ROW_BYTES = 320
.const HALF_BITMAP_ROW_BYTES = BITMAP_ROW_BYTES / 2
.const SCREEN_ROW_BYTES = 40
.const BOTTOM_ROW = 24
.const ROWS_TO_CLEAR_SCREEN = 25

.const MESSAGE = @"YEAR 2027\nIS ALSO A\n45 TH\nJUBILEE\nOF OUR\nBELOVED\nCOMMODORE\n64\n\nLET US\nENJOY AND\nCELEBRATE\n\nKUDOZ TO\nCREATORS\n\nAL\nCHARPENTIER\nBOB\nYANNES\nCHUCK\nWINTERBLE\nAND\nOTHERS"

.var music = LoadSid("Aspiration.sid")

#if SINGLE_FILE
*=ANNIVERSARY_CODE "Anniversary"
#else
BasicUpstart2(start)
*=music.location "Music"
    .fill music.size, music.getData(i)
*=music.location + music.size "Anniversary"
#endif
entry:
    jmp start
#import "alphabet.asm"

.macro FillPages(firstAddress, pages, value) {
    lda #>firstAddress
    sta !store+ + 2
    lda #value
    ldx #pages
    ldy #0
!store:
    sta firstAddress,y
    iny
    bne !store-
    inc !store- + 2
    dex
    bne !store-
}

.macro ShiftRowsUp(fromBitmap, fromScreen, toBitmap, toScreen) {
    .for (var row = 0; row < BOTTOM_ROW; row++) {
        ldx #HALF_BITMAP_ROW_BYTES
    !copyBitmap:
        lda fromBitmap + (row + 1) * BITMAP_ROW_BYTES - 1,x
        sta toBitmap + row * BITMAP_ROW_BYTES - 1,x
        lda fromBitmap + (row + 1) * BITMAP_ROW_BYTES + HALF_BITMAP_ROW_BYTES - 1,x
        sta toBitmap + row * BITMAP_ROW_BYTES + HALF_BITMAP_ROW_BYTES - 1,x
        dex
        bne !copyBitmap-
        ldx #SCREEN_ROW_BYTES
    !copyScreen:
        lda fromScreen + (row + 1) * SCREEN_ROW_BYTES - 1,x
        sta toScreen + row * SCREEN_ROW_BYTES - 1,x
        dex
        bne !copyScreen-
    }
    ldx #HALF_BITMAP_ROW_BYTES
    lda #0
!clearBitmap:
    sta toBitmap + BOTTOM_ROW * BITMAP_ROW_BYTES - 1,x
    sta toBitmap + BOTTOM_ROW * BITMAP_ROW_BYTES + HALF_BITMAP_ROW_BYTES - 1,x
    dex
    bne !clearBitmap-
    ldx #SCREEN_ROW_BYTES
    lda #ALPHABET_PAPER
!clearScreen:
    sta toScreen + BOTTOM_ROW * SCREEN_ROW_BYTES - 1,x
    dex
    bne !clearScreen-
    rts
}

start:
    sei
    lda #RAM_UNDER_BASIC_KERNAL_AND_IO
    sta PROCESSOR_PORT
    lda #DISPLAY_OFF
    sta SCREEN_CONTROL
    lda #ALPHABET_PAPER
    sta BORDER
    lda #music.startSong - 1
    jsr music.init
    lda #CIA_INTERRUPTS_OFF
    sta CIA1_INTERRUPT_CONTROL
    lda CIA1_INTERRUPT_CONTROL
    lda #<musicInterrupt
    sta IRQ_VECTOR
    lda #>musicInterrupt
    sta IRQ_VECTOR + 1
    lda #SCROLL_RASTER_LINE
    sta RASTER
    lda #RASTER_INTERRUPT_ON
    sta INTERRUPT_ENABLE
    asl INTERRUPT_STATUS
    cli
    FillPages(ALPHABET_BITMAP, BITMAP_PAGES, 0)
    FillPages(SECOND_BITMAP, BITMAP_PAGES, 0)
    FillPages(ALPHABET_SCREEN, SCREEN_PAGES, ALPHABET_PAPER)
    FillPages(SECOND_SCREEN, SCREEN_PAGES, ALPHABET_PAPER)

    jsr resetScroller
    jsr showVisibleBuffer
    lda #BITMAP_24_ROWS_MODE | MAX_FINE_SCROLL
    sta SCREEN_CONTROL
    lda #SINGLE_COLOR_40_COLUMNS
    sta HORIZONTAL_CONTROL
    lda #SCREEN_0400_BITMAP_2000_IN_BANK
    sta MEMORY_SETUP

    jsr startMessage
    sei
    lda #<scrollInterrupt
    sta IRQ_VECTOR
    lda #>scrollInterrupt
    sta IRQ_VECTOR + 1
    cli
    lda startWithMath
    beq prepareBackBuffer
    jmp playMath

prepareBackBuffer:
    lda visibleBuffer
    bne !secondVisible+
    jsr shiftFirstIntoSecond
    lda #SECOND_BUFFER_OFFSET
    jmp !drawRow+
!secondVisible:
    jsr shiftSecondIntoFirst
    lda #0
!drawRow:
    sta alphabetBufferOffset
    jsr drawNextMessageRow
    lda #1
    sta backBufferReady
!waitForSwap:
    lda backBufferReady
    bne !waitForSwap-
    lda messageFinished
    beq prepareBackBuffer
    lda blankRowsLeft
    bne prepareBackBuffer
    ldx #DELAY_BEFORE_MATH_FRAMES
    jsr waitFrames
playMath:
    jsr showMath
    lda #FRAMES_PER_VOLUME_STEP
    sta volumeStepFramesLeft
    ldx #FADE_BEFORE_RESET_FRAMES
    jsr waitFrames
    sei
    lda #0
    sta SID_VOLUME
    jmp (RESET_VECTOR)

drawNextMessageRow:
    lda blankRowsLeft
    beq !messageRow+
    dec blankRowsLeft
    rts
!messageRow:
    lda messageLineStart
    sta ALPHABET_TEXT_POINTER
    lda messageLineStart + 1
    sta ALPHABET_TEXT_POINTER + 1
    lda messageGlyphSlice
    sta alphabetGlyphSlice
    lda #BOTTOM_ROW
    sta alphabetSliceScreenRow
    jsr drawAlphabetLineSlice
    inc messageGlyphSlice
    lda messageGlyphSlice
    cmp #ALPHABET_GLYPH_CELL_ROWS
    bne !done+
    lda #0
    sta messageGlyphSlice
    ldy #0
    lda (ALPHABET_TEXT_POINTER),y
    beq !messageEnd+
    jsr advanceAlphabetText
    lda ALPHABET_TEXT_POINTER
    sta messageLineStart
    lda ALPHABET_TEXT_POINTER + 1
    sta messageLineStart + 1
!done:
    rts
!messageEnd:
    lda #1
    sta messageFinished
    lda #ROWS_TO_CLEAR_SCREEN
    sta blankRowsLeft
    rts

startMessage:
    lda #<message
    sta messageLineStart
    lda #>message
    sta messageLineStart + 1
    lda #0
    sta messageGlyphSlice
    rts

musicInterrupt:
    asl INTERRUPT_STATUS
#if SINGLE_FILE
    jsr checkShortcuts
#endif
    jsr music.play
    jmp IRQ_EXIT

scrollInterrupt:
    asl INTERRUPT_STATUS
#if SINGLE_FILE
    jsr checkShortcuts
#endif
    inc framesShown
    jsr music.play
    jsr fadeVolume
    dec framesUntilPixel
    bne !exit+
    lda #FRAMES_PER_PIXEL
    sta framesUntilPixel
    lda fineScroll
    bne !moveUp+
    lda backBufferReady
    beq !exit+
    lda visibleBuffer
    eor #1
    sta visibleBuffer
    jsr showVisibleBuffer
    lda #MAX_FINE_SCROLL
    sta fineScroll
    lda #0
    sta backBufferReady
    jmp !applyScroll+
!moveUp:
    dec fineScroll
!applyScroll:
    lda fineScroll
    ora #BITMAP_24_ROWS_MODE
    sta SCREEN_CONTROL
!exit:
    jmp IRQ_EXIT

fadeVolume:
    lda volumeStepFramesLeft
    beq !done+
    dec volumeStepFramesLeft
    bne !done+
    dec volume
    lda volume
    ora #LOWPASS_FILTER
    sta SID_VOLUME
    lda volume
    cmp #FADED_VOLUME
    beq !done+
    lda #FRAMES_PER_VOLUME_STEP
    sta volumeStepFramesLeft
!done:
    rts

showVisibleBuffer:
    lda CIA2_BANK_SELECT
    and #BANK_BITS_MASK
    ldx visibleBuffer
    ora bufferBanks,x
    sta CIA2_BANK_SELECT
    rts

shiftFirstIntoSecond:
    ShiftRowsUp(ALPHABET_BITMAP, ALPHABET_SCREEN, SECOND_BITMAP, SECOND_SCREEN)

shiftSecondIntoFirst:
    ShiftRowsUp(SECOND_BITMAP, SECOND_SCREEN, ALPHABET_BITMAP, ALPHABET_SCREEN)

bufferBanks:        .byte FIRST_BUFFER_BANK, SECOND_BUFFER_BANK
visibleBuffer:      .byte 0
backBufferReady:    .byte 0
fineScroll:         .byte 0
framesUntilPixel:   .byte FRAMES_PER_PIXEL
framesShown:        .byte 0
volume:             .byte FULL_VOLUME
volumeStepFramesLeft: .byte 0
blankRowsLeft:      .byte 0
messageFinished:    .byte 0
messageGlyphSlice:  .byte 0
messageLineStart:   .word 0

message:
    AlphabetCaptionText(MESSAGE)

#if SINGLE_FILE
.assert "Anniversary must start above the first buffer screen", entry >= ALPHABET_SCREEN + SCREEN_PAGES * 256, true
.assert "Anniversary must end below the first buffer bitmap", * <= ALPHABET_BITMAP, true
*=MATH_CODE "Math scene"
#import "math_scene.asm"
#import "scroller_reset.asm"
#import "shortcuts.asm"
.assert "Math scene and shortcuts must end below the anniversary music", * <= ANNIVERSARY_MUSIC_COPY, true
#else
#import "math_scene.asm"
#import "scroller_reset.asm"
.assert "Anniversary must end below the first buffer screen", * <= ALPHABET_SCREEN, true
#endif
