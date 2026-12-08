#import "consts.asm"

.var music = LoadSid("No_Name.sid")

* = $0801 "Basic upstart"
    BasicUpstart2(start)

* = music.location "Music"
    .fill music.size, music.getData(i)

* = music.location + music.size "Code"
start:
    sei
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #$ff
    sta $dc02
    lda #$00
    sta $dc03
    jsr copyRomFont
    lda #music.startSong - 1
    jsr music.init
#if CRACKED
    jsr runIntro
#endif
    jsr installMusicIrq
titleLoop:
    jsr showTitleScreen
    jsr startGame

mainLoop:
    jsr waitForFrame
    jsr applyScroll
    jsr placePlayerSprites
    jsr placeEnemySprites
    jsr readInput
    jsr updateLife
    jsr findPlayerCell
    jsr updateEnemies
    jsr selectClosestEnemies
    jsr updateHudTimer
    jsr updateCamera
    lda gameWon
    beq mainLoop
    jsr showWinScreen
    jmp titleLoop

startGame:
    jsr restoreMap
    lda $dd00
    and #~DD00_BANK_BITS
    ora #DD00_BANK_0
    sta $dd00
    jsr setupVic
    jsr fillColorRam
    lda #0
    sta gameWon
    sta keys
    sta scoreLow
    sta scoreHigh
    sta deathsLow
    sta deathsHigh
    sta hudPinned
    sta idleFrames
    sta litCount
    sta colorWritesReady
    jsr initHud
    jsr initPlayer
    jsr resetEnemies
    jmp initCamera

installMusicIrq:
    sei
    lda #<musicIrq
    sta $0314
    lda #>musicIrq
    sta $0315
    lda #MUSIC_IRQ_LINE
    sta $d012
    lda $d011
    and #%01111111
    sta $d011
    lda #1
    sta $d01a
    sta $d019
    cli
    rts

musicIrq:
    cld
    lda #1
    sta $d019
    jsr music.play
    jmp KERNAL_IRQ_RETURN

setupVic:
    lda #BORDER_COLOR
    sta $d020
    lda #BACKGROUND_COLOR
    sta $d021
    lda #BRICK_FILL_COLOR
    sta $d022
    lda #BRICK_LIGHT_COLOR
    sta $d023
    lda #SCREEN_A_D018
    sta $d018
    lda #D016_MULTICOLOR_38_COLUMNS
    sta $d016
    lda #D011_SCREEN_ON_24_ROWS
    sta $d011
    lda #0
    sta $d015
    sta $d017
    sta $d01b
    sta $d01d
    rts

waitForFrame:
!waitForBottom:
    bit $d011
    bpl !waitForBottom-
!waitForTop:
    bit $d011
    bmi !waitForTop-
    rts

#import "input.asm"
#import "level.asm"
#import "player.asm"
#import "camera.asm"
#import "items.asm"
#import "enemies.asm"
#import "hud.asm"

#import "sprites.asm"
#import "charset.asm"

* = ALPHABET_CODE "Alphabet"
#import "alphabet.asm"
#import "title.asm"
#if CRACKED
#import "intro.asm"
#endif

* = MAP_SOURCE "Map source"
    LevelMap()

#if CRACKED
introLogoBitmap:
    .import binary "kaplus_logo_bitmap.bin"
introLogoScreen:
    .import binary "kaplus_logo_screen.bin"
introLogoColors:
    .import binary "kaplus_logo_colors.bin"
.if (* > $d000) .error "intro logo runs into I/O area"
#endif
