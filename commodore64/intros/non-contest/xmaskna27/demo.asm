#import "kna-sprites.asm"
#import "greeting_data.asm"
#import "snow_caption.asm"
#import "credits.asm"
#import "snowman.asm"
#import "corner_logos.asm"

.var music = LoadSid("Xmas_87.sid")

.const PROCESSOR_PORT = $01
.const RAM_UNDER_BASIC = $36
.const CHARACTER_ROM_VISIBLE = $33
.const ALL_ROMS_AND_IO = $37
.const CHARACTER_ROM = $d000
.const RESET_STORING_X_IN_HORIZONTAL_CONTROL = $fcef
.const STACK_TOP = $ff
.const SID = $d400
.const SID_REGISTER_COUNT = $19
.const SID_VOLUME = $d418
.const VOLUME_LEVELS = 16
.const VOLUME_WRITE_SIZE = 3
.var volumeWrites = List()
.for (var offset = 0; offset < music.size - 2; offset++) {
    .if ((music.getData(offset) & $ff) == $8d && (music.getData(offset + 1) & $ff) == (<SID_VOLUME) && (music.getData(offset + 2) & $ff) == (>SID_VOLUME)) {
        .eval volumeWrites.add(offset)
    }
}
.assert "The tune must write its volume in known places", volumeWrites.size(), 3
.const IRQ_VECTOR = $0314
.const IRQ_EXIT = $ea81
.const CIA1_INTERRUPT_CONTROL = $dc0d
.const CIA1_TIMER = $dc04
.const ALL_CIA_INTERRUPTS_OFF = $7f
.const BORDER = $d020
.const BACKGROUND = $d021
.const SCREEN_CONTROL = $d011
.const RASTER = $d012
.const MEMORY_SETUP = $d018
.const HORIZONTAL_CONTROL = $d016
.const VIDEO_BANK = $dd00
.const VIDEO_BANK_BITS = $03
.const TEXT_VIDEO_BANK = $03
.const PICTURE_VIDEO_BANK = $02
.const SINGLE_COLOR_40_COLUMNS = $c8
.const MULTICOLOR_40_COLUMNS = $d8
.const BITMAP_MODE = $20
.const INTERRUPT_STATUS = $d019
.const INTERRUPT_ENABLE = $d01a
.const RASTER_INTERRUPT_ON = $01
.const ALL_VIC_INTERRUPTS_ACKNOWLEDGED = $ff

.const SPRITE_X = $d000
.const SPRITE_Y = $d001
.const SPRITE_X_HIGH_BITS = $d010
.const SPRITES_ENABLED = $d015
.const SPRITES_EXPANDED_Y = $d017
.const SPRITES_BEHIND_SCREEN = $d01b
.const SPRITES_MULTICOLOR = $d01c
.const SPRITES_EXPANDED_X = $d01d
.const SPRITE_SHARED_COLOR_1 = $d025
.const SPRITE_SHARED_COLOR_2 = $d026
.const SPRITE_COLORS = $d027
.const SPRITE_WIDTH = 24
.const SPRITE_HEIGHT = 21
.const SCREEN_LEFT_IN_SPRITE_COORDINATES = 24
.const ALL_SPRITES = $ff

.const TEXT_MODE_25_ROWS = $1b
.const TEXT_MODE_24_ROWS = $13
.const RASTER_COMPARE_ABOVE_255 = $80
.const RASTER_LINES = 312
.const FRAME_TOP_LINE = 300
.const MUSIC_LINE = 64
.const BORDER_OPENING_LINE = 249
.const BORDER_PATTERN = $3fff

.const SCREEN = $0400
.const COLOR_RAM = $d800
.const SPRITE_POINTERS = SCREEN + $03f8
.const SCREEN_COLUMNS = 40
.const SCREEN_ROWS = 25
.const SCREEN_QUARTER = SCREEN_COLUMNS * SCREEN_ROWS / 4

.const LOGO_SPRITES = $0e00
.const PACKAGED_MUSIC = $1000
.const MUSIC_PAGES = ceil(music.size / 256)
.const MUSIC_VARIABLES = $02c0
.const MUSIC_VARIABLES_SIZE = $15
.const TREE_CODE = $3c80
.const REMEMBERED_SCREEN = $2000
.const REMEMBERED_COLORS = $2400
.const ASTERISKS_IN_CELL = $2800

.const PICTURE_BANK_START = $4000
.const PICTURE_BITMAP = $6000
.const PICTURE_SCREEN = $6000
.const PICTURE_LOGO_SPRITES = $6400
.const PICTURE_SPRITE_POINTERS = PICTURE_SCREEN + $03f8
.const PICTURE_BORDER_PATTERN = $7fff
.const PICTURE_MEMORY_SETUP = (PICTURE_SCREEN - PICTURE_BANK_START) / $0400 * 16 + (PICTURE_BITMAP - PICTURE_BANK_START) / $0400
.const SNOWMAN_BITMAP = PICTURE_BITMAP + (SNOWMAN_TOP * SCREEN_COLUMNS + SNOWMAN_LEFT) * 8

.const LOGO_WIDTH = KNA_SPRITE_COLUMNS * SPRITE_WIDTH
.const LOGO_TOP = 20
.const LOGO_TOP_ROW_SPRITES = (1 << KNA_SPRITE_COLUMNS) - 1
.const LOGO_BOTTOM_LINE = 252
.const LOGO_CLIMB = LOGO_TOP + RASTER_LINES - LOGO_BOTTOM_LINE
.const LOGO_CLIMB_LINES_PER_FRAME = 2
.const LOGO_CLIMBING = LOGO_CLIMB_LINES_PER_FRAME
.const LOGO_RETURNING = $100 - LOGO_CLIMB_LINES_PER_FRAME
.const BOUNCES_BEFORE_CROSSING = 2
.const LOGO_FIRST_LEFT = 2
.const LOGO_TRAVEL = 222
.const LOGO_LAST_LEFT = LOGO_FIRST_LEFT + LOGO_TRAVEL

.const LOGO_PIXELS_PER_FRAME = 3
.const MOVING_RIGHT = LOGO_PIXELS_PER_FRAME
.const MOVING_LEFT = $100 - LOGO_PIXELS_PER_FRAME
.const FRAMES_PER_ROW = 10
.const FALL_FRAMES = SCREEN_ROWS * FRAMES_PER_ROW
.const FRAMES_BETWEEN_RELEASES = 11
.const GROUP_COUNT = 23
.const POINT_A = 0
.const POINT_B = round(LOGO_WIDTH * 0.33)
.const POINT_C = round(LOGO_WIDTH * 0.66)
.const POINT_D = LOGO_WIDTH - 1
.var releasePointList = List().add(POINT_A, POINT_B, POINT_C, POINT_D).lock()
.const ASTERISK_CHAR = 42
.const INVERTED_ASTERISK_CHAR = ASTERISK_CHAR + 128
.const ASTERISK_COLOR = LIGHT_GRAY
.const NO_GROUP = $ff
.const FAST_ASTERISK_EVERY = 3
.const FAST_ROWS_PER_STEP = 2
.const FAST_FLAG = $80
.const LANDED_ASTERISK = $ff
.var nearbyColumnList = List().add(0, 1, -1, 2, -2, 3, -3).lock()
.const RANDOM_INCREMENT = 17
.const ONE_THIRD_OF_BYTE = 85

.const FRAMES_PER_SECOND = 50
.const FRAMES_BEFORE_CLEARING = 3.5 * FRAMES_PER_SECOND
.const FRAMES_PER_FADE_STEP = 3
.const BACKGROUND_COLOR = WHITE
.const SPACE_CHAR = 32
.var fadeColorList = List().add(BLACK, DARK_GRAY, GRAY, LIGHT_GRAY, BACKGROUND_COLOR).lock()

.const OPENING_CAPTION = "GREY SNOW FROM BYTOM ;)"
.const OPENING_CAPTION_ROW = 6
.const OPENING_CAPTION_COLUMN = floor((SCREEN_COLUMNS - OPENING_CAPTION.size()) / 2)
.const ABOVE_SNOW_FLAG = $10
.const OPENING_CAPTION_COLOR = BLACK | ABOVE_SNOW_FLAG
.const OPENING_CAPTION_BLINKS = 4
.const OPENING_CAPTION_VISIBLE_FRAMES = 15
.const OPENING_CAPTION_HIDDEN_FRAMES = 10
.const ROWS_WIPED_BEFORE_CAPTION = ceil(SCREEN_ROWS / 2)

