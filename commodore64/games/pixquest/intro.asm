.const INTRO_SCREEN = ALPHABET_SCREEN
.const INTRO_TEXT_SCREEN = INTRO_SCREEN
.const INTRO_FONT = $7000
.const INTRO_LOGO_BITMAP = ALPHABET_BITMAP
.const INTRO_D018 = (((INTRO_SCREEN - TITLE_BANK) / $400) << 4) | (((INTRO_FONT - TITLE_BANK) / $800) << 1)
.if ((INTRO_D018 & %00001000) == 0) .error "font base must keep the bitmap at $6000"
.const D011_TEXT_SCREEN_ON = %00011011
.const D016_MULTICOLOR_40_COLUMNS = %00011000
.const LOGO_ROWS = 10
.const LOGO_CELLS = LOGO_ROWS * SCREEN_COLUMNS
.const LOGO_BACKGROUND = DARK_GRAY
.const FIRST_SCREEN_LINE = 51
.const LOGO_RASTER_LINE = 252
.const TEXT_RASTER_LINE = FIRST_SCREEN_LINE + LOGO_ROWS * 8 + 2
.const GAP_ROW_BITMAP = INTRO_LOGO_BITMAP + LOGO_CELLS * 8
.const TEXT_AREA = INTRO_SCREEN + LOGO_CELLS
.const TEXT_AREA_CELLS = (SCREEN_ROWS - LOGO_ROWS) * SCREEN_COLUMNS
.const SCROLLER_ROW = 24
.const SCROLLER_RASTER_LINE = FIRST_SCREEN_LINE + SCROLLER_ROW * 8 - 1
.const SCROLLER_SPEED = 2
.const SCROLLER_COLOR = WHITE
.const SCROLLER_LINE = INTRO_TEXT_SCREEN + SCROLLER_ROW * SCREEN_COLUMNS
.const WAVE_ROW = 13
.const PULSE_ROW = 22
.const TRAINER_ROW = 17
.const TRAINER_TEXT = "F1 - INVINCIBILITY: "
.const TRAINER_STATE_LENGTH = 3
.const TRAINER_STATE = INTRO_TEXT_SCREEN + TRAINER_ROW * SCREEN_COLUMNS + floor((SCREEN_COLUMNS - TRAINER_TEXT.size() - TRAINER_STATE_LENGTH) / 2) + TRAINER_TEXT.size()
.const F1_KEY_COLUMN = %11111110
.const F1_KEY_ROW = %00010000
.const INTRO_SPACE = $20
.const INTRO_TEXT_END = $ff

.macro CopyPages(source, target, pages) {
    lda #<source
    sta zpTile
    lda #>source
    sta zpTile + 1
    lda #<target
    sta zpColorTarget
    lda #>target
    sta zpColorTarget + 1
    ldx #pages
    jsr copyPages
}

runIntro:
    jsr prepareIntroScreen
!frame:
    lda #LOGO_RASTER_LINE
    jsr waitForRasterLine
    lda #D011_BITMAP_SCREEN_ON
    sta $d011
    lda #D016_MULTICOLOR_40_COLUMNS
    sta $d016
    jsr music.play
    jsr advanceScroller
    jsr cycleIntroColors
    jsr readInput
    jsr readTrainerKey
    lda inputPressed
    and #INPUT_FIRE
    bne !done+
    lda #TEXT_RASTER_LINE
    jsr waitForRasterLine
    lda #D011_TEXT_SCREEN_ON
    sta $d011
    lda #D016_HIRES_40_COLUMNS
    sta $d016
    lda #SCROLLER_RASTER_LINE
    jsr waitForRasterLine
    lda scrollerFine
    sta $d016
    jmp !frame-
!done:
    rts

