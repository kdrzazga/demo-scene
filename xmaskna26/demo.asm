.encoding "screencode_upper"

#import "merry_sprites.asm"
#import "kna-sprites.asm"
#import "simple-sprite-logo.asm"
#import "santa-text.asm"
#import "typed-text.asm"
#import "fake_error.asm"
#import "petscii/petscii_scroll.asm"

.var music = LoadSid("Hej_Koleda.sid")

.const CLEAR_SCREEN = $e544
.const IRQ_EXIT = $ea81
.const TEXT_COLOR = $0286
.const CASE_SWITCH_LOCK = $0291

.const TEXT_SCREEN = $0400
.const COLOR_RAM = $d800
.const SPRITE_DATA = $4000
.const SCREEN = $4400
.const SPRITE_POINTERS = SCREEN + $3f8
.const MERRY_BACKUP = $4800
.const CAPTION_BACKUP = $4d00
.const BITMAP = $6000
.const KOALA_SCREEN = $7f40
.const KOALA_COLOR = $8328
.const KOALA_BACKGROUND = $8710
.const FAKE_ERROR_CODE = $5500
.const PETSCII_SCROLLER_CODE = $c000
.const DEMO_SANTA_END_DELAY_FRAMES = SANTA_END_DELAY_FRAMES - 2 * TYPED_FRAMES_PER_SECOND
.const PETSCII_SCROLLER_CODE_END = $d000
.const CORNER_TEXT_LEFT = 136
.const CORNER_TEXT_TOP = 2
.const CORNER_GLYPH_ROW_HEIGHT = 2
.const CORNER_GLYPH_GAP = 1
.const CORNER_TEXT_BOTTOM = CORNER_TEXT_TOP + TYPED_GLYPH_HEIGHT * CORNER_GLYPH_ROW_HEIGHT
.var mainPicture = LoadBinary("mch2.kla")
.var cornerColumnTops = List()
.var cornerColumnBottoms = List()
.for (var column = 0; column < typedTextWidth(CORNER_GLYPH_GAP); column++) {
    .eval cornerColumnTops.add(CORNER_TEXT_TOP)
    .eval cornerColumnBottoms.add(CORNER_TEXT_BOTTOM)
}
.var cornerText = buildTypedText(mainPicture, CORNER_TEXT_LEFT, CORNER_GLYPH_GAP, cornerColumnTops, cornerColumnBottoms)

.const SANTA_SCREEN = $8800
.const SANTA_KOALA_SCREEN = $8c00
.const SANTA_KOALA_COLOR = SANTA_KOALA_SCREEN + 1000
.const SANTA_KOALA_BACKGROUND = SANTA_KOALA_COLOR + 1000
.const SANTA_BITMAP = $a000
.const SANTA_VIC_BANK_BITS = %01
.const SANTA_D018 = ((SANTA_SCREEN & $3fff) / $400) << 4 | ((SANTA_BITMAP & $3fff) / $400)

.const IRQ_LINE = 250
.const PAL_RASTER_LINES = 312
.const HALF_FRAME_MUSIC_IRQ_LINE = IRQ_LINE - PAL_RASTER_LINES / 2
.const REVEAL_FRAMES = 85
.const FIRST_SCREEN_HOLD_FRAMES = 128
.const SECOND_SCREEN_DELAY_FRAMES = 43

.const AREA_LEFT = 33 * 2
.const AREA_RIGHT = 108 * 2
.const LETTER_CENTER_Y = 75
.const LETTER_SPRITE_Y = 50 + LETTER_CENTER_Y - GLYPH_HEIGHT
.const LETTER_GAP = 3
.const LETTER_STEP = GLYPH_WIDTH * 2 + LETTER_GAP
.const LETTERS_LEFT = floor((AREA_LEFT + AREA_RIGHT - (4 * LETTER_STEP + GLYPH_WIDTH * 2)) / 2)
.const BOUNCE_AMPLITUDE = 5
.const BOUNCE_PHASE_STEP = 10
.const BOUNCE_CYCLE_FRAMES = 64
.const MERRY_JUMPS = 4
.const MERRY_SCENE_FRAMES = MERRY_JUMPS * BOUNCE_CYCLE_FRAMES
.var letterColors = List().add(RED, GREEN, RED, GREEN, RED).lock()