.const TREE_DISPLAY_FRAMES = 8.5 * FRAMES_PER_SECOND
.const MUSIC_FADED_OUT_FRAMES = 226 * FRAMES_PER_SECOND
.const FRAMES_PER_WISHES_CHAR = 4
.const FRAMES_BEFORE_FINALE = 1.5 * FRAMES_PER_SECOND
.const FINALE_NOT_STARTED = 0
.const FINALE_CIRCLES = 1
.const FINALE_FALLING = 2
.const CIRCLE_STEPS = 256
.const CIRCLE_TOP_STEP = 0
.const CIRCLE_BOTTOM_STEP = 128
.const CIRCLE_LEFT_STEP = 192
.const CIRCLE_RADIUS_X = LOGO_TRAVEL / 2
.const CIRCLE_CENTER_LEFT = LOGO_FIRST_LEFT + CIRCLE_RADIUS_X
.const CIRCLE_RADIUS_Y = (LOGO_BOTTOM_LINE - LOGO_TOP) / 2
.const CIRCLE_CENTER_LINE = LOGO_TOP + CIRCLE_RADIUS_Y
.const LEFT_EDGE_VISITS_FROM_TOP = 3
.const LEFT_EDGE_VISITS_FROM_BOTTOM = 2
.const LOGO_FALL_LINES_PER_FRAME = 3
.const FINALE_WIPE_FRAMES = SCREEN_ROWS
.const WIPE_START_LEFT_AT_TOP = CIRCLE_CENTER_LEFT + FINALE_WIPE_FRAMES * LOGO_PIXELS_PER_FRAME
.const WIPE_START_LEFT_AT_BOTTOM = CIRCLE_CENTER_LEFT - FINALE_WIPE_FRAMES * LOGO_PIXELS_PER_FRAME
.const FRAMES_PER_CREDITS_CHAR = 4
.const PIXELS_PER_ROW = 8
.const FIRST_NAMES_ROW = CREDITS_CAPTION_ROW + 1
.var musicVolumePercents = List().add(100, 80, 60, 40).lock()
.const FRAMES_TO_SECOND_FADE = 1 * FRAMES_PER_SECOND
.const FRAMES_TO_THIRD_FADE = 3 * FRAMES_PER_SECOND
.const FRAMES_BEFORE_MUSIC_STOPS = 1 * FRAMES_PER_SECOND
.const CENTERED_LOGO_FRAMES = 2 * FRAMES_PER_SECOND
.const SCREEN_TOP_IN_SPRITE_COORDINATES = 50
.const SCREEN_CENTER_X = 160
.const SCREEN_CENTER_Y = 100
.const LOGO_CENTERED_LEFT = SCREEN_CENTER_X - LOGO_WIDTH / 2
.const LOGO_CENTERED_LINE = SCREEN_TOP_IN_SPRITE_COORDINATES + SCREEN_CENTER_Y - KNA_SPRITE_ROWS * SPRITE_HEIGHT / 2
.const LOGO_CENTERING_PIXELS_PER_FRAME = 2
.var farewellLines = List().add("THX 4 WATCHING!", "BYE !").lock()
.const FAREWELL_FIRST_ROW = ceil((LOGO_CENTERED_LINE - SCREEN_TOP_IN_SPRITE_COORDINATES + KNA_SPRITE_ROWS * SPRITE_HEIGHT) / 8)
.const FAREWELL_ROW_STEP = 2
.const FAREWELL_COLOR = BLACK
.const FRAMES_BEFORE_TOP_FILL = 5 * FRAMES_PER_SECOND
.const TOP_FILL_MILLISECONDS = 130
.const TOP_FILL_FRAMES = TOP_FILL_MILLISECONDS * FRAMES_PER_SECOND / 1000
.const SHORT_TOP_FILL_FRAMES = floor(TOP_FILL_FRAMES)
.const LONG_TOP_FILL_FRAMES = ceil(TOP_FILL_FRAMES)
.const FRAMES_BEFORE_CORNER_LOGOS = 5 * FRAMES_PER_SECOND
.const SINGLE_LOGOS_FRAMES = 3 * FRAMES_PER_SECOND
.const CORNER_LOGOS_PAUSE_FRAMES = 1 * FRAMES_PER_SECOND
.const FRAMES_PER_SHUFFLE = FRAMES_PER_SECOND / 2
.const FIRST_SHUFFLE_STEP = SINGLE_LOGO_STEPS + 1
.const CORNER_LOGO_STEPS = FIRST_SHUFFLE_STEP + shuffledLogos.size()
.const FULL_GREETING_FRAMES = 4 * FRAMES_PER_SECOND
.const WISHES_COLOR = BLACK
.const WISHES_FIRST_ROW = 1
.const WISHES_ROW_STEP = 2
.var wishesLines = List().add("THE WHOLE EDITORIAL TEAM", "OF K&A+ WISHES YOU:").lock()
.const FRAMES_PER_LETTER = FRAMES_PER_SECOND / 2
.const PACKAGED_CHARSET = $4000
.const GREETING_CHARSET = $3000
.const SCREEN_0400_CHARSET_3000 = $1c
.const FRAMES_PER_TREE_LINE = 5
.const BRANCH_LEFT_CHAR = 78
.const BRANCH_RIGHT_CHAR = 77
.const BRANCH_LINES_PER_COLOR = 5
.var branchColorList = List().add(GREEN, LIGHT_GREEN).lock()
.const TRUNK_COLOR = BROWN
.const FRAMES_PER_BLINK_STEP = FRAMES_PER_SECOND / 5
.var trunkBlinkColorList = List().add(YELLOW, BROWN, ORANGE, BROWN, ORANGE, BROWN).lock()
.const BRANCH_BLINKS = 3
.const FRAMES_PER_BRANCH_LINE = 4
.const FRAMES_PER_BRANCH_SWAP = BRANCH_LINES_PER_COLOR * FRAMES_PER_BRANCH_LINE + FRAMES_PER_BLINK_STEP
.const TREE_BLINK_STEPS = trunkBlinkColorList.size() + BRANCH_BLINKS * 2
.const BRANCH_COLOR_SWAP = GREEN ^ LIGHT_GREEN
.const HEADER_BLINKS = 2
.const HEADER_BLINK_STEPS = HEADER_BLINKS * 2
.const LETTERS_BLINKS = 1
.const GREETING_BLINK_STEPS = HEADER_BLINK_STEPS + LETTERS_BLINKS * 2
.const LETTERS_RECOLORED_PER_FRAME = 2
.const TREE_TOP = 1
.const TRUNK_TOP = TREE_TOP + 1
.const TRUNK_LINES = 22
.const TRUNK_LEFT_COLUMN = SCREEN_COLUMNS / 2 - 1
.var trunkLeftShapes = List().add(225, 245, 244).lock()
.var trunkRightShapes = List().add(97, 246, 231).lock()
.var branchWidthList = List().add(1, 1, 2, 3, 4, 2, 3, 4, 5, 6, 4, 5, 6, 7, 8, 6, 7, 8, 9, 10).lock()

.function trunkShape(shapes, line) {
    .return shapes.get(floor(line * shapes.size() / TRUNK_LINES))
}

.const screenPointer = $fb
.const colorPointer = $fd
.const rememberedScreenPointer = $f7
.const rememberedColorPointer = $f9
.const asterisksInCellPointer = $f5

.assert "Logo must stay on the screen", LOGO_LAST_LEFT + LOGO_WIDTH <= 320, true
.assert "Logo must reach the lower border exactly", mod(LOGO_CLIMB, LOGO_CLIMB_LINES_PER_FRAME), 0
.assert "Logo must cross between two bounces", LOGO_CLIMB / LOGO_CLIMB_LINES_PER_FRAME < LOGO_TRAVEL / LOGO_PIXELS_PER_FRAME, true
.assert "Logo must reach both turning points exactly", mod(LOGO_TRAVEL, LOGO_PIXELS_PER_FRAME), 0
.assert "Groups must never share a line", FRAMES_BETWEEN_RELEASES >= FRAMES_PER_ROW, true
.assert "A group must land before it is released again", GROUP_COUNT * FRAMES_BETWEEN_RELEASES > FALL_FRAMES, true
.assert "Fast rows are calculated by one shift", FAST_ROWS_PER_STEP, 2
.assert "All points must release before the group leaves the first line", releasePointList.size() <= FRAMES_PER_ROW, true

.macro ForGroup(cellRoutine, canLand) {
    lda groupRows,x
    .if (canLand) {
        sta fallRow
        tay
        dey
        sty previousFallRow
    }
    tay
    jsr pointAtRow
    .for (var point = 0; point < releasePointList.size(); point++) {
        ldy groupColumns + point * GROUP_COUNT,x
        bmi notSlow
        jsr cellRoutine
        .if (canLand) {
            bcc notSlow
            lda #LANDED_ASTERISK
            sta groupColumns + point * GROUP_COUNT,x
        }
    notSlow:
    }
    lda groupRows,x
    asl
    cmp #SCREEN_ROWS
    bcs fastLanded
    .if (canLand) {
        sta fallRow
        tay
        dey
        dey
        sty previousFallRow
    }
    tay
    jsr pointAtRow
    .for (var point = 0; point < releasePointList.size(); point++) {
        lda groupColumns + point * GROUP_COUNT,x
        bpl notFast
        cmp #LANDED_ASTERISK
        beq notFast
        and #FAST_FLAG - 1
        tay
        jsr cellRoutine
        .if (canLand) {
            bcc notFast
            lda #LANDED_ASTERISK
            sta groupColumns + point * GROUP_COUNT,x
        }
    notFast:
    }
fastLanded:
}

BasicUpstart2(start)
*=$0810 "Code"
start:
    jsr unpackMusic
    jsr unpackSnowman
    jsr rememberScreen
    lda CIA1_TIMER
    sta randomValue
    sei
    lda #ALL_CIA_INTERRUPTS_OFF
    sta CIA1_INTERRUPT_CONTROL
    lda CIA1_INTERRUPT_CONTROL
    lda #CHARACTER_ROM_VISIBLE
    sta PROCESSOR_PORT
    jsr unpackCharset
    jsr unpackLogoChars
    lda #RAM_UNDER_BASIC
    sta PROCESSOR_PORT
    jsr startMusic
    lda #0
    sta BORDER_PATTERN
    lda #BACKGROUND_COLOR
    sta BACKGROUND
    jsr setupLogo
    jsr placeLogo
    jsr waitForNextBorderOpening
    lda #TEXT_MODE_25_ROWS
    sta SCREEN_CONTROL
    lda #ALL_VIC_INTERRUPTS_ACKNOWLEDGED
    sta INTERRUPT_STATUS
    lda #RASTER_INTERRUPT_ON
    sta INTERRUPT_ENABLE
    cli
mainLoop:
    jmp mainLoop

unpackMusic:
    ldx #MUSIC_PAGES
    ldy #0
unpackMusicByte:
    lda packagedPage: PACKAGED_MUSIC,y
    sta musicPage: music.location,y
    iny
    bne unpackMusicByte
    inc packagedPage + 1
    inc musicPage + 1
    dex
    bne unpackMusicByte
    rts

startMusic:
    lda #0
    ldx #MUSIC_VARIABLES_SIZE - 1
clearMusicVariable:
    sta MUSIC_VARIABLES,x
    dex
    bpl clearMusicVariable
    lda #music.startSong - 1
    jmp music.init

rememberScreen:
    ldx #0
