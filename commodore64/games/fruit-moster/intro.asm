#import "kna-sprites.asm"

.encoding "screencode_mixed"

.const INTRO_BANK = $4000
.const INTRO_LOGO_SPRITES = INTRO_BANK
.const INTRO_CODE = INTRO_LOGO_SPRITES + KNA_SPRITE_COUNT * 64
.const INTRO_SCREEN = $5c00
.const INTRO_BITMAP = $6000
.const INTRO_FONT = $7800
.const DD00_BANK_BITS = %00000011
.const DD00_INTRO_BANK = %00000010
.const INTRO_D018 = (((INTRO_SCREEN - INTRO_BANK) / $400) << 4) | (((INTRO_FONT - INTRO_BANK) / $800) << 1)
.errorif (INTRO_D018 & %00001000) == 0, "the font address must select the upper bitmap too"
.const D011_BITMAP_SCREEN_ON = %00111011
.const D011_TEXT_SCREEN_ON = %00011011
.const D011_SCREEN_OFF = %00001011
.const D016_HIRES_40_COLUMNS = %00001000

.const INTRO_BACKGROUND = WHITE
.const EMPTY_BITMAP_CELL = (BLACK << 4) | INTRO_BACKGROUND
.const FIRST_SCREEN_LINE = 51
.const NAME_ROW = 4
.const NAME_ROWS = 13
.const TEXT_ROW = NAME_ROW + NAME_ROWS
.const BITMAP_BYTES = TEXT_ROW * SCREEN_COLUMNS * 8
.errorif INTRO_BITMAP + BITMAP_BYTES > INTRO_FONT, "the bitmap rows run into the font"
.const WAVE_ROW = TEXT_ROW + 1
.const TRAINER_ROW = TEXT_ROW + 2
.const PULSE_ROW = TEXT_ROW + 6
.const SCROLLER_ROW = TEXT_ROW + 7
.const INTRO_TEXT_ROWS = SCROLLER_ROW - TEXT_ROW + 1
.const TRAINER_STATE_COLUMN = 36
.const TRAINER_STATE = INTRO_SCREEN + TRAINER_ROW * SCREEN_COLUMNS + TRAINER_STATE_COLUMN
.const SCROLLER_LINE = INTRO_SCREEN + SCROLLER_ROW * SCREEN_COLUMNS
.const SCROLLER_SPEED = 2

.const FIRST_MUSIC_RASTER_LINE = 252
.const SECOND_MUSIC_RASTER_LINE = 96
.const TEXT_RASTER_LINE = FIRST_SCREEN_LINE + TEXT_ROW * 8 - 1
.const SCROLLER_RASTER_LINE = FIRST_SCREEN_LINE + SCROLLER_ROW * 8 - 1

.const LOGO_COLUMN_WIDTH = 24
.const LOGO_ROW_HEIGHT = 21
.const LOGO_Y = 50
.const LOGO_LEFT_LIMIT = 24
.const LOGO_RIGHT_LIMIT = 24 + 320 - KNA_SPRITE_COLUMNS * LOGO_COLUMN_WIDTH

.const KEY_ONE = %00000001
.const KEY_TWO = %00001000
.const KEY_THREE = %00000010
.const KEY_P = %00000100
.const KEY_F1 = %00100000
.const KEY_F3 = %01000000
.const LEVEL_SKIPPER_KEYS = KEY_THREE | KEY_P | KEY_F3

.var introTextColors = List().add(BLUE, BLACK, RED, RED, RED, PURPLE, BLACK, BLACK).lock()

* = INTRO_LOGO_SPRITES "Intro logo sprites"
    KnaSprites()

* = INTRO_CODE "Intro"
runIntro:
    jsr prepareIntroScreen
!frame:
    lda #FIRST_MUSIC_RASTER_LINE
    jsr waitForRasterLine
    lda #D011_BITMAP_SCREEN_ON
    sta $d011
    lda #D016_HIRES_40_COLUMNS
    sta $d016
    jsr music.play
    jsr moveLogo
    jsr advanceScroller
    jsr cycleIntroColors
    jsr readInput
    jsr readIntroKeys
    jsr toggleTrainers
    lda inputPressed
    and #INPUT_FIRE
    bne !done+
    lda #SECOND_MUSIC_RASTER_LINE
    jsr waitForRasterLine
    jsr music.play
    lda #TEXT_RASTER_LINE
    jsr waitForRasterLine
    lda #D011_TEXT_SCREEN_ON
    sta $d011
    lda #SCROLLER_RASTER_LINE
    jsr waitForRasterLine
    lda scrollerFine
    sta $d016
    jmp !frame-