.const MERRY_COL = 8
.const MERRY_ROW = 6
.const MERRY_WIDTH = 20
.const MERRY_HEIGHT = 6
.const CAPTION_COL = 5
.const CAPTION_ROW = 12
.const CAPTION_WIDTH = 31
.const CAPTION_HEIGHT = 6

.function knaVisibleRows() {
    .var visibleRows = 0
    .for (var row = 0; row < knaLogo.size(); row++) {
        .var line = knaLogo.get(row)
        .for (var x = 0; x < line.size(); x++) {
            .if (line.substring(x, x + 1) != ".") {
                .eval visibleRows = row + 1
            }
        }
    }
    .return visibleRows
}

.const MERRY_SPRITE_POINTER = (SPRITE_DATA & $3fff) / 64
.const LOGO_SPRITE_POINTER = MERRY_SPRITE_POINTER + 5
.const CLEARED_LEFT = CAPTION_COL * 8
.const CLEARED_RIGHT = (CAPTION_COL + CAPTION_WIDTH) * 8
.const CLEARED_TOP = MERRY_ROW * 8
.const CLEARED_BOTTOM = (CAPTION_ROW + CAPTION_HEIGHT) * 8
.const LOGO_WIDTH = KNA_SPRITE_COLUMNS * 48
.const LOGO_VISIBLE_HEIGHT = knaVisibleRows() * 2
.const LOGO_SHIFT_LEFT = 25
.const LOGO_LEFT = floor((CLEARED_LEFT + CLEARED_RIGHT - LOGO_WIDTH) / 2) - LOGO_SHIFT_LEFT
.const LOGO_TOP = floor((CLEARED_TOP + CLEARED_BOTTOM - LOGO_VISIBLE_HEIGHT) / 2)
.const LOGO_CIRCLE_RADIUS = 12
.const STAR_LEFT = 31 * 8
.const LOGO_CIRCLE_STEPS = 256
.const LOGO_PHASE_STEP = 2
.const LOGO_ROUNDS = 3
.const LOGO_SCENE_FRAMES = LOGO_ROUNDS * LOGO_CIRCLE_STEPS / LOGO_PHASE_STEP

.const SIMPLE_LOGO_GAP = 8
.const SIMPLE_LOGO_STEP = SIMPLE_LOGO_LETTER_WIDTH + SIMPLE_LOGO_GAP
.const SIMPLE_LOGO_WIDTH = SIMPLE_LOGO_LETTER_COUNT * SIMPLE_LOGO_STEP - SIMPLE_LOGO_GAP
.const SIMPLE_LOGO_TOP = 8
.const SIMPLE_LOGO_HEIGHT = SIMPLE_LOGO_GLYPH_ROWS * SIMPLE_LOGO_SCALE_Y
.const SIMPLE_LOGO_CENTER_LEFT = floor((320 - SIMPLE_LOGO_WIDTH) / 2)
.const SIMPLE_LOGO_AMPLITUDE = 48
.const SIMPLE_LOGO_WANDER_STEPS = 256
.var simpleLogoColors = List().add(LIGHT_RED, BLACK, BLUE, BLACK).lock()

.function simpleLogoSpriteOffset(sprite) {
    .return floor(sprite / SIMPLE_LOGO_SPRITES_PER_LETTER) * SIMPLE_LOGO_STEP + mod(sprite, SIMPLE_LOGO_SPRITES_PER_LETTER) * 24
}

.var greetingRows = List().add(7, 9, 11, 13, 15).lock()
.var greetingLines = List().add(
    List().add("KOMODA", LIGHT_RED, " & ", BLACK, "AMIGA", BLUE, " +", BLACK),
    List().add("SENDS BEST ", BLACK, "WISHES", PURPLE),
    List().add("TO ALL ", BLACK, "READERS", BLUE),
    List().add("AND ALL RETRO FANS", BLACK),
    List().add("DEC 24, 2026", BLUE)).lock()