rememberCells:
    .for (var quarter = 0; quarter < 4; quarter++) {
        lda SCREEN + quarter * SCREEN_QUARTER,x
        sta REMEMBERED_SCREEN + quarter * SCREEN_QUARTER,x
        lda COLOR_RAM + quarter * SCREEN_QUARTER,x
        and #$0f
        sta REMEMBERED_COLORS + quarter * SCREEN_QUARTER,x
        lda #0
        sta ASTERISKS_IN_CELL + quarter * SCREEN_QUARTER,x
    }
    inx
    cpx #SCREEN_QUARTER
    bne rememberCells
    rts

setupLogo:
    lda #0
    sta SPRITES_ENABLED
    sta SPRITES_EXPANDED_X
    sta SPRITES_EXPANDED_Y
    sta SPRITES_BEHIND_SCREEN
    lda #ALL_SPRITES
    sta SPRITES_MULTICOLOR
    lda #KNA_SHARED_COLOR_1
    sta SPRITE_SHARED_COLOR_1
    lda #KNA_SHARED_COLOR_2
    sta SPRITE_SHARED_COLOR_2
    ldx #KNA_SPRITE_COUNT - 1
setupLogoSprite:
    txa
    clc
    adc #LOGO_SPRITES / 64
    sta SPRITE_POINTERS,x
    lda #KNA_SPRITE_COLOR
    sta SPRITE_COLORS,x
    dex
    bpl setupLogoSprite
    rts

waitForNextBorderOpening:
    lda #<openBorders
    sta IRQ_VECTOR
    lda #>openBorders
    sta IRQ_VECTOR + 1
    lda #BORDER_OPENING_LINE
    sta RASTER
    rts

waitForNextMusicLine:
    lda #<playMusic
    sta IRQ_VECTOR
    lda #>playMusic
    sta IRQ_VECTOR + 1
    lda #MUSIC_LINE
    sta RASTER
    rts

waitForNextFrameTop:
    lda #<showLogo
    sta IRQ_VECTOR
    lda #>showLogo
    sta IRQ_VECTOR + 1
    lda #<FRAME_TOP_LINE
    sta RASTER
    rts

openBorders:
    lda #TEXT_MODE_24_ROWS | RASTER_COMPARE_ABOVE_255
    ora pictureMode
    sta SCREEN_CONTROL
    lda spritesFromBorderOpening
    sta SPRITES_ENABLED
    jsr waitForNextFrameTop
    asl INTERRUPT_STATUS
    cli
    jsr updateFrame
    jsr clearScreenLines
    jsr blinkOpeningCaption
    jsr drawTree
    jsr showGreeting
    jsr showCredits
    jsr showSnowman
    jsr showCornerLogos
    jmp IRQ_EXIT

showLogo:
    lda #TEXT_MODE_25_ROWS
    ora pictureMode
    sta SCREEN_CONTROL
    jsr selectVideoBank
    jsr placeLogo
    lda spritesFromFrameTop
    sta SPRITES_ENABLED
    jsr waitForNextMusicLine
    asl INTERRUPT_STATUS
    jmp IRQ_EXIT

playMusic:
    jsr waitForNextBorderOpening
    asl INTERRUPT_STATUS
    jsr playTune
    jmp countMusicFrame

updateFrame:
    jsr moveLogoAlongTrack
    jsr moveGroups
    jmp releaseAsterisks

moveLogo:
    lda logoLeft
    clc
    adc logoDirection
    sta logoLeft
    cmp #LOGO_LAST_LEFT
    beq turnLeft
    cmp #LOGO_FIRST_LEFT
    bne logoMoved
    lda #MOVING_RIGHT
    sta logoDirection
    jmp countBounce
logoMoved:
    rts
turnLeft:
    lda #MOVING_LEFT
    sta logoDirection
    jmp countBounce

placeLogo:
    lda #0
    sta logoHighBits
    .for (var column = 0; column < KNA_SPRITE_COLUMNS; column++) {
        lda logoLeft
        clc
        adc #SCREEN_LEFT_IN_SPRITE_COORDINATES + column * SPRITE_WIDTH
        sta SPRITE_X + column * 2
        sta SPRITE_X + (column + KNA_SPRITE_COLUMNS) * 2
        bcc columnPlaced
        lda logoHighBits
        ora #(1 << column) | (1 << (column + KNA_SPRITE_COLUMNS))
        sta logoHighBits
    columnPlaced:
    }
    lda logoHighBits
    sta SPRITE_X_HIGH_BITS
    lda #0
    sta spritesFromFrameTop
    sta spritesFromBorderOpening
    .for (var row = 0; row < KNA_SPRITE_ROWS; row++) {
        lda logoLine
        clc
        adc #row * SPRITE_HEIGHT
        tay
        lda logoLineHigh
        adc #0
        beq rowAboveLine256
        cpy #<RASTER_LINES
        bcc enableFromBorderOpening
        tya
        sbc #<RASTER_LINES
        tay
    rowAboveLine256:
        lda spritesFromFrameTop
        ora #LOGO_TOP_ROW_SPRITES << (row * KNA_SPRITE_COLUMNS)
        sta spritesFromFrameTop
        cpy #<RASTER_LINES
        bcc placeRow
    enableFromBorderOpening:
        lda spritesFromBorderOpening
        ora #LOGO_TOP_ROW_SPRITES << (row * KNA_SPRITE_COLUMNS)
        sta spritesFromBorderOpening
    placeRow:
        .for (var column = 0; column < KNA_SPRITE_COLUMNS; column++) {
            sty SPRITE_Y + (column + row * KNA_SPRITE_COLUMNS) * 2
        }
    }
    rts

releaseAsterisks:
    dec framesToNextRelease
    bne releaseAtNextPoint
    lda logoClimb
    ora snowStopped
    bne waitForLogo
    lda snowCaptionRunning
    beq releaseIntervalChosen
    lda randomValue
    lsr
    lsr
    lsr
    lsr
    lsr
    lsr
releaseIntervalChosen:
    clc
    adc #FRAMES_BETWEEN_RELEASES
    sta framesToNextRelease
    ldx releasingGroup
    inx
    cpx #GROUP_COUNT
    bne groupChosen
    ldx #0
groupChosen:
    stx releasingGroup
    lda #0
    sta groupRows,x
    sta nextPoint
    lda #FRAMES_PER_ROW
    sta framesToNextRow,x
releaseAtNextPoint:
    ldy nextPoint
    cpy #releasePointList.size()
    beq allPointsReleased
    inc nextPoint
    lda releasingGroup
    clc
    adc pointColumnStarts,y
    tax
    lda releasePoints,y
    clc
    adc logoLeft
    ror
    lsr
    lsr
    jsr shiftRandomly
    jsr preferOpenColumn
    sta releaseColumn
    dec asterisksToNextFast
    bne speedChosen
    ldy #FAST_ASTERISK_EVERY
    sty asterisksToNextFast
    ora #FAST_FLAG
speedChosen:
    sta groupColumns,x
    ldy #0
    jsr pointAtRow
    ldy releaseColumn
    jmp drawAsterisk
allPointsReleased:
    rts
waitForLogo:
    inc framesToNextRelease
    rts

shiftRandomly:
    tay
    lda randomValue
    asl
    asl
    clc
    adc randomValue
    clc
    adc #RANDOM_INCREMENT
    sta randomValue
    cmp #ONE_THIRD_OF_BYTE
    bcc shiftLeft
    cmp #ONE_THIRD_OF_BYTE * 2
    bcc shiftDone
    cpy #SCREEN_COLUMNS - 1
    beq shiftDone
    iny
    tya
    rts
shiftLeft:
    dey
    bpl shiftDone
    iny
shiftDone:
    tya
    rts

moveGroups:
    ldx #GROUP_COUNT - 1
moveNextGroup:
    lda groupRows,x
    cmp #NO_GROUP
    beq groupMoved
    dec framesToNextRow,x
    bne groupMoved
    jsr stepGroup
groupMoved:
    dex
    bpl moveNextGroup
    rts

drawAsterisk:
    lda (asterisksInCellPointer),y
    clc
    adc #1
    sta (asterisksInCellPointer),y
paintAsterisk:
    lda lettersWritten
    beq paintVisibleAsterisk
    lda (rememberedColorPointer),y
    cmp #BACKGROUND_COLOR
    bne showRememberedCell
paintVisibleAsterisk:
    lda (rememberedColorPointer),y
    cmp #OPENING_CAPTION_COLOR
    beq showRememberedCell
    cmp trunkColor
    bne paintPlainAsterisk
    lda trunkLinesLeft
    cmp #TRUNK_LINES
    beq paintPlainAsterisk
    lda #INVERTED_ASTERISK_CHAR
    sta (screenPointer),y
    lda trunkColor
    sta (colorPointer),y
    rts
paintPlainAsterisk:
    lda #ASTERISK_CHAR
    sta (screenPointer),y
    lda #ASTERISK_COLOR
    sta (colorPointer),y
    rts

restoreCell:
    lda (asterisksInCellPointer),y
    sec
    sbc #1
    sta (asterisksInCellPointer),y
    bne cellStillOccupied
showRememberedCell:
    lda (rememberedScreenPointer),y
    sta (screenPointer),y
    lda (rememberedColorPointer),y
    sta (colorPointer),y
cellStillOccupied:
    rts

pointAtRow:
    lda rowOffsetsLow,y
    sta screenPointer
    sta colorPointer
    sta rememberedScreenPointer
    sta rememberedColorPointer
    sta asterisksInCellPointer
    lda rowOffsetsHigh,y
    clc
    adc #>SCREEN
    sta screenPointer + 1
    lda rowOffsetsHigh,y
    clc
    adc #>COLOR_RAM
    sta colorPointer + 1
    lda rowOffsetsHigh,y
    clc
    adc #>REMEMBERED_SCREEN
    sta rememberedScreenPointer + 1
    lda rowOffsetsHigh,y
    clc
    adc #>REMEMBERED_COLORS
    sta rememberedColorPointer + 1
    lda rowOffsetsHigh,y
    clc
    adc #>ASTERISKS_IN_CELL
    sta asterisksInCellPointer + 1
    rts