!done:
    lda #D011_SCREEN_OFF
    sta $d011
    lda #0
    sta $d015
    sta $d010
    rts

waitForRasterLine:
    cmp $d012
    bne waitForRasterLine
    rts

prepareIntroScreen:
    lda #FIRST_MUSIC_RASTER_LINE
    jsr waitForRasterLine
    lda #D011_SCREEN_OFF
    sta $d011
    lda #INTRO_BACKGROUND
    sta $d020
    sta $d021
    ldx #SCREEN_COLUMNS - 1
!column:
    .for (var row = 0; row < INTRO_TEXT_ROWS; row++) {
        lda #introTextColors.get(row)
        sta COLOR_RAM + (TEXT_ROW + row) * SCREEN_COLUMNS,x
    }
    dex
    bpl !column-

    .for (var sprite = 0; sprite < KNA_SPRITE_COUNT; sprite++) {
        lda #LOGO_Y + floor(sprite / KNA_SPRITE_COLUMNS) * LOGO_ROW_HEIGHT
        sta $d001 + sprite * 2
        lda #KNA_SPRITE_COLOR
        sta $d027 + sprite
    }
    lda #KNA_SHARED_COLOR_1
    sta $d025
    lda #KNA_SHARED_COLOR_2
    sta $d026
    lda #0
    sta $d01b
    sta $d017
    sta $d01d
    jsr moveLogo
    lda #$ff
    sta $d01c
    sta $d015

    jsr restartScroller
    lda $dd00
    and #~DD00_BANK_BITS
    ora #DD00_INTRO_BANK
    sta $dd00
    lda #INTRO_D018
    sta $d018
    lda #music.startSong - 1
    jmp music.init

moveLogo:
    lda logoX
    clc
    adc logoStep
    sta logoX
    cmp #LOGO_LEFT_LIMIT
    beq !turn+
    cmp #LOGO_RIGHT_LIMIT
    bne !place+
!turn:
    lda #0
    sec
    sbc logoStep
    sta logoStep
!place:
    ldy #0
    .for (var column = 0; column < KNA_SPRITE_COLUMNS; column++) {
        lda logoX
        clc
        adc #column * LOGO_COLUMN_WIDTH
        sta $d000 + column * 2
        sta $d000 + (column + KNA_SPRITE_COLUMNS) * 2
        bcc !onLeftSide+
        tya
        ora #%00010001 << column
        tay
    !onLeftSide:
    }
    sty $d010
    rts

readIntroKeys:
    lda introKeys
    sta introKeysHeld
    lda #$ff
    sta $dc00
    lda $dc01
    eor #$ff
    sta rowsHeldByPortOne
    lda #%01111111
    jsr readKeyColumn
    and #KEY_ONE | KEY_TWO
    sta introKeys
    lda #%11111110
    jsr readKeyColumn
    and #%00110000
    asl
    ora introKeys
    sta introKeys
    lda #%11111101
    jsr readKeyColumn
    and #%00000001
    asl
    ora introKeys
    sta introKeys
    lda #%11011111
    jsr readKeyColumn
    and #%00000010
    asl
    ora introKeys
    sta introKeys
    lda introKeysHeld
    eor #$ff
    and introKeys
    sta introKeysPressed
    rts

readKeyColumn:
    sta $dc00
    lda $dc01
    ora rowsHeldByPortOne
    eor #$ff
    pha
    lda #$ff
    sta $dc00
    pla
    rts

readShiftKeys:
    lda #%11111101
    jsr readKeyColumn
    and #%10000000
    bne !held+
    lda #%10111111
    jsr readKeyColumn
    and #%00010000
!held:
    rts

toggleTrainers:
    ldx #0
    lda introKeysPressed
    and #KEY_F1
    beq !digits+
    jsr readShiftKeys
    beq toggleTrainer
    inx
    bne toggleTrainer