.var greetingRows2 = List().add(9, 11, 13).lock()
.var greetingLines2 = List().add(
    List().add("LET", BLACK, " SID ", LIGHT_RED, "PLAY YOUR CAROLS.", BLACK),
    List().add("LET ", BLACK, "VIC-II", PURPLE, " SHINE YOUR XMAS TREE LAMPS", BLACK),
    List().add("AND ALWAYS KEEP ", BLACK, "MOS 6510", BLUE, " IN YOUR HEART!", BLACK)).lock()

.var allGreetingRows = List()
.var allGreetingLines = List()
.for (var i = 0; i < greetingLines.size(); i++) {
    .eval allGreetingRows.add(greetingRows.get(i))
    .eval allGreetingLines.add(greetingLines.get(i))
}
.for (var i = 0; i < greetingLines2.size(); i++) {
    .eval allGreetingRows.add(greetingRows2.get(i))
    .eval allGreetingLines.add(greetingLines2.get(i))
}
.eval allGreetingRows.lock()
.eval allGreetingLines.lock()
.const FIRST_SCREEN_LINES = greetingLines.size()

.function lineLength(segments) {
    .var length = 0
    .for (var i = 0; i < segments.size(); i = i + 2) {
        .eval length = length + segments.get(i).size()
    }
    .return length
}

.function linePadding(segments) {
    .return floor((40 - lineLength(segments)) / 2)
}

.function letterX(index) {
    .return 24 + LETTERS_LEFT + index * LETTER_STEP
}

.macro LineChars(segments) {
    .fill linePadding(segments), $20
    .for (var i = 0; i < segments.size(); i = i + 2) {
        .text segments.get(i)
    }
    .fill 40 - linePadding(segments) - lineLength(segments), $20
}

.macro LineColors(segments) {
    .fill linePadding(segments), BLACK
    .for (var segment = 0; segment < segments.size(); segment = segment + 2) {
        .fill segments.get(segment).size(), segments.get(segment + 1)
    }
    .fill 40 - linePadding(segments) - lineLength(segments), BLACK
}

.macro CopyRows(source, sourceStride, target, targetStride, width, rows) {
    .for (var row = 0; row < rows; row++) {
        ldx #width
    !:  lda source + row * sourceStride - 1, x
        sta target + row * targetStride - 1, x
        dex
        bne !-
    }
}

.macro ClearRows(target, targetStride, width, rows) {
    lda #0
    .for (var row = 0; row < rows; row++) {
        ldx #width
    !:  sta target + row * targetStride - 1, x
        dex
        bne !-
    }
}

.macro BackupRect(column, row, width, height, backup) {
    :CopyRows(BITMAP + row * 320 + column * 8, 320, backup, width * 8, width * 8, height)
    :CopyRows(SCREEN + row * 40 + column, 40, backup + width * 8 * height, width, width, height)
    :CopyRows(COLOR_RAM + row * 40 + column, 40, backup + width * 9 * height, width, width, height)
}

.macro RestoreRect(column, row, width, height, backup) {
    :CopyRows(backup, width * 8, BITMAP + row * 320 + column * 8, 320, width * 8, height)
    :CopyRows(backup + width * 8 * height, width, SCREEN + row * 40 + column, 40, width, height)
    :CopyRows(backup + width * 9 * height, width, COLOR_RAM + row * 40 + column, 40, width, height)
}

.macro ClearRect(column, row, width, height) {
    :ClearRows(BITMAP + row * 320 + column * 8, 320, width * 8, height)
}

BasicUpstart2(start)

* = $0810 "Code"
start:
        jsr fakeError.run
        lda #$80
        sta CASE_SWITCH_LOCK
        lda #WHITE
        sta $d020
        sta $d021
        lda #BLACK
        sta TEXT_COLOR
        jsr CLEAR_SCREEN
        lda #$15
        sta $d018

        jsr showSimpleLogo
        jsr setupIrq

        jsr waitGreetings
        jsr hideSimpleLogo
        jsr showPicture
        jsr backupRect
        jsr copySprites

        jsr startCornerTyping
        jsr merryScene
        jsr logoScene
        jsr merryScene
        jsr logoScene
        jsr merryScene
        jsr santaScene
        jsr hideSprites
        jsr petsciiScroller.run
waitForReset:
        jmp waitForReset

merryScene:
        jsr showMerry
        lda #<MERRY_SCENE_FRAMES
        ldy #>MERRY_SCENE_FRAMES
        jsr waitScene
        jmp hideSprites