clearScreenLines:
    lda clearingRow
    cmp #SCREEN_ROWS
    beq clearingIdle
    dec framesToNextFadeStep
    bne clearingIdle
    lda framesPerFadeStep
    sta framesToNextFadeStep
    ldy clearingRow
    jsr pointAtRow
    ldx fadeStep
    lda fadeColors,x
    jsr colorLine
    inc fadeStep
    lda fadeStep
    cmp #fadeColorList.size()
    bne clearingIdle
    jsr eraseLine
    lda firstFadeStep
    sta fadeStep
    inc clearingRow
clearingIdle:
    rts

colorLine:
    sta lineColor
    ldy #SCREEN_COLUMNS - 1
colorNextCell:
    lda lineColor: #0
    sta (rememberedColorPointer),y
    lda (asterisksInCellPointer),y
    bne cellColored
    lda lineColor
    sta (colorPointer),y
cellColored:
    dey
    bpl colorNextCell
    rts

eraseLine:
    ldy #SCREEN_COLUMNS - 1
eraseNextCell:
    lda #SPACE_CHAR
    sta (rememberedScreenPointer),y
    lda (asterisksInCellPointer),y
    bne asteriskOnErasedCell
    lda #SPACE_CHAR
    sta (screenPointer),y
cellErased:
    dey
    bpl eraseNextCell
    rts
asteriskOnErasedCell:
    jsr paintAsterisk
    jmp cellErased

logoLeft:             .byte LOGO_FIRST_LEFT
logoDirection:        .byte MOVING_RIGHT
logoHighBits:         .byte 0
logoClimb:            .byte 0
logoLine:             .byte LOGO_TOP
logoLineHigh:         .byte 0
logoClimbStep:        .byte 0
logoBounces:          .byte 0
logoCrossesScreen:    .byte 0
spritesFromFrameTop: .byte 0
spritesFromBorderOpening: .byte 0
framesToNextRelease:  .byte FRAMES_BETWEEN_RELEASES
randomValue:          .byte 0
asterisksToNextFast:  .byte FAST_ASTERISK_EVERY
releaseColumn:        .byte 0
releasingGroup:       .byte GROUP_COUNT - 1
nextPoint:            .byte releasePointList.size()
releasePoints:        .fill releasePointList.size(), releasePointList.get(i)
pointColumnStarts:    .fill releasePointList.size(), i * GROUP_COUNT
groupRows:            .fill GROUP_COUNT, NO_GROUP
groupColumns:         .fill GROUP_COUNT * releasePointList.size(), 0
framesToNextRow:      .fill GROUP_COUNT, 0
framesToNextFadeStep: .byte FRAMES_BEFORE_CLEARING
clearingRow:          .byte 0
fadeStep:             .byte 0
firstFadeStep:        .byte 0
framesPerFadeStep:    .byte FRAMES_PER_FADE_STEP
fadeColors:           .fill fadeColorList.size(), fadeColorList.get(i)

rowOffsetsLow:
    .fill SCREEN_ROWS, <(i * SCREEN_COLUMNS)
rowOffsetsHigh:
    .fill SCREEN_ROWS, >(i * SCREEN_COLUMNS)
.assert "Code must end below the logo sprites", * <= LOGO_SPRITES, true

*=LOGO_SPRITES "Logo sprites"
    :KnaSprites()
.assert "Logo sprites must end below the packaged music", * <= PACKAGED_MUSIC, true

*=PACKAGED_MUSIC "Packaged music"
.var copiedMusicBytes = 0
.for (var write = 0; write < volumeWrites.size(); write++) {
    .fill volumeWrites.get(write) - copiedMusicBytes, music.getData(copiedMusicBytes + i)
    jsr setScaledVolume
    .eval copiedMusicBytes = volumeWrites.get(write) + VOLUME_WRITE_SIZE
}
    .fill music.size - copiedMusicBytes, music.getData(copiedMusicBytes + i)
.assert "Packaged music must end below the tree code", * <= TREE_CODE, true

*=TREE_CODE "Tree and greeting"
drawTree:
    lda clearingRow
    cmp #SCREEN_ROWS
    bne treeIdle
    dec framesToNextTreeLine
    bne treeIdle
    lda #FRAMES_PER_TREE_LINE
    sta framesToNextTreeLine
    ldx trunkLinesLeft
    beq drawBranches
    dex
    stx trunkLinesLeft
    lda #TRUNK_COLOR
    sta cellColor
drawTrunkLine:
    txa
    clc
    adc #TRUNK_TOP
    tay
    jsr pointAtRow
    ldy #TRUNK_LEFT_COLUMN
    lda trunkLeftChars,x
    jsr drawCell
    iny
    lda trunkRightChars,x
    jmp drawCell
drawBranches:
    ldx branchLinesDrawn
    cpx #branchWidthList.size()
    beq treeIdle
    inc branchLinesDrawn
drawBranchLine:
    lda branchColors,x
    eor branchColorSwap
    sta cellColor
    txa
    clc
    adc #TREE_TOP
    tay
    jsr pointAtRow
    ldy branchInnerColumns,x
    lda branchWidths,x
    tax
drawBranchPair:
    lda #BRANCH_LEFT_CHAR
    jsr drawCell
    sty branchColumn
    lda #SCREEN_COLUMNS - 1
    sec
    sbc branchColumn
    tay
    lda #BRANCH_RIGHT_CHAR
    jsr drawCell
    ldy branchColumn
    dey
    dex
    bne drawBranchPair
treeIdle:
    rts

drawCell:
    sta (rememberedScreenPointer),y
    lda cellColor
    sta (rememberedColorPointer),y
    lda (asterisksInCellPointer),y
    bne repaintAsterisk
    lda (rememberedScreenPointer),y
    sta (screenPointer),y
    lda cellColor
    sta (colorPointer),y
    rts
repaintAsterisk:
    jmp paintAsterisk

framesToNextTreeLine: .byte FRAMES_PER_TREE_LINE
trunkLinesLeft:       .byte TRUNK_LINES
branchLinesDrawn:     .byte 0
branchColumn:         .byte 0
cellColor:            .byte 0
trunkLeftChars:       .fill TRUNK_LINES, trunkShape(trunkLeftShapes, i)
trunkRightChars:      .fill TRUNK_LINES, trunkShape(trunkRightShapes, i)
branchWidths:         .fill branchWidthList.size(), branchWidthList.get(i)
branchColors:         .fill branchWidthList.size(), branchColorList.get(mod(floor(i / BRANCH_LINES_PER_COLOR), branchColorList.size()))
branchInnerColumns:   .fill branchWidthList.size(), i == 0 ? TRUNK_LEFT_COLUMN : TRUNK_LEFT_COLUMN - 1

showGreeting:
    lda branchLinesDrawn
    cmp #branchWidthList.size()
    bne greetingIdle
    lda treeFramesLeft
    ora treeFramesLeft + 1
    beq treeWiped
    lda treeFramesLeft
    bne countTreeFrame
    dec treeFramesLeft + 1
countTreeFrame:
    dec treeFramesLeft
    lda treeFramesLeft
    ora treeFramesLeft + 1
    bne treeStanding
    sta clearingRow
    lda #fadeColorList.size() - 1
    sta fadeStep
    sta firstFadeStep
    lda #1
    sta framesPerFadeStep
    sta framesToNextFadeStep
greetingIdle:
    rts
treeStanding:
    jmp blinkTree
greetingWritten:
    jmp typeWishes
treeWiped:
    lda finalePhase
    bne greetingIdle
    lda clearingRow
    cmp #SCREEN_ROWS
    bne greetingIdle
    lda #SCREEN_0400_CHARSET_3000
    sta MEMORY_SETUP
    lda #BACKGROUND_COLOR
    sta BORDER
    ldx lettersWritten
    cpx #GREETING_LETTERS
    beq greetingWritten
    dec framesToNextLetter
    bne greetingIdle
    lda #FRAMES_PER_LETTER
    sta framesToNextLetter
    inc lettersWritten
    cpx #GREETING_FIRST_WORD_LETTERS - 1
    bne writeLetter
    inc logoCrossesScreen
writeLetter:
    lda greeting.greetingColors,x
    sta cellColor
drawLetter:
    lda greeting.greetingMapsLow,x
    sta letterMap
    lda greeting.greetingMapsHigh,x
    sta letterMap + 1
    lda greeting.greetingRows,x
    sta letterRow
    lda greeting.greetingColumns,x
    sta letterColumn
    lda greeting.greetingWidths,x
    sta letterWidth
    lda #GREETING_LETTER_ROWS
    sta letterRowsLeft
    ldx #0
writeLetterRow:
    ldy letterRow
    jsr pointAtRow
    ldy letterColumn
    lda letterWidth
    sta letterCellsLeft
writeLetterCell:
    lda letterMap: $ffff,x
    jsr drawCell
    inx
    iny
    dec letterCellsLeft
    bne writeLetterCell
    inc letterRow
    dec letterRowsLeft
    bne writeLetterRow
    rts

countBounce:
    lda logoCrossesScreen
    beq bounceCounted
    inc logoBounces
    lda logoBounces
    cmp #BOUNCES_BEFORE_CROSSING
    bne bounceCounted
    lda #0
    sta logoBounces
    ldx #LOGO_CLIMBING
    lda logoClimb
    beq startCrossing
    ldx #LOGO_RETURNING
startCrossing:
    stx logoClimbStep
bounceCounted:
    rts

moveLogoVertically:
    lda logoClimbStep
    beq verticalMoveDone
    clc
    adc logoClimb
    sta logoClimb
    beq crossingFinished
    cmp #LOGO_CLIMB
    bne verticalMoveDone
crossingFinished:
    lda #0
    sta logoClimbStep
verticalMoveDone:
    rts

unpackCharset:
    ldx #0