!digits:
    lda introKeysPressed
    and #KEY_ONE
    bne toggleTrainer
    inx
    lda introKeysPressed
    and #KEY_TWO
    bne toggleTrainer
    inx
    lda introKeysPressed
    and #LEVEL_SKIPPER_KEYS
    bne toggleTrainer
    rts

toggleTrainer:
    ldy trainerStateOffsets,x
    lda trainers,x
    eor #1
    sta trainers,x
    bne !on+
    ShowTrainerState("OFF")
    rts
!on:
    ShowTrainerState("ON ")
    rts

restartScroller:
    lda #<scrollerText
    sta zpText
    lda #>scrollerText
    sta zpText + 1
    rts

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
    jsr restartScroller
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
    .byte BLACK, BLUE, BLUE, PURPLE, PURPLE, RED, RED, BROWN
    .byte BROWN, RED, RED, PURPLE, PURPLE, BLUE, BLUE, BLACK
waveColorsEnd:
pulseColors:
    .byte BLACK, BLACK, BLACK, DARK_GRAY, GRAY, GRAY, DARK_GRAY, BLACK
pulseColorsEnd:

.macro ShowTrainerState(state) {
    .for (var i = 0; i < state.size(); i++) {
        lda #state.charAt(i)
        sta TRAINER_STATE + i,y
    }
}

scrollerText:
    .text "K&A+ has brought you trainer +3 for FRUIT MONSTER ...   "
    .text "We cracked our own production LOL ...   "
    .text "Lotsa greetings to our readers !!   "
    .text "All the best from Komek and Tomek!   "
    .text "Enjoy this little production   "
    .text "Eat every banana, cherry and apple on five levels, from the garden to outer space, and keep away from everything that moves ...   "
    .byte 0

trainers:
invincibility:
    .byte 0
unlimitedLives:
    .byte 0
levelSkipper:
    .byte 0
trainerStateOffsets:
    .byte 0, SCREEN_COLUMNS, SCREEN_COLUMNS * 2
logoX:
    .byte (LOGO_LEFT_LIMIT + LOGO_RIGHT_LIMIT) / 2
logoStep:
    .byte 1
scrollerFine:
    .byte 7
introFrame:
    .byte 0
wavePhase:
    .byte 0
introKeys:
    .byte 0
introKeysHeld:
    .byte 0
introKeysPressed:
    .byte 0
rowsHeldByPortOne:
    .byte 0
.errorif * > INTRO_SCREEN, "the intro code runs into its screen"

.macro IntroTextRow(text, column) {
    .errorif column + text.size() > SCREEN_COLUMNS, "intro line too wide"
    .fill column, CH_SPACE
    .text text
    .fill SCREEN_COLUMNS - column - text.size(), CH_SPACE
}

.macro CenteredIntroTextRow(text) {
    IntroTextRow(text, floor((SCREEN_COLUMNS - text.size()) / 2))
}

* = INTRO_SCREEN "Intro screen"
    .fill NAME_ROW * SCREEN_COLUMNS, EMPTY_BITMAP_CELL
    .import binary "intro_name_colors.bin"
    CenteredIntroTextRow("Trainer +3 brought to you by K&A+")
    CenteredIntroTextRow("We cracked our own production LOL")
    IntroTextRow("F1 or 1 - Invincibility:           OFF", 1)
    IntroTextRow("F2 or 2 - Unlimited lives:         OFF", 1)
    IntroTextRow("F3 or 3 - Level skipper, P key:    OFF", 1)
    CenteredIntroTextRow("Music: Variation by Ramos")
    CenteredIntroTextRow("Press FIRE or SHIFT to start")
    IntroTextRow("", 0)

* = INTRO_SCREEN + $3f8 "Intro logo pointers"
    .fill KNA_SPRITE_COUNT, (INTRO_LOGO_SPRITES - INTRO_BANK) / 64 + i

* = INTRO_BITMAP "Intro bitmap"
    .fill NAME_ROW * SCREEN_COLUMNS * 8, 0
    .import binary "intro_name_bitmap.bin"
.errorif * != INTRO_BITMAP + BITMAP_BYTES, "the name picture has the wrong size"

* = INTRO_FONT "Intro font"
    .import binary "kaplus_font.bin"