logoScene:
        jsr clearCaption
        jsr showLogo
        lda #<LOGO_SCENE_FRAMES
        ldy #>LOGO_SCENE_FRAMES
        jsr waitScene
        jsr hideSprites
        jmp restoreRect

printGreetingLine:
        lda greetingCharsLow, x
        sta readChar + 1
        lda greetingCharsHigh, x
        sta readChar + 2
        lda greetingColorsLow, x
        sta readColor + 1
        lda greetingColorsHigh, x
        sta readColor + 2
        lda greetingScreenLow, x
        sta writeChar + 1
        sta writeColor + 1
        lda greetingScreenHigh, x
        sta writeChar + 2
        clc
        adc #>(COLOR_RAM - TEXT_SCREEN)
        sta writeColor + 2
        ldy #39
readChar:
        lda $ffff, y
writeChar:
        sta $ffff, y
readColor:
        lda $ffff, y
writeColor:
        sta $ffff, y
        dey
        bpl readChar
        rts

revealGreetings:
        lda revealTimer
        ora revealTimer + 1
        beq revealNextLine
        lda revealTimer
        bne !+
        dec revealTimer + 1
!:      dec revealTimer
        rts
revealNextLine:
        ldx revealedLines
        cpx #FIRST_SCREEN_LINES
        bne !+
        lda firstScreenCleared
        bne !+
        inc firstScreenCleared
        jsr clearTextScreen
        lda #<SECOND_SCREEN_DELAY_FRAMES
        ldy #>SECOND_SCREEN_DELAY_FRAMES
        jmp setRevealTimer
!:      cpx #allGreetingLines.size()
        beq revealDone
        jsr printGreetingLine
        inc revealedLines
        lda #<REVEAL_FRAMES
        ldy #>REVEAL_FRAMES
        ldx revealedLines
        cpx #FIRST_SCREEN_LINES
        bne setRevealTimer
        lda #<FIRST_SCREEN_HOLD_FRAMES
        ldy #>FIRST_SCREEN_HOLD_FRAMES
setRevealTimer:
        sta revealTimer
        sty revealTimer + 1
revealDone:
        rts

clearTextScreen:
        lda #$20
        ldx #0
!:
        .for (var i = 0; i < 4; i++) {
            sta TEXT_SCREEN + i * 250, x
        }
        inx
        cpx #250
        bne !-
        rts

waitGreetings:
        sei
        lda revealTimer
        ora revealTimer + 1
        ldx revealedLines
        cli
        cmp #0
        bne waitGreetings
        cpx #allGreetingLines.size()
        bne waitGreetings
        rts

setupIrq:
        sei
        lda #$7f
        sta $dc0d
        lda $dc0d
        lda #<irq
        sta $0314
        lda #>irq
        sta $0315
        lda #IRQ_LINE
        sta $d012
        lda $d011
        and #$7f
        sta $d011
        lda #$01
        sta $d01a
        sta $d019
        cli
        rts

halfFrameMusicIrq:
        lda #$01
        sta $d019
        jsr fakeError.play_half_frame_music
        lda #<irq
        sta $0314
        lda #>irq
        sta $0315
        lda #IRQ_LINE
        sta $d012
        jmp IRQ_EXIT

irq:
        lda #$01
        sta $d019
        jsr fakeError.play_music_tick
        jsr petsciiScroller.tick
        lda #<halfFrameMusicIrq
        sta $0314
        lda #>halfFrameMusicIrq
        sta $0315
        lda #HALF_FRAME_MUSIC_IRQ_LINE
        sta $d012
        jsr revealGreetings
        lda simpleLogoActive
        bne wanderSimpleLogo
        lda logoMode
        bne !+
        jsr animateLetters
        jmp irqDone
!:      jsr animateLogo
        jmp irqDone
wanderSimpleLogo:
        jsr animateSimpleLogo
irqDone:
        jsr tickCornerTyping
        jsr tickSceneTimer
        jmp IRQ_EXIT

animateLetters:
        inc bouncePhase
        .for (var i = 0; i < 5; i++) {
            lda bouncePhase
            clc
            adc #i * BOUNCE_PHASE_STEP
            and #63
            tax
            lda bounceTable, x
            clc
            adc #LETTER_SPRITE_Y
            sta $d001 + i * 2
        }
        rts