unpackCharsetByte:
    .for (var page = 0; page < ceil(GREETING_CHARSET_SIZE / 256); page++) {
        lda PACKAGED_CHARSET + page * 256,x
        sta GREETING_CHARSET + GREETING_ROM_CHARS * 8 + page * 256,x
    }
    .for (var page = 0; page < GREETING_ROM_CHARS * 8 / 256; page++) {
        lda CHARACTER_ROM + page * 256,x
        sta GREETING_CHARSET + page * 256,x
    }
    inx
    bne unpackCharsetByte
    rts

treeFramesLeft:       .word TREE_DISPLAY_FRAMES
framesToNextLetter:   .byte FRAMES_PER_LETTER
lettersWritten:       .byte 0
letterRow:            .byte 0
letterColumn:         .byte 0
letterWidth:          .byte 0
letterRowsLeft:       .byte 0
letterCellsLeft:      .byte 0
greeting: :GreetingLetters()
.assert "Tree and greeting must end below the border pattern", * <= BORDER_PATTERN, true
.assert "The tree must fit on the screen", TRUNK_TOP + TRUNK_LINES <= SCREEN_ROWS, true

*=PACKAGED_CHARSET "Packaged greeting charset"
    :GreetingCharset()

*=* "Snow caption, wishes and reset"
stepGroup:
    lda #FRAMES_PER_ROW
    sta framesToNextRow,x
    :ForGroup(restoreCell, false)
    inc groupRows,x
    lda groupRows,x
    cmp #SCREEN_ROWS
    bne groupStillFalling
    lda #NO_GROUP
    sta groupRows,x
    rts
groupStillFalling:
    :ForGroup(dropAsterisk, true)
    rts

dropAsterisk:
    lda previousFallRow
    cmp landingRows,y
    bcs asteriskKeepsFalling
    lda fallRow
    cmp landingRows,y
    bcs landAsterisk
asteriskKeepsFalling:
    jsr drawAsterisk
    clc
    rts
landAsterisk:
    stx landingGroup
    sty landingColumn
    lda landingRows,y
    tay
    jsr pointAtRow
    ldy landingColumn
    lda #SNOW_CAPTION_COLOR
    sta cellColor
    lda #ASTERISK_CHAR
    jsr drawCell
    dec starsLeft
    lda landingIndexes,y
    tax
    inx
    txa
    sta landingIndexes,y
    lda landingRowTable,x
    cmp rowsFilledFromTop,y
    beq columnComplete
    bcs nextLandingRowFound
columnComplete:
    lda #NO_LANDING_ROW
nextLandingRowFound:
    sta landingRows,y
    ldx landingGroup
    ldy fallRow
    jsr pointAtRow
    sec
    rts

preferOpenColumn:
    sta wantedColumn
    ldy snowCaptionRunning
    beq columnPreferred
    stx releasingIndex
    ldx #0
tryNearbyColumn:
    lda wantedColumn
    clc
    adc nearbyColumns,x
    cmp #SCREEN_COLUMNS
    bcs columnNotOpen
    tay
    lda landingRows,y
    cmp #NO_LANDING_ROW
    bne openColumnFound
columnNotOpen:
    inx
    cpx #nearbyColumnList.size()
    bne tryNearbyColumn
    ldy wantedColumn
openColumnFound:
    ldx releasingIndex
    tya
columnPreferred:
    rts

greetingDisplayed:
    lda greetingFramesLeft
    beq startSnowCaption
    dec greetingFramesLeft
    bne greetingStanding
    lda #0
    sta clearingRow
    lda #1
    sta framesToNextFadeStep
    rts
greetingStanding:
    jmp blinkGreeting
startSnowCaption:
    lda snowCaptionRunning
    bne fillFromTop
    inc snowCaptionRunning
    ldy #SCREEN_COLUMNS - 1
setLandingRow:
    ldx landingIndexes,y
    lda landingRowTable,x
    sta landingRows,y
    dey
    bpl setLandingRow
snowCaptionStarted:
    rts

fillFromTop:
    dec framesToNextTopFill
    bne snowCaptionStarted
    lda topFillFrames
    sta framesToNextTopFill
    eor #SHORT_TOP_FILL_FRAMES ^ LONG_TOP_FILL_FRAMES
    sta topFillFrames
    ldx nextStar
findMissingStar:
    cpx #starRowList.size()
    beq allStarsChecked
    ldy starColumns,x
    lda landingRows,y
    cmp #NO_LANDING_ROW
    beq starAlreadyFilled
    cmp starRows,x
    bcs fillStar
starAlreadyFilled:
    inx
    bne findMissingStar
fillStar:
    bne columnStillOpen
    lda #NO_LANDING_ROW
    sta landingRows,y
columnStillOpen:
    lda starRows,x
    sta rowsFilledFromTop,y
    tay
    jsr pointAtRow
    lda #SNOW_CAPTION_COLOR
    sta cellColor
    ldy starColumns,x
    lda #ASTERISK_CHAR
    jsr drawCell
    dec starsLeft
    inx
allStarsChecked:
    stx nextStar
    rts

starsLeft:              .byte starRowList.size()
greetingFramesLeft:     .byte FULL_GREETING_FRAMES
snowCaptionRunning:     .byte 0
fallRow:                .byte 0
previousFallRow:        .byte 0
landingGroup:           .byte 0
landingColumn:          .byte 0
wantedColumn:           .byte 0
releasingIndex:         .byte 0
nearbyColumns:          .fill nearbyColumnList.size(), nearbyColumnList.get(i) & $ff
landingRows:            .fill SCREEN_COLUMNS, NO_LANDING_ROW
landingIndexes:         .fill SCREEN_COLUMNS, landingRowStarts.get(i)
framesToNextTopFill:    .byte FRAMES_BEFORE_TOP_FILL
topFillFrames:          .byte SHORT_TOP_FILL_FRAMES
nextStar:               .byte 0
rowsFilledFromTop:      .fill SCREEN_COLUMNS, 0
starRows:               .fill starRowList.size(), starRowList.get(i)
starColumns:            .fill starColumnList.size(), starColumnList.get(i)
landingRowTable:        .fill landingRowList.size(), landingRowList.get(i)

typeWishes:
    ldx wishesCharsTyped
    cpx #wishesLines.get(0).size() + wishesLines.get(1).size()
    beq allWishesTyped
    dec framesToNextWishesChar
    bne wishesTyped
    lda #FRAMES_PER_WISHES_CHAR
    sta framesToNextWishesChar
    inc wishesCharsTyped
    ldy wishesRows,x
    jsr pointAtRow
    lda #WISHES_COLOR
    sta cellColor
    ldy wishesColumns,x
    lda wishesText,x
    jmp drawCell
wishesTyped:
    rts
allWishesTyped:
    jmp greetingDisplayed

countMusicFrame:
    lda musicFramesLeft
    bne countLowByte
    dec musicFramesLeft + 1
countLowByte:
    dec musicFramesLeft
    lda musicFramesLeft
    ora musicFramesLeft + 1
    beq resetComputer
    jmp IRQ_EXIT

resetComputer:
    sei
    jsr stopMusic
    lda #ALL_ROMS_AND_IO
    sta PROCESSOR_PORT
    ldx #STACK_TOP
    txs
    cld
    ldx #SINGLE_COLOR_40_COLUMNS
    jmp RESET_STORING_X_IN_HORIZONTAL_CONTROL

musicFramesLeft:        .word MUSIC_FADED_OUT_FRAMES
wishesCharsTyped:       .byte 0
framesToNextWishesChar: .byte FRAMES_PER_LETTER
wishesText:
    .encoding "screencode_upper"
    .for (var line = 0; line < wishesLines.size(); line++) {
        .text wishesLines.get(line)
    }
wishesRows:
    .for (var line = 0; line < wishesLines.size(); line++) {
        .fill wishesLines.get(line).size(), WISHES_FIRST_ROW + line * WISHES_ROW_STEP
    }
wishesColumns:
    .for (var line = 0; line < wishesLines.size(); line++) {
        .fill wishesLines.get(line).size(), floor((SCREEN_COLUMNS - wishesLines.get(line).size()) / 2) + i
    }

*=* "Logo track and finale"
moveLogoAlongTrack:
    lda finalePhase
    cmp #FINALE_CIRCLES
    beq moveLogoInCircles
    cmp #FINALE_FALLING
    beq dropLogo
    jsr moveLogo
    jsr moveLogoVertically
    lda #0
    sta logoLineHigh
    lda #LOGO_TOP
    sec
    sbc logoClimb
    bcs logoLineFound
    adc #<RASTER_LINES
    rol logoLineHigh
logoLineFound:
    sta logoLine
    jmp prepareFinale

moveLogoInCircles:
    dec circleStep
    ldx circleStep
    lda circleLefts,x
    sta logoLeft
    lda circleLines,x
    sta logoLine
    cpx #CIRCLE_LEFT_STEP
    bne circlesContinue
    dec leftEdgeVisits
    bne circlesContinue
    inc finalePhase
circlesContinue:
    rts

dropLogo:
    lda logoCentering
    beq logoStillFalls
    jmp moveLogoToCenter
logoStillFalls:
    lda logoLine
    clc
    adc #LOGO_FALL_LINES_PER_FRAME
    sta logoLine
    bcc checkFrameEnd
    inc logoLineHigh
checkFrameEnd:
    ldx logoLineHigh
    beq logoDropped
    cmp #<RASTER_LINES
    bcc logoDropped
    sbc #<RASTER_LINES
    sta logoLine
    dec logoLineHigh
logoDropped:
    jmp stopLogoAtCenterLine

prepareFinale:
    lda starsLeft
    bne finaleNotReady
    lda finaleDelay
    beq waitForCircles
    dec finaleDelay
    bne finaleNotReady
    inc snowStopped
    lda #0
    sta logoCrossesScreen
finaleNotReady:
    rts
