#import "consts.asm"

.const STRINGS_START = $7900
.const MATRICES_START = MAP_COLORS_SOURCE + MAP_ROWS * 80

BasicUpstart2(start)

* = $0810 "Code"
start:
    sei
    ldx #$ff
    txs
    lda #$35
    sta $01
    jsr storeMap
    jsr installFont
    jsr initVideo
    jsr clearScreen
    jsr installIrq
    jsr initSound
    lda #$5a
    sta zpRandom
    lda #$a5
    sta zpRandom + 1
    cli
!session:
    jsr runTitle
    jsr playGame
    jmp !session-

#import "irq.asm"
#import "input.asm"
#import "math.asm"
#import "text.asm"
#import "screens.asm"
#import "mapui.asm"
#import "game.asm"
#import "fightui.asm"
faces:
    .import binary "generated/faces.bin"
.assert "low block ends below the charset", * <= $4000, true

* = $4200 "Custom characters"
    .import binary "generated/charset.bin"

* = SPRITE_DATA "Sprites"
    .import binary "generated/sprites.bin"

* = MAP_COLORS_SOURCE "Map colours"
    .import binary "generated/map_screen.bin"
    .import binary "generated/map_color.bin"

* = MATRICES_START "Fight matrices"
#import "generated/matrices.asm"
.assert "matrices end below the bitmap", * <= BITMAP, true

* = BITMAP "Map bitmap"
    .import binary "generated/map_bitmap.bin"

* = STRINGS_START "Strings"
#import "generated/strings.asm"
.assert "strings end below bank 2", * <= $8000, true

* = $8000 "Rules and minds"
#import "hunt.asm"
#import "guide.asm"
#import "fight.asm"
#import "mind.asm"
#import "sound.asm"
#import "generated/tables.asm"
.assert "high block ends below the payoff tables", * <= payoffLo, true
.assert "payoff tables end below the I/O area", payoffHi + PAYOFF_ROWS * MAX_OPTIONS <= $d000, true