animateLogo:
        lda circlePhase
        clc
        adc #LOGO_PHASE_STEP
        sta circlePhase
        tax
        lda #0
        sta logoHighX
        .for (var column = 0; column < KNA_SPRITE_COLUMNS; column++) {
            lda logoXTable, x
            clc
            adc #column * 48
            sta $d000 + column * 2
            sta $d000 + (column + KNA_SPRITE_COLUMNS) * 2
            bcc !+
            lda logoHighX
            ora #(1 << column) | (1 << (column + KNA_SPRITE_COLUMNS))
            sta logoHighX
        !:
        }
        lda logoHighX
        sta $d010
        lda logoYTable, x
        .for (var column = 0; column < KNA_SPRITE_COLUMNS; column++) {
            sta $d001 + column * 2
        }
        clc
        adc #42
        .for (var column = 0; column < KNA_SPRITE_COLUMNS; column++) {
            sta $d001 + (column + KNA_SPRITE_COLUMNS) * 2
        }
        rts

tickSceneTimer:
        lda sceneTimer
        bne decrementLow
        lda sceneTimer + 1
        beq timerDone
        dec sceneTimer + 1
decrementLow:
        dec sceneTimer
timerDone:
        rts

waitScene:
        sei
        sta sceneTimer
        sty sceneTimer + 1
        cli
!:      sei
        lda sceneTimer
        ora sceneTimer + 1
        cli
        bne !-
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
        jsr prepareCornerTextColors
        lda KOALA_BACKGROUND
        sta $d021
        lda $dd00
        and #%11111100
        ora #%00000010
        sta $dd00
        lda #$18
        sta $d018
        lda #$18
        sta $d016
        lda #$3b
        sta $d011
        rts

copySprites:
        ldx #0
!:
        .for (var page = 0; page < 4; page++) {
            lda allSprites + page * 256, x
            sta SPRITE_DATA + page * 256, x
        }
        inx
        bne !-
        lda #0
        sta $d01b
        lda #$ff
        sta $d017
        sta $d01d
        rts

showMerry:
        sei
        lda #0
        sta logoMode
        sta $d010
        sta $d01c
        .for (var i = 0; i < 5; i++) {
            lda #MERRY_SPRITE_POINTER + i
            sta SPRITE_POINTERS + i
            lda #letterX(i)
            sta $d000 + i * 2
            lda #letterColors.get(i)
            sta $d027 + i
        }
        jsr animateLetters
        lda #%00011111
        sta $d015
        cli
        rts

showLogo:
        sei
        lda #1
        sta logoMode
        lda #$ff
        sta $d01c
        lda #KNA_SHARED_COLOR_1
        sta $d025
        lda #KNA_SHARED_COLOR_2
        sta $d026
        .for (var i = 0; i < KNA_SPRITE_COUNT; i++) {
            lda #LOGO_SPRITE_POINTER + i
            sta SPRITE_POINTERS + i
            lda #KNA_SPRITE_COLOR
            sta $d027 + i
        }
        jsr animateLogo
        lda #$ff
        sta $d015
        cli
        rts

hideSprites:
        lda #0
        sta $d015
        rts

backupRect:
        :BackupRect(MERRY_COL, MERRY_ROW, MERRY_WIDTH, MERRY_HEIGHT, MERRY_BACKUP)
        :BackupRect(CAPTION_COL, CAPTION_ROW, CAPTION_WIDTH, CAPTION_HEIGHT, CAPTION_BACKUP)
        rts

restoreRect:
        :RestoreRect(MERRY_COL, MERRY_ROW, MERRY_WIDTH, MERRY_HEIGHT, MERRY_BACKUP)
        :RestoreRect(CAPTION_COL, CAPTION_ROW, CAPTION_WIDTH, CAPTION_HEIGHT, CAPTION_BACKUP)
        rts

clearCaption:
        :ClearRect(MERRY_COL, MERRY_ROW, MERRY_WIDTH, MERRY_HEIGHT)
        :ClearRect(CAPTION_COL, CAPTION_ROW, CAPTION_WIDTH, CAPTION_HEIGHT)
        rts

* = music.location "Music"
        .fill music.size, music.getData(i)