waitForCircles:
    lda wipedRows
    cmp #FINALE_WIPE_FRAMES
    beq waitForBorderCenter
    cmp #0
    bne wipeNextRow
    lda logoClimbStep
    bne finaleNotReady
    lda logoClimb
    bne waitForWipeAtBottom
    lda logoDirection
    cmp #MOVING_LEFT
    bne finaleNotReady
    lda logoLeft
    cmp #WIPE_START_LEFT_AT_TOP
    beq startWipe
    rts
waitForWipeAtBottom:
    lda logoDirection
    cmp #MOVING_RIGHT
    bne finaleNotReady
    lda logoLeft
    cmp #WIPE_START_LEFT_AT_BOTTOM
    bne finaleNotReady
startWipe:
    lda #NO_GROUP
    ldx #GROUP_COUNT - 1
removeGroup:
    sta groupRows,x
    dex
    bpl removeGroup
    lda #releasePointList.size()
    sta nextPoint
wipeNextRow:
    ldy wipedRows
    inc wipedRows
    jsr pointAtRow
    ldy #SCREEN_COLUMNS - 1
wipeCell:
    lda #0
    sta (asterisksInCellPointer),y
    lda #SPACE_CHAR
    sta (rememberedScreenPointer),y
    sta (screenPointer),y
    lda #BACKGROUND_COLOR
    sta (rememberedColorPointer),y
    sta (colorPointer),y
    dey
    bpl wipeCell
    rts
waitForBorderCenter:
    lda logoClimbStep
    bne finaleNotReady
    lda logoLeft
    cmp #CIRCLE_CENTER_LEFT
    bne finaleNotReady
    lda logoClimb
    bne startFromBottom
    lda logoDirection
    cmp #MOVING_LEFT
    bne finaleNotReady
    ldx #CIRCLE_TOP_STEP
    ldy #LEFT_EDGE_VISITS_FROM_TOP
    bne startCircles
startFromBottom:
    lda logoDirection
    cmp #MOVING_RIGHT
    bne circlesNotStarted
    ldx #CIRCLE_BOTTOM_STEP
    ldy #LEFT_EDGE_VISITS_FROM_BOTTOM
startCircles:
    stx circleStep
    sty leftEdgeVisits
    inc finalePhase
circlesNotStarted:
    rts

finalePhase:            .byte FINALE_NOT_STARTED
finaleDelay:            .byte FRAMES_BEFORE_FINALE
snowStopped:            .byte 0
wipedRows:              .byte 0
circleStep:             .byte 0
leftEdgeVisits:         .byte 0
circleLefts:            .fill CIRCLE_STEPS, CIRCLE_CENTER_LEFT + round(CIRCLE_RADIUS_X * sin(toRadians(i * 360 / CIRCLE_STEPS)))
circleLines:            .fill CIRCLE_STEPS, CIRCLE_CENTER_LINE - round(CIRCLE_RADIUS_Y * cos(toRadians(i * 360 / CIRCLE_STEPS)))
.assert "Logo must pass the border center exactly", mod(CIRCLE_RADIUS_X, LOGO_PIXELS_PER_FRAME), 0
.assert "Logo must reach the wipe position from the turning point", mod(LOGO_LAST_LEFT - WIPE_START_LEFT_AT_TOP, LOGO_PIXELS_PER_FRAME) + mod(WIPE_START_LEFT_AT_BOTTOM - LOGO_FIRST_LEFT, LOGO_PIXELS_PER_FRAME), 0
.assert "Wipe must start after the turning points", WIPE_START_LEFT_AT_TOP < LOGO_LAST_LEFT && WIPE_START_LEFT_AT_BOTTOM > LOGO_FIRST_LEFT, true
.assert "Circles must stay below line 256", CIRCLE_CENTER_LINE + CIRCLE_RADIUS_Y < 256, true

*=* "Tree and greeting blinks"
blinkTree:
    jsr recolorBranches
    ldx treeBlinkStep
    cpx #TREE_BLINK_STEPS
    beq treeBlinkIdle
    dec framesToNextTreeBlink
    bne treeBlinkIdle
    lda #FRAMES_PER_BLINK_STEP
    sta framesToNextTreeBlink
    inc treeBlinkStep
    cpx #trunkBlinkColorList.size()
    bcs swapBranchColors
    lda trunkBlinkColors,x
    sta trunkColor
    sta cellColor
    ldx #TRUNK_LINES - 1
recolorTrunkLine:
    jsr drawTrunkLine
    dex
    bpl recolorTrunkLine
treeBlinkIdle:
    rts
swapBranchColors:
    lda branchColorSwap
    eor #BRANCH_COLOR_SWAP
    sta branchColorSwap
    lda #FRAMES_PER_BRANCH_SWAP
    sta framesToNextTreeBlink
    lda #0
    sta branchLineToRecolor
    lda #1
    sta framesToNextBranchLine
    rts

recolorBranches:
    lda branchLineToRecolor
    cmp #BRANCH_LINES_PER_COLOR
    beq treeBlinkIdle
    dec framesToNextBranchLine
    bne treeBlinkIdle
    lda #FRAMES_PER_BRANCH_LINE
    sta framesToNextBranchLine
    .for (var block = 0; block < branchWidthList.size() / BRANCH_LINES_PER_COLOR; block++) {
        lda branchLineToRecolor
        clc
        adc #block * BRANCH_LINES_PER_COLOR
        tax
        jsr drawBranchLine
    }
    inc branchLineToRecolor
    rts

blinkGreeting:
    jsr recolorLetters
    ldx greetingBlinkStep
    cpx #GREETING_BLINK_STEPS
    beq greetingBlinkIdle
    dec framesToNextGreetingBlink
    bne greetingBlinkIdle
    lda #FRAMES_PER_BLINK_STEP
    sta framesToNextGreetingBlink
    inc greetingBlinkStep
    cpx #HEADER_BLINK_STEPS
    bcs toggleLetters
    lda headerBlinkColors,x
    sta cellColor
    .for (var line = 0; line < wishesLines.size(); line++) {
        ldy #WISHES_FIRST_ROW + line * WISHES_ROW_STEP
        jsr recolorTextRow
    }
greetingBlinkIdle:
    rts
toggleLetters:
    lda lettersHidden
    eor #1
    sta lettersHidden
    lda #0
    sta letterToRecolor
    rts

recolorTextRow:
    jsr pointAtRow
    ldy #SCREEN_COLUMNS - 1
recolorTextCell:
    lda (rememberedScreenPointer),y
    cmp #SPACE_CHAR
    beq textCellRecolored
    jsr drawCell
textCellRecolored:
    dey
    bpl recolorTextCell
    rts

recolorLetters:
    lda letterToRecolor
    cmp #GREETING_LETTERS
    beq greetingBlinkIdle
    .for (var letter = 0; letter < LETTERS_RECOLORED_PER_FRAME; letter++) {
        ldx letterToRecolor
        inc letterToRecolor
        jsr recolorLetter
    }
    rts

recolorLetter:
    lda greeting.greetingColors,x
    ldy lettersHidden
    beq letterColorChosen
    lda #BACKGROUND_COLOR
letterColorChosen:
    sta cellColor
    jmp drawLetter

trunkColor:             .byte TRUNK_COLOR
branchColorSwap:        .byte 0
treeBlinkStep:          .byte 0
framesToNextTreeBlink:  .byte FRAMES_PER_BLINK_STEP
branchLineToRecolor:    .byte BRANCH_LINES_PER_COLOR
framesToNextBranchLine: .byte 1
trunkBlinkColors:       .fill trunkBlinkColorList.size(), trunkBlinkColorList.get(i)
greetingBlinkStep:      .byte 0
framesToNextGreetingBlink: .byte FRAMES_PER_BLINK_STEP
lettersHidden:          .byte 0
letterToRecolor:        .byte GREETING_LETTERS
headerBlinkColors:      .fill HEADER_BLINK_STEPS, mod(i, 2) == 0 ? BACKGROUND_COLOR : WISHES_COLOR
.assert "Branches must be recolored in whole blocks", mod(branchWidthList.size(), BRANCH_LINES_PER_COLOR), 0
.assert "Letters must be recolored in whole groups", mod(GREETING_LETTERS, LETTERS_RECOLORED_PER_FRAME), 0
.assert "Letters must be recolored within one blink step", GREETING_LETTERS / LETTERS_RECOLORED_PER_FRAME < FRAMES_PER_BLINK_STEP, true
.assert "Tree must stop blinking before it is wiped", (trunkBlinkColorList.size() + 1) * FRAMES_PER_BLINK_STEP + BRANCH_BLINKS * 2 * FRAMES_PER_BRANCH_SWAP < TREE_DISPLAY_FRAMES, true
.assert "Greeting must stop blinking before it is wiped", (GREETING_BLINK_STEPS + 1) * FRAMES_PER_BLINK_STEP < FULL_GREETING_FRAMES, true

*=* "Credits and music fade"
showCredits:
    lda finalePhase
    beq creditsIdle
    cmp #FINALE_CIRCLES
    beq prepareNextGlyph
    jsr fadeMusic
    ldx creditsCharsTyped
    cpx #CREDITS_CAPTION.size()
    beq scrollNames
    dec framesToNextCreditsChar
    bne creditsIdle
    lda #FRAMES_PER_CREDITS_CHAR
    sta framesToNextCreditsChar
    inc creditsCharsTyped
    ldy #CREDITS_CAPTION_ROW
    jsr pointAtRow
    lda #CREDITS_CAPTION_COLOR
    sta cellColor
    txa
    clc
    adc #creditsColumn(CREDITS_CAPTION)
    tay
    lda creditsCaptionText,x
    jmp drawCell
creditsIdle:
    rts

prepareNextGlyph:
    ldx glyphsPrepared
    cpx #glyphList.size()
    beq creditsIdle
    inc glyphsPrepared
    lda glyphSourceChars,x
    asl
    asl
    asl
    sta screenPointer
    lda glyphSourceChars,x
    lsr
    lsr
    lsr
    lsr
    lsr
    clc
    adc #>creditsFont
    sta screenPointer + 1
    txa
    asl
    asl
    asl
    asl
    sta colorPointer
    txa
    lsr
    lsr
    lsr
    lsr
    clc
    adc #>glyphPixels
    sta colorPointer + 1
    ldy #GLYPH_SIZE - 1
    lda #0