readTrainerKey:
    lda #F1_KEY_COLUMN
    sta $dc00
    lda $dc01
    ora rowsHeldByPortOne
    eor #$ff
    and #F1_KEY_ROW
    tax
    lda #$ff
    sta $dc00
    txa
    cmp trainerKeyHeld
    beq !done+
    sta trainerKeyHeld
    cmp #0
    beq !done+
    lda invincible
    eor #1
    sta invincible
    jmp showTrainerState
!done:
    rts

showTrainerState:
    ldx #TRAINER_STATE_LENGTH - 1
    lda invincible
    bne !on+
!off:
    lda trainerOffText,x
    sta TRAINER_STATE,x
    dex
    bpl !off-
    rts
!on:
    lda trainerOnText,x
    sta TRAINER_STATE,x
    dex
    bpl !on-
    rts

waitForRasterLine:
!wait:
    cmp $d012
    bne !wait-
    rts

prepareIntroScreen:
    jsr waitForFrame
    lda #D011_BITMAP_SCREEN_OFF
    sta $d011
    lda #0
    sta $d015
    lda #LOGO_BACKGROUND
    sta $d020
    sta $d021
    CopyPages(introLogoBitmap, INTRO_LOGO_BITMAP, ceil(LOGO_CELLS * 8 / 256))
    CopyPages(introLogoScreen, INTRO_SCREEN, ceil(LOGO_CELLS / 256))
    CopyPages(introLogoColors, COLOR_RAM, ceil(LOGO_CELLS / 256))
    CopyPages(introFont, INTRO_FONT, 4)
    ldx #0
!clear:
    lda #INTRO_SPACE
    sta TEXT_AREA,x
    sta TEXT_AREA + $100,x
    sta TEXT_AREA + TEXT_AREA_CELLS - $100,x
    lda #0
    sta GAP_ROW_BITMAP,x
    sta GAP_ROW_BITMAP + SCREEN_COLUMNS * 8 - $100,x
    inx
    bne !clear-
    ldx #SCREEN_COLUMNS - 1
    lda #SCROLLER_COLOR
!scrollerColor:
    sta COLOR_RAM + SCROLLER_ROW * SCREEN_COLUMNS,x
    dex
    bpl !scrollerColor-
    jsr drawIntroTexts
    jsr showTrainerState
    lda #<scrollerText
    sta zpText
    lda #>scrollerText
    sta zpText + 1
    lda #7
    sta scrollerFine
    lda $dd00
    and #~DD00_BANK_BITS
    ora #DD00_BANK_1
    sta $dd00
    lda #INTRO_D018
    sta $d018
    rts

copyPages:
    ldy #0
!copy:
    lda (zpTile),y
    sta (zpColorTarget),y
    iny
    bne !copy-
    inc zpTile + 1
    inc zpColorTarget + 1
    dex
    bne !copy-
    rts

drawIntroTexts:
    lda #<introTexts
    sta zpText
    lda #>introTexts
    sta zpText + 1
!line:
    ldy #0
    lda (zpText),y
    cmp #INTRO_TEXT_END
    bne !draw+
    rts
!draw:
    tax
    iny
    lda (zpText),y
    clc
    adc screenOffsetLow,x
    sta zpTile
    lda screenOffsetHigh,x
    adc #>INTRO_TEXT_SCREEN
    sta zpTile + 1
    lda (zpText),y
    clc
    adc colorRowLow,x
    sta zpColorTarget
    lda colorRowHigh,x
    adc #0
    sta zpColorTarget + 1
    iny
    lda (zpText),y
    sta introTextColor
    lda zpText
    clc
    adc #3
    sta zpText
    bcc !textStart+
    inc zpText + 1
!textStart:
    ldy #0
!character:
    lda (zpText),y
    beq !lineEnd+
    sta (zpTile),y
    lda introTextColor
    sta (zpColorTarget),y
    iny
    bne !character-
!lineEnd:
    iny
    tya
    clc
    adc zpText
    sta zpText
    bcc !line-
    inc zpText + 1
    jmp !line-