* = music.location + music.size "Data"
showSimpleLogo:
        lda #0
        sta $d01c
        sta $d01d
        sta $d01b
        sta $d017
        .for (var i = 0; i < SIMPLE_LOGO_SPRITE_COUNT; i++) {
            lda #simpleLogoSprites / 64 + i
            sta TEXT_SCREEN + $3f8 + i
            lda #simpleLogoColors.get(floor(i / SIMPLE_LOGO_SPRITES_PER_LETTER))
            sta $d027 + i
            lda #50 + SIMPLE_LOGO_TOP
            sta $d001 + i * 2
        }
        jsr animateSimpleLogo
        lda #1
        sta simpleLogoActive
        lda #$ff
        sta $d015
        rts

hideSimpleLogo:
        sei
        lda #0
        sta simpleLogoActive
        sta $d015
        sta $d010
        cli
        rts

animateSimpleLogo:
        inc simpleLogoPhase
        ldx simpleLogoPhase
        lda #0
        sta simpleLogoHighX
        .for (var i = 0; i < SIMPLE_LOGO_SPRITE_COUNT; i++) {
            lda simpleLogoXTable, x
            clc
            adc #simpleLogoSpriteOffset(i)
            sta $d000 + i * 2
            bcc !+
            lda simpleLogoHighX
            ora #1 << i
            sta simpleLogoHighX
        !:
        }
        lda simpleLogoHighX
        sta $d010
        rts

santaScene:
        jsr showSanta
        jsr santaEraseText
        lda #<SANTA_START_DELAY_FRAMES
        ldy #>SANTA_START_DELAY_FRAMES
        jsr waitScene
        jsr santaDrawK
        lda #<SANTA_CHAR_DELAY_FRAMES
        ldy #>SANTA_CHAR_DELAY_FRAMES
        jsr waitScene
        jsr santaDrawAmpersand
        lda #<SANTA_CHAR_DELAY_FRAMES
        ldy #>SANTA_CHAR_DELAY_FRAMES
        jsr waitScene
        jsr santaDrawA
        lda #<SANTA_CHAR_DELAY_FRAMES
        ldy #>SANTA_CHAR_DELAY_FRAMES
        jsr waitScene
        jsr santaDrawPlus
        lda #<DEMO_SANTA_END_DELAY_FRAMES
        ldy #>DEMO_SANTA_END_DELAY_FRAMES
        jsr waitScene
        jmp showPicture

showSanta:
        lda #$0b
        sta $d011
        ldx #0
!:
        .for (var i = 0; i < 4; i++) {
            lda SANTA_KOALA_SCREEN + i * 250, x
            sta SANTA_SCREEN + i * 250, x
            lda SANTA_KOALA_COLOR + i * 250, x
            sta COLOR_RAM + i * 250, x
        }
        inx
        cpx #250
        bne !-
        :TypedTextPrepareColors(santaText, SANTA_SCREEN, COLOR_RAM)
        lda SANTA_KOALA_BACKGROUND
        sta $d021
        lda $dd00
        and #%11111100
        ora #SANTA_VIC_BANK_BITS
        sta $dd00
        lda #SANTA_D018
        sta $d018
        lda #$18
        sta $d016
        lda #$3b
        sta $d011
        rts

santaDrawK:
        :TypedTextDrawGlyph(santaText, 0, SANTA_BITMAP)
        rts

santaDrawAmpersand:
        :TypedTextDrawGlyph(santaText, 1, SANTA_BITMAP)
        rts

santaDrawA:
        :TypedTextDrawGlyph(santaText, 2, SANTA_BITMAP)
        rts

santaDrawPlus:
        :TypedTextDrawGlyph(santaText, 3, SANTA_BITMAP)
        rts

santaEraseText:
        :TypedTextErase(santaText, SANTA_BITMAP)
        rts

startCornerTyping:
        sei
        :TypedTextErase(cornerText, BITMAP)
        lda #TYPED_START_DELAY_FRAMES
        sta cornerTypingTimer
        lda #0
        sta cornerTypedGlyphs
        cli
        rts