clearIncomingHalf:
    sta (colorPointer),y
    dey
    cpy #PIXELS_PER_ROW - 1
    bne clearIncomingHalf
copyGlyphRow:
    lda (screenPointer),y
    sta (colorPointer),y
    dey
    bpl copyGlyphRow
    rts

namesWait:
    rts

scrollNames:
    lda endingStarted
    beq namesStillScroll
    jmp countEndingFrame
namesStillScroll:
    lda namesMoveThisFrame
    eor #1
    sta namesMoveThisFrame
    bne scrollOnePixel
    lda pixelsScrolled
    cmp #PIXELS_PER_ROW
    bne namesWait
    jmp moveNamesOneRow
scrollOnePixel:
    inc pixelsScrolled
    ldx #0
rotateGlyphs:
    .for (var page = 0; page < 2; page++) {
        ldy glyphPixels + page * 256,x
        .for (var line = 0; line < GLYPH_SIZE - 1; line++) {
            lda glyphPixels + page * 256 + line + 1,x
            sta glyphPixels + page * 256 + line,x
        }
        tya
        sta glyphPixels + page * 256 + GLYPH_SIZE - 1,x
    }
    txa
    clc
    adc #GLYPH_SIZE
    tax
    beq rotationFinished
    jmp rotateGlyphs
rotationFinished:
    rts

moveNamesOneRow:
    lda #0
    sta pixelsScrolled
    lda incomingHalf
    eor #1
    sta incomingHalf
    dec leadingNameRow
    lda leadingNameRow
    sta nameRow
    ldx leadingName
moveNextName:
    stx movedName
    jsr moveName
    ldx movedName
    inx
    cpx #creditNames.size()
    beq namesMoved
    lda nameRow
    clc
    adc #ROWS_BETWEEN_NAMES
    sta nameRow
    cmp #SCREEN_ROWS + 1
    bcc moveNextName
namesMoved:
    lda leadingNameRow
    cmp #FIRST_NAMES_ROW - 1
    bne leadingNameVisible
    clc
    adc #ROWS_BETWEEN_NAMES
    sta leadingNameRow
    inc leadingName
    lda leadingName
    cmp #creditNames.size()
    bne leadingNameVisible
    jmp startEnding
leadingNameVisible:
    rts

moveName:
    cpx #creditNames.size() - 1
    bne drawIncomingHalf
    lda nameRow
    cmp #SCREEN_ROWS
    bne drawIncomingHalf
    ldy #1
    jsr setVolumeStep
drawIncomingHalf:
    ldy nameRow
    dey
    cpy #FIRST_NAMES_ROW
    bcc eraseOutgoingHalf
    jsr pointAtRow
    ldx movedName
    lda nameColors,x
    sta nameColor
    lda nameLengths,x
    sta nameCellsLeft
    ldy nameColumns,x
    lda nameStarts,x
    tax
drawNameCell:
    lda nameChars,x
    eor incomingHalf
    sta (screenPointer),y
    lda nameColor
    sta (colorPointer),y
    inx
    iny
    dec nameCellsLeft
    bne drawNameCell
eraseOutgoingHalf:
    ldy nameRow
    iny
    cpy #SCREEN_ROWS
    bcs nameMoved
    jsr pointAtRow
    ldx movedName
    ldy nameColumns,x
    lda nameLengths,x
    tax
    lda #SPACE_CHAR
eraseNameCell:
    sta (screenPointer),y
    iny
    dex
    bne eraseNameCell
nameMoved:
    rts

fadeMusic:
    lda volumeStep
    beq volumeUnchanged
    cmp #musicVolumePercents.size() - 1
    beq volumeUnchanged
    inc framesSinceFade
    lda framesSinceFade
    ldy #2
    cmp #FRAMES_TO_SECOND_FADE
    beq setVolumeStep
    iny
    cmp #FRAMES_TO_THIRD_FADE
    beq setVolumeStep
volumeUnchanged:
    rts

setVolumeStep:
    sty volumeStep
    sei
    lda volumeTableStarts,y
    sta volumeTableStart
    lda tuneVolume
    jsr setScaledVolume
    cli
    rts

setScaledVolume:
    sta tuneVolume
    php
    pha
    txa
    pha
    lda tuneVolume
    and #VOLUME_LEVELS - 1
    ora volumeTableStart
    tax
    lda tuneVolume
    and #$f0
    ora scaledVolumes,x
    sta SID_VOLUME
    pla
    tax
    pla
    plp
    rts

creditsCharsTyped:      .byte 0
framesToNextCreditsChar: .byte FRAMES_PER_CREDITS_CHAR
glyphsPrepared:         .byte 0
namesMoveThisFrame:     .byte 1
pixelsScrolled:         .byte PIXELS_PER_ROW
incomingHalf:           .byte 0
leadingName:            .byte 0
leadingNameRow:         .byte SCREEN_ROWS + 1
movedName:              .byte 0
nameRow:                .byte 0
nameColor:              .byte 0
nameCellsLeft:          .byte 0
volumeStep:             .byte 0
framesSinceFade:        .byte 0
tuneVolume:             .byte 0
volumeTableStart:       .byte 0
volumeTableStarts:      .fill musicVolumePercents.size(), i * VOLUME_LEVELS
scaledVolumes:
    .for (var step = 0; step < musicVolumePercents.size(); step++) {
        .fill VOLUME_LEVELS, round(i * musicVolumePercents.get(step) / 100)
    }
creditsCaptionText:     .text CREDITS_CAPTION
glyphSourceChars:
    .for (var index = 0; index < glyphList.size(); index++) {
        .text glyphList.get(index)
    }
nameChars:              .fill creditCharList.size(), creditCharList.get(i)
nameStarts:             .fill creditNames.size(), creditStartList.get(i)
nameLengths:            .fill creditNames.size(), creditNames.get(i).size()
nameColumns:            .fill creditNames.size(), creditsColumn(creditNames.get(i))
nameColors:             .fill creditNames.size(), creditColorList.get(mod(i, creditColorList.size()))
.align $100
creditsFont:
    .fill polishLRows.size(), polishLRows.get(i)
    .fill CREDITS_FONT_SIZE - polishLRows.size(), creditsFontFile.uget(polishLRows.size() + i)
.label glyphPixels = GREETING_CHARSET + GLYPH_FIRST_CHAR * 8
.assert "Glyphs must be prepared before the circles end", glyphList.size() < CIRCLE_STEPS, true
.assert "Glyph pages must be aligned", mod(glyphPixels, 256), 0

*=* "Snowman"
unpackSnowman:
    ldx #0
preparePicturePage:
    lda #BACKGROUND_COLOR * 16 + BACKGROUND_COLOR
    .for (var page = 0; page < 4; page++) {
        sta PICTURE_SCREEN + page * 256,x
    }
    .for (var page = 0; page < KNA_SPRITE_COUNT * 64 / 256; page++) {
        lda LOGO_SPRITES + page * 256,x
        sta PICTURE_LOGO_SPRITES + page * 256,x
    }
    inx
    bne preparePicturePage
    stx PICTURE_BORDER_PATTERN
    ldx #KNA_SPRITE_COUNT - 1
setPictureSpritePointer:
    txa
    clc
    adc #(PICTURE_LOGO_SPRITES - PICTURE_BANK_START) / 64
    sta PICTURE_SPRITE_POINTERS,x
    dex
    bpl setPictureSpritePointer
    ldx #SNOWMAN_ROW_BYTES - 1
copySnowmanBitmap:
    .for (var row = 0; row < SNOWMAN_ROWS; row++) {
        lda snowmanBitmap + row * SNOWMAN_ROW_BYTES,x
        sta SNOWMAN_BITMAP + row * SCREEN_COLUMNS * 8,x
    }
    dex
    bmi snowmanBitmapCopied
    jmp copySnowmanBitmap
snowmanBitmapCopied:
    ldx #SNOWMAN_COLUMNS - 1
copySnowmanScreen:
    .for (var row = 0; row < SNOWMAN_ROWS; row++) {
        lda snowmanScreen + row * SNOWMAN_COLUMNS,x
        sta PICTURE_SCREEN + (SNOWMAN_TOP + row) * SCREEN_COLUMNS + SNOWMAN_LEFT,x
    }
    dex
    bpl copySnowmanScreen
    rts

showSnowman:
    lda finalePhase
    cmp #FINALE_CIRCLES
    beq blinkSnowman
    lda #0
    sta pictureMode
snowmanIdle:
    rts
blinkSnowman:
    ldx snowmanBlinkStep
    cpx #SNOWMAN_BLINK_STEPS
    beq snowmanIdle
    dec framesToNextSnowmanBlink
    bne snowmanIdle
    lda #FRAMES_PER_BLINK_STEP
    sta framesToNextSnowmanBlink
    inc snowmanBlinkStep
    cpx #0
    bne toggleSnowman
    jsr colorSnowman
toggleSnowman:
    lda pictureMode
    eor #BITMAP_MODE
    sta pictureMode
    rts

colorSnowman:
    ldx #SNOWMAN_COLUMNS - 1
copySnowmanColors:
    .for (var row = 0; row < SNOWMAN_ROWS; row++) {
        lda snowmanColors + row * SNOWMAN_COLUMNS,x
        sta COLOR_RAM + (SNOWMAN_TOP + row) * SCREEN_COLUMNS + SNOWMAN_LEFT,x
    }
    dex
    bpl copySnowmanColors
    rts

selectVideoBank:
    lda finalePhase
    beq videoBankSelected
    ldx #0
    lda pictureMode
    beq pictureModeChosen
    inx
pictureModeChosen:
    lda VIDEO_BANK
    and #$ff - VIDEO_BANK_BITS
    ora videoBanks,x
    sta VIDEO_BANK
    lda memorySetups,x
    sta MEMORY_SETUP
    lda horizontalControls,x
    sta HORIZONTAL_CONTROL
