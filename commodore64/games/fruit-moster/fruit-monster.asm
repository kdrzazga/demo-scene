#import "consts.asm"

* = $0801 "Basic upstart"
    BasicUpstart2(start)

#if CRACKED
.var music = LoadSid("Variation.sid")
.const TRACK_STOP = $fe
.const TRACK_LOOP = $ff
.var trackEnds = List().add($16a7, $16ae, $16bf).lock()
.var loopedMusic = List()
.for (var i = 0; i < music.size; i++) .eval loopedMusic.add(music.getData(i) & $ff)
.for (var voice = 0; voice < trackEnds.size(); voice++) {
    .var trackEnd = trackEnds.get(voice) - music.location
    .errorif loopedMusic.get(trackEnd) != TRACK_STOP, "the tune has no stop marker here"
    .eval loopedMusic.set(trackEnd, TRACK_LOOP)
}
* = music.location "Music"
    .fill loopedMusic.size(), loopedMusic.get(i)
* = music.location + music.size "Code"
#else
* = $0810 "Code"
#endif
start:
    sei
    cld
    ldx #$ff
    txs
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #$ff
    sta $dc02
    lda #0
    sta $dc03
    sta $d015
#if CRACKED
    jsr runIntro
#endif
    jsr copyRomCharacters
    jsr setupVic
    jsr setupSprites
    jsr initSound

showTitle:
    jsr resetGame
    jsr loadLevel
    jsr drawTitle
!waiting:
    jsr waitForFrame
    jsr updateSound
    jsr animateLiquids
    jsr readInput
    lda inputPressed
    and #INPUT_FIRE
    beq !waiting-

startGame:
    lda #SOUND_START
    jsr playEffect
    jsr resetGame

startLevel:
    jsr loadLevel

gameLoop:
    jsr playFrame
    jsr readInput
    jsr updateMonster
    jsr eatFruits
    jsr updateEnemies
    jsr checkEnemies
    jsr updateBestScore
    lda isDying
    bne monsterDies
#if CRACKED
    jsr readLevelSkip
    bne levelDone
#endif
    lda fruitsLeft
    bne gameLoop

levelDone:
    lda #SOUND_LEVEL_DONE
    jsr playEffect
    ldx #LEVEL_DONE_FRAMES
    jsr pauseGame
    inc level
    lda level
    cmp #LEVEL_COUNT
    bne startLevel
    dec level
    jsr hideSprites
    jsr drawVictory
    jmp returnToTitle

monsterDies:
    ldx #DYING_FRAMES
    jsr pauseGame
    lda lives
    beq gameOver
    jsr placeMonster
    jmp gameLoop

gameOver:
    jsr hideSprites
    jsr drawGameOver
returnToTitle:
    jsr waitForFrame
    jsr updateSound
    jsr readInput
    lda inputPressed
    and #INPUT_FIRE
    beq returnToTitle
    jmp showTitle

#if CRACKED
readLevelSkip:
    lda #%11011111
    sta $dc00
    lda $dc01
    ldx #$ff
    stx $dc00
    and #SKIP_KEY_ROW
    eor #SKIP_KEY_ROW
    ldy skipKeyHeld
    sta skipKeyHeld
    lda levelSkipper
    beq !done+
    tya
    eor #SKIP_KEY_ROW
    and skipKeyHeld
!done:
    rts

skipKeyHeld:
    .byte 0
#endif

playFrame:
    jsr waitForFrame
    jsr drawSprites
    jsr drawStatus
    jsr animateLiquids
    jmp updateSound

pauseGame:
    stx pauseTimer
!frame:
    jsr playFrame
    jsr readInput
    dec pauseTimer
    bne !frame-
    rts

resetGame:
    lda #0
    sta score
    sta score + 1
    sta score + 2
    sta level
    lda #MAXIMUM_LIVES
    sta lives
    rts

waitForFrame:
    lda $d011
    bmi waitForFrame
    lda $d012
    cmp #FRAME_RASTER
    bcs waitForFrame
!waiting:
    lda $d012
    cmp #FRAME_RASTER
    bcc !waiting-
    inc frameCounter
    rts

setupVic:
    lda #BLACK
    sta $d020
    lda #(SCREEN / $400) << 4 | (CHARSET / $800) << 1
    sta $d018
    lda #%00011000
    sta $d016
    lda $dd00
    ora #%00000011
    sta $dd00
    rts

frameCounter:
    .byte 0
pauseTimer:
    .byte 0
level:
    .byte 0

#import "input.asm"
#import "sound.asm"
#import "monster.asm"
#import "enemies.asm"
#import "drawsprites.asm"
#import "screen.asm"
.errorif * > SPRITE_DATA, "code runs into the sprites"

#import "sprites.asm"
#import "charset.asm"
#import "levels.asm"
#if CRACKED
#import "intro.asm"
#endif
