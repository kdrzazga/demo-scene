#import "consts.asm"

.var titleMusic = LoadSid("Warrior_of_Ras_II-Kaiv.sid")

* = $0801 "Basic upstart"
    BasicUpstart2(start)

* = $0810 "Code"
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
    jsr copyRomCharacters
    jsr setupVic
    jsr initSound
    jsr resetScoreAndLives
    jsr installRasterIrq
    cli

showTitle:
    ldx #$ff
    txs
    lda #0
    sta gameOverRequested
    jsr resetPlayScroll
    jsr drawHud
    jsr drawScore
    jsr drawLives
    jsr drawTitle
    jsr initSound
    lda #titleMusic.startSong - 1
    jsr titleMusic.init
!waitForFire:
    jsr waitForFrame
    jsr titleMusic.play
    jsr readInput
    lda inputPressed
    and #INPUT_FIRE
    beq !waitForFire-
    jsr initSound
    lda #SOUND_START
    jsr playEffect
    jsr resetScoreAndLives
    lda #0
    sta levelIndex
    jsr resetCheats
    jsr startLevel

mainLoop:
    jsr waitForFrame
    jsr readInput
    jsr updateCheats
    jsr updatePlayer
    jsr updateCamera
    jsr updateWire
    jsr updateBugs
    jsr updateRats
    jsr updateSpiders
    jsr updateZap
    jsr updateBattery
    jsr checkCircuits
    jsr updateLevelComplete
    jsr updateSound
    lda levelJumpRequested
    beq !noJump+
    lda #0
    sta levelJumpRequested
    jsr startLevel
!noJump:
    lda allBuildingsPowered
    bne !gameWon+
    lda gameOverRequested
    bne !gameOver+
    jmp mainLoop
!gameOver:
    jmp showTitle
!gameWon:
    ldx #$ff
    txs
    lda #0
    sta allBuildingsPowered
    jsr showCongratulations
    jmp showTitle

startLevel:
    ldy levelIndex
    ldx levelTableLow,y
    lda levelTableHigh,y
    tay
    jsr buildLevel
    jsr initWireMap
    jsr initColorMap
    jsr placeViewAtBottom
    jsr drawHud
    jsr drawScore
    jsr drawLives
    jsr drawBuildingNumber
    jsr copyViewToScreen
    jsr resetBugs
    jsr initRats
    jsr initSpiders
    jsr resetZap
    jsr resetBattery
    lda #BLACK
    sta $d020
    jmp initPlayer

updateLevelComplete:
    lda levelCompleteTimer
    beq !done+
    dec levelCompleteTimer
    bne !done+
    inc levelIndex
    lda levelIndex
    cmp #levelTableHigh - levelTableLow
    bcc !nextLevel+
    lda #1
    sta allBuildingsPowered
    rts
!nextLevel:
    jmp startLevel
!done:
    rts

setupVic:
    lda #BLACK
    sta $d020
    lda #PLAY_BACKGROUND
    sta $d021
    lda #SHARED_COLOR_LIGHT
    sta $d022
    lda #SHARED_COLOR_DARK
    sta $d023
    lda #%00011110
    sta $d018
    lda #%00011000
    sta $d016
    lda #%00011011
    sta $d011
    lda #0
    sta $d015
    rts

#import "irq.asm"
#import "input.asm"
#import "sound.asm"
#import "player.asm"
#import "wires.asm"
#import "circuits.asm"
#import "bugs.asm"
#import "zap.asm"
#import "rats.asm"
#import "screen.asm"
#import "hud.asm"

* = SECOND_CODE_BLOCK "Code 2"
#import "level.asm"
#import "title.asm"
#import "cheats.asm"
#import "spiders.asm"

#import "charset.asm"
#import "sprites.asm"

* = titleMusic.location "Title music"
    .fill titleMusic.size, titleMusic.getData(i)