tickCornerTyping:
        ldx cornerTypedGlyphs
        cpx #TYPED_GLYPH_COUNT
        beq cornerTypingDone
        dec cornerTypingTimer
        bne cornerTypingDone
        lda #TYPED_CHAR_DELAY_FRAMES
        sta cornerTypingTimer
        inc cornerTypedGlyphs
        lda cornerDrawLow, x
        sta cornerDrawJump + 1
        lda cornerDrawHigh, x
        sta cornerDrawJump + 2
cornerDrawJump:
        jmp $ffff
cornerTypingDone:
        rts

prepareCornerTextColors:
        :TypedTextPrepareColors(cornerText, SCREEN, COLOR_RAM)
        rts

cornerDrawK:
        :TypedTextDrawGlyph(cornerText, 0, BITMAP)
        rts

cornerDrawAmpersand:
        :TypedTextDrawGlyph(cornerText, 1, BITMAP)
        rts

cornerDrawA:
        :TypedTextDrawGlyph(cornerText, 2, BITMAP)
        rts

cornerDrawPlus:
        :TypedTextDrawGlyph(cornerText, 3, BITMAP)
        rts

.var cornerDrawRoutines = List().add(cornerDrawK, cornerDrawAmpersand, cornerDrawA, cornerDrawPlus).lock()
cornerDrawLow:
        .fill TYPED_GLYPH_COUNT, <cornerDrawRoutines.get(i)
cornerDrawHigh:
        .fill TYPED_GLYPH_COUNT, >cornerDrawRoutines.get(i)

cornerTypingTimer:
        .byte 0
cornerTypedGlyphs:
        .byte TYPED_GLYPH_COUNT

bouncePhase:
        .byte 0
sceneTimer:
        .word 0
revealTimer:
        .word 0
revealedLines:
        .byte 0
firstScreenCleared:
        .byte 0
logoMode:
        .byte 0
circlePhase:
        .byte 0
logoHighX:
        .byte 0
simpleLogoActive:
        .byte 0
simpleLogoPhase:
        .byte 0
simpleLogoHighX:
        .byte 0

bounceTable:
        .fill 64, (round(BOUNCE_AMPLITUDE * sin(toRadians(i * 360 / 64))) + 256) & 255

greetingChars:
        .for (var i = 0; i < allGreetingLines.size(); i++) {
            :LineChars(allGreetingLines.get(i))
        }
greetingColors:
        .for (var i = 0; i < allGreetingLines.size(); i++) {
            :LineColors(allGreetingLines.get(i))
        }

greetingCharsLow:
        .fill allGreetingLines.size(), <(greetingChars + i * 40)
greetingCharsHigh:
        .fill allGreetingLines.size(), >(greetingChars + i * 40)
greetingColorsLow:
        .fill allGreetingLines.size(), <(greetingColors + i * 40)
greetingColorsHigh:
        .fill allGreetingLines.size(), >(greetingColors + i * 40)
greetingScreenLow:
        .fill allGreetingLines.size(), <(TEXT_SCREEN + allGreetingRows.get(i) * 40)
greetingScreenHigh:
        .fill allGreetingLines.size(), >(TEXT_SCREEN + allGreetingRows.get(i) * 40)

logoXTable:
        .fill LOGO_CIRCLE_STEPS, 24 + LOGO_LEFT + round(LOGO_CIRCLE_RADIUS * cos(toRadians(i * 360 / LOGO_CIRCLE_STEPS)))
logoYTable:
        .fill LOGO_CIRCLE_STEPS, 50 + LOGO_TOP + round(LOGO_CIRCLE_RADIUS * sin(toRadians(i * 360 / LOGO_CIRCLE_STEPS)))

simpleLogoXTable:
        .fill SIMPLE_LOGO_WANDER_STEPS, 24 + SIMPLE_LOGO_CENTER_LEFT + round(SIMPLE_LOGO_AMPLITUDE * sin(toRadians(i * 360 / SIMPLE_LOGO_WANDER_STEPS)))

allSprites:
        :MerrySprites()
        :KnaSprites()

        .align 64
simpleLogoSprites:
        :SimpleLogoSprites()
simpleLogoSpritesEnd:

.assert "Every greeting line needs a row", greetingRows.size() == greetingLines.size(), true
.assert "Every second greeting line needs a row", greetingRows2.size() == greetingLines2.size(), true
.assert "Data must end below sprite bank", * <= SPRITE_DATA, true
.assert "Sprites must end below screen", SPRITE_DATA + (5 + KNA_SPRITE_COUNT) * 64 <= SCREEN, true
.assert "Logo must stay left of the star", LOGO_LEFT + LOGO_CIRCLE_RADIUS + LOGO_WIDTH <= STAR_LEFT, true
.assert "Logo must stay inside the cleared rows", LOGO_TOP + LOGO_CIRCLE_RADIUS + LOGO_VISIBLE_HEIGHT <= CLEARED_BOTTOM, true
.assert "Merry backup must end below caption backup", MERRY_BACKUP + MERRY_WIDTH * 10 * MERRY_HEIGHT <= CAPTION_BACKUP, true
.assert "Caption backup must end below bitmap", CAPTION_BACKUP + CAPTION_WIDTH * 10 * CAPTION_HEIGHT <= BITMAP, true

* = FAKE_ERROR_CODE "Fake error"
fakeError: FakeError(":REM GRINCH WAS HERE :) :)", "Hej_Koleda.sid")
.encoding "screencode_upper"
.assert "Fake error must end below bitmap", * <= BITMAP, true
.assert "Caption backup must end below fake error", CAPTION_BACKUP + CAPTION_WIDTH * 10 * CAPTION_HEIGHT <= FAKE_ERROR_CODE, true

* = PETSCII_SCROLLER_CODE "Petscii scroller"
petsciiScroller: PetsciiScroll()
.assert "Petscii scroller must end below I/O", * <= PETSCII_SCROLLER_CODE_END, true
.assert "Petscii strip must fit in the main picture area it reuses", PETSCII_STRIP >= BITMAP, true
.assert "Petscii screens must reuse the santa screen and colors", PETSCII_SCREEN_A == SANTA_SCREEN && PETSCII_SCREEN_B == SANTA_KOALA_SCREEN, true

* = BITMAP "Picture"
        .import binary "mch2.kla", 2

.assert "Simple logo sprites must sit above the character ROM shadow", simpleLogoSprites >= $2000, true
.assert "Simple logo sprites must stay in VIC bank 0", simpleLogoSpritesEnd <= $4000, true
.assert "Simple logo must fit on screen at both ends of its wander", 24 + SIMPLE_LOGO_CENTER_LEFT + SIMPLE_LOGO_AMPLITUDE + SIMPLE_LOGO_WIDTH <= 24 + 320 && SIMPLE_LOGO_CENTER_LEFT - SIMPLE_LOGO_AMPLITUDE >= 0, true
.assert "Simple logo must stay in the upper third of the screen", SIMPLE_LOGO_TOP + SIMPLE_LOGO_HEIGHT <= 200 / 3, true
.assert "Simple logo must end above the first greeting row", SIMPLE_LOGO_TOP + SIMPLE_LOGO_HEIGHT <= greetingRows.get(0) * 8, true
.assert "Picture must load at the bitmap", LoadBinary("mch2.kla").uget(0) + LoadBinary("mch2.kla").uget(1) * 256 == BITMAP, true

* = SANTA_KOALA_SCREEN "Santa colors"
        .fill 2001, santaPicture.uget(2 + 8000 + i)

* = SANTA_BITMAP "Santa bitmap"
        .fill 8000, santaPicture.uget(2 + i)

.assert "Corner text must only cover plain background cells", typedTextCoversOnlyPlainCells(cornerText), true
.assert "Corner text must fit on screen", CORNER_TEXT_LEFT + typedTextWidth(CORNER_GLYPH_GAP) <= 160, true
.assert "Corner text must stay above the merry area", CORNER_TEXT_BOTTOM <= MERRY_ROW * 8, true
.assert "Santa screen must sit above the main picture", KOALA_BACKGROUND < SANTA_SCREEN, true
.assert "Santa colors must sit above the santa screen", SANTA_SCREEN + 1024 <= SANTA_KOALA_SCREEN, true
.assert "Santa colors must end below the santa bitmap", SANTA_KOALA_BACKGROUND < SANTA_BITMAP, true

.disk [filename="demo.d64", name="KOMODA XMAS", id="KA"] {
    [name="MERRY XMAS", type="prg", segments="Default"],
}