advanceScroller:
    lda scrollerFine
    sec
    sbc #SCROLLER_SPEED
    bcc !shift+
    sta scrollerFine
    rts
!shift:
    adc #8
    sta scrollerFine
    ldx #0
!move:
    lda SCROLLER_LINE + 1,x
    sta SCROLLER_LINE,x
    inx
    cpx #SCREEN_COLUMNS - 1
    bne !move-
    ldy #0
    lda (zpText),y
    bne !put+
    lda #<scrollerText
    sta zpText
    lda #>scrollerText
    sta zpText + 1
    lda (zpText),y
!put:
    sta SCROLLER_LINE + SCREEN_COLUMNS - 1
    inc zpText
    bne !done+
    inc zpText + 1
!done:
    rts

cycleIntroColors:
    inc introFrame
    lda introFrame
    lsr
    sta wavePhase
    ldx #SCREEN_COLUMNS - 1
!wave:
    txa
    clc
    adc wavePhase
    and #waveColorsEnd - waveColors - 1
    tay
    lda waveColors,y
    sta COLOR_RAM + WAVE_ROW * SCREEN_COLUMNS,x
    dex
    bpl !wave-
    lda introFrame
    lsr
    lsr
    and #pulseColorsEnd - pulseColors - 1
    tay
    lda pulseColors,y
    ldx #SCREEN_COLUMNS - 1
!pulse:
    sta COLOR_RAM + PULSE_ROW * SCREEN_COLUMNS,x
    dex
    bpl !pulse-
    rts

waveColors:
    .byte BLUE, LIGHT_BLUE, CYAN, WHITE, CYAN, LIGHT_BLUE, BLUE, PURPLE
    .byte RED, ORANGE, YELLOW, WHITE, YELLOW, ORANGE, RED, PURPLE
waveColorsEnd:
pulseColors:
    .byte GRAY, LIGHT_GRAY, WHITE, WHITE, WHITE, LIGHT_GRAY, GRAY, GRAY
pulseColorsEnd:

.encoding "screencode_mixed"

.macro IntroTextLine(row, text, color) {
    .if (text.size() > SCREEN_COLUMNS) .error "intro line too wide: " + text
    .byte row, floor((SCREEN_COLUMNS - text.size()) / 2), color
    .text text
    .byte 0
}

introTexts:
    IntroTextLine(11, "K&A+ has brought you trainer for", LIGHT_GRAY)
    IntroTextLine(WAVE_ROW, "P I X   Q U E S T", WHITE)
    IntroTextLine(15, "We cracked our own production LOL", LIGHT_GREEN)
    IntroTextLine(TRAINER_ROW, TRAINER_TEXT + "OFF", YELLOW)
    IntroTextLine(19, "music: No Name by Ramos (1995 Samar)", LIGHT_RED)
    IntroTextLine(PULSE_ROW, "press fire to start", WHITE)
    .byte INTRO_TEXT_END

scrollerText:
    .text "K&A+ has brought you trainer for PIX QUEST ...   "
    .text "We cracked our own production LOL ...   "
    .text "press F1 to toggle invincibility ...   "
    .text "run, jump, double jump and wall jump your way through the caves ...   "
    .text "red gems give 2 points, green 3, purple 4 ...   "
    .text "keys open the doors, so pick them all ...   "
    .text "watch out for stalactites, they fall when you come close, and stalagmites never move ...   "
    .text "no lives to lose, but every death is counted ...   "
    .text "joystick in port 1 or 2, or keys A D W and SHIFT ...   "
    .text "press fire to start ...                "
    .byte 0

introFont:
    .import binary "kaplus_font.bin"

scrollerFine:
    .byte 0
introFrame:
    .byte 0
wavePhase:
    .byte 0
introTextColor:
    .byte 0
trainerKeyHeld:
    .byte 0
trainerOffText:
    .text "OFF"
trainerOnText:
    .text "ON "