videoBankSelected:
    rts

pictureMode:            .byte 0
snowmanBlinkStep:       .byte 0
framesToNextSnowmanBlink: .byte FRAMES_PER_BLINK_STEP
videoBanks:             .byte TEXT_VIDEO_BANK, PICTURE_VIDEO_BANK
memorySetups:           .byte SCREEN_0400_CHARSET_3000, PICTURE_MEMORY_SETUP
horizontalControls:     .byte SINGLE_COLOR_40_COLUMNS, MULTICOLOR_40_COLUMNS
snowmanBitmap:          :SnowmanBitmap()
snowmanScreen:          :SnowmanScreen()
snowmanColors:          :SnowmanColors()
.assert "Program must end below the picture bank data", * <= PICTURE_SCREEN, true
.assert "Picture sprites must end above the snowman", PICTURE_LOGO_SPRITES + KNA_SPRITE_COUNT * 64 <= SNOWMAN_BITMAP, true

*=* "Corner logos"
unpackLogoChars:
    ldx #7
unpackLogoCharLine:
    .for (var index = 0; index < logoCharList.size(); index++) {
        lda CHARACTER_ROM + logoCharList.get(index) * 8,x
        sta GREETING_CHARSET + (LOGO_CHARS_START + index) * 8,x
    }
    dex
    bpl unpackLogoCharLine
    rts

showCornerLogos:
    lda snowCaptionRunning
    beq cornerLogosIdle
    lda snowStopped
    bne cornerLogosIdle
    ldx cornerToDraw
    cpx #CORNER_COUNT
    bne drawCorner
    lda starsLeft
    beq cornerLogosIdle
    dec framesToNextLogoStep
    bne cornerLogosIdle
    ldx logoStep
    lda logoStepFrames,x
    sta framesToNextLogoStep
    txa
    asl
    asl
    sta arrangementStart
    lda #0
    sta cornerToDraw
    inx
    cpx #CORNER_LOGO_STEPS
    bne logoStepChosen
    ldx #FIRST_SHUFFLE_STEP
logoStepChosen:
    stx logoStep
cornerLogosIdle:
    rts

drawCorner:
    inc cornerToDraw
    lda cornerRows,x
    sta cornerRow
    lda cornerColumns,x
    sta cornerColumn
    txa
    clc
    adc arrangementStart
    tax
    ldy logoArrangements,x
    ldx logoStarts,y
    lda #CORNER_LOGO_ROWS
    sta cornerRowsLeft
drawCornerRow:
    ldy cornerRow
    jsr pointAtRow
    ldy cornerColumn
    lda #CORNER_LOGO_COLUMNS
    sta cornerCellsLeft
drawCornerCell:
    lda cornerLogoColors,x
    sta cellColor
    lda cornerLogoChars,x
    jsr drawCell
    inx
    iny
    dec cornerCellsLeft
    bne drawCornerCell
    inc cornerRow
    dec cornerRowsLeft
    bne drawCornerRow
    rts

framesToNextLogoStep:   .byte FRAMES_BEFORE_CORNER_LOGOS
logoStep:               .byte 0
arrangementStart:       .byte 0
cornerToDraw:           .byte CORNER_COUNT
cornerRow:              .byte 0
cornerColumn:           .byte 0
cornerRowsLeft:         .byte 0
cornerCellsLeft:        .byte 0
cornerRows:             .fill CORNER_COUNT, cornerRowList.get(i)
cornerColumns:          .fill CORNER_COUNT, cornerColumnList.get(i)
logoStarts:             .fill cornerLogoCodes.size(), i * CORNER_LOGO_CELLS
logoStepFrames:
    .fill SINGLE_LOGO_STEPS, floor((i + 1) * SINGLE_LOGOS_FRAMES / SINGLE_LOGO_STEPS) - floor(i * SINGLE_LOGOS_FRAMES / SINGLE_LOGO_STEPS)
    .byte CORNER_LOGOS_PAUSE_FRAMES
    .fill shuffledLogos.size(), FRAMES_PER_SHUFFLE
logoArrangements:       :CornerLogoArrangements()
cornerLogoChars:        :CornerLogoChars()
cornerLogoColors:       :CornerLogoColors()
.assert "Corner logos must end below the picture bank data", * <= PICTURE_SCREEN, true
.assert "Arrangements must fit one byte index", CORNER_LOGO_STEPS * CORNER_COUNT <= 256, true

*=* "Ending"
startEnding:
    inc endingStarted
    ldy #CREDITS_CAPTION_ROW
    jsr pointAtRow
    lda #BACKGROUND_COLOR
    sta cellColor
    ldy #creditsColumn(CREDITS_CAPTION) + CREDITS_CAPTION.size() - 1
eraseCaptionCell:
    lda #SPACE_CHAR
    jsr drawCell
    dey
    cpy #creditsColumn(CREDITS_CAPTION)
    bcs eraseCaptionCell
    rts

countEndingFrame:
    lda framesBeforeMusicStops
    beq endingIdle
    dec framesBeforeMusicStops
    beq stopMusic
endingIdle:
    rts

stopLogoAtCenterLine:
    lda endingStarted
    beq endingIdle
    lda logoLineHigh
    bne endingIdle
    lda logoLine
    cmp #LOGO_CENTERED_LINE
    bcc endingIdle
    cmp #LOGO_CENTERED_LINE + LOGO_FALL_LINES_PER_FRAME
    bcs endingIdle
    lda #LOGO_CENTERED_LINE
    sta logoLine
    inc logoCentering
    rts

moveLogoToCenter:
    lda logoLeft
    cmp #LOGO_CENTERED_LEFT
    beq displayCenteredLogo
    clc
    adc #LOGO_CENTERING_PIXELS_PER_FRAME
    sta logoLeft
    rts
displayCenteredLogo:
    lda centeredLogoFramesLeft
    cmp #CENTERED_LOGO_FRAMES
    bne farewellWritten
    jsr writeFarewell
farewellWritten:
    dec centeredLogoFramesLeft
    bne endingIdle
    jmp resetComputer

writeFarewell:
    lda #FAREWELL_COLOR
    sta cellColor
    .for (var line = 0; line < farewellLines.size(); line++) {
        ldy #FAREWELL_FIRST_ROW + line * FAREWELL_ROW_STEP
        jsr pointAtRow
        ldx #farewellLines.get(line).size() - 1
        ldy #floor((SCREEN_COLUMNS - farewellLines.get(line).size()) / 2) + farewellLines.get(line).size() - 1
    writeFarewellCell:
        lda farewellText + line * farewellLines.get(0).size(),x
        jsr drawCell
        dey
        dex
        bpl writeFarewellCell
    }
    rts

stopMusic:
    lda #1
    sta musicStopped
    lda #0
    ldx #SID_REGISTER_COUNT - 1
silenceSid:
    sta SID,x
    dex
    bpl silenceSid
    rts

playTune:
    lda musicStopped
    bne tuneSkipped
    jmp music.play
tuneSkipped:
    rts

farewellText:
    .for (var line = 0; line < farewellLines.size(); line++) {
        .text farewellLines.get(line)
    }
endingStarted:          .byte 0
framesBeforeMusicStops: .byte FRAMES_BEFORE_MUSIC_STOPS
logoCentering:          .byte 0
centeredLogoFramesLeft: .byte CENTERED_LOGO_FRAMES
musicStopped:           .byte 0
.assert "Farewell must have two lines", farewellLines.size(), 2
.assert "Falling logo must be left of the center", LOGO_FIRST_LEFT < LOGO_CENTERED_LEFT, true
.assert "Logo must reach the center exactly", mod(LOGO_CENTERED_LEFT - LOGO_FIRST_LEFT, LOGO_CENTERING_PIXELS_PER_FRAME), 0
.assert "Ending must end below the picture bank data", * <= PICTURE_SCREEN, true

*=* "Opening caption"
blinkOpeningCaption:
    lda openingCaptionChangesLeft
    beq openingCaptionIdle
    lda clearingRow
    cmp #ROWS_WIPED_BEFORE_CAPTION
    bcc openingCaptionIdle
    dec framesToNextCaptionChange
    bne openingCaptionIdle
    ldy #OPENING_CAPTION_ROW
    jsr pointAtRow
    ldy #OPENING_CAPTION_COLUMN + OPENING_CAPTION.size() - 1
    ldx #OPENING_CAPTION.size() - 1
    dec openingCaptionChangesLeft
    lda openingCaptionChangesLeft
    lsr
    bcc hideOpeningCaption
    lda #OPENING_CAPTION_VISIBLE_FRAMES
    sta framesToNextCaptionChange
    lda #OPENING_CAPTION_COLOR
    sta cellColor
showCaptionCell:
    lda openingCaptionText,x
    jsr drawCell
    dey
    dex
    bpl showCaptionCell
openingCaptionIdle:
    rts
hideOpeningCaption:
    lda #OPENING_CAPTION_HIDDEN_FRAMES
    sta framesToNextCaptionChange
    lda #BACKGROUND_COLOR
    sta cellColor
hideCaptionCell:
    lda #SPACE_CHAR
    jsr drawCell
    dey
    dex
    bpl hideCaptionCell
    rts

openingCaptionChangesLeft: .byte OPENING_CAPTION_BLINKS * 2
framesToNextCaptionChange: .byte 1
openingCaptionText:     .text OPENING_CAPTION
.assert "Opening caption must be gone before the tree starts", OPENING_CAPTION_BLINKS * (OPENING_CAPTION_VISIBLE_FRAMES + OPENING_CAPTION_HIDDEN_FRAMES) < (SCREEN_ROWS - ROWS_WIPED_BEFORE_CAPTION) * fadeColorList.size() * FRAMES_PER_FADE_STEP, true
.assert "Opening caption must be on a wiped row", OPENING_CAPTION_ROW < ROWS_WIPED_BEFORE_CAPTION, true
.assert "Opening caption must end below the picture bank data", * <= PICTURE_SCREEN, true
