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
    jsr resetGame

showTitle:
    jsr hideSprites
    jsr drawPlayfield
    jsr drawStatus
    jsr drawTitle
    jsr waitForFire

startGame:
    lda #SOUND_START
    jsr playEffect
    jsr resetGame
    jsr waitForFrame
    jsr drawPlayfield

gameLoop:
    jsr waitForFrame
    jsr drawSprites
    jsr drawStatus
    jsr updateSound
    jsr readInput
    jsr updateHero
    jsr updateCart
    jsr updateHens
    jsr updateEggs
    jsr updateBestScore
    lda lives
    bne gameLoop

    jsr waitForFrame
    jsr drawStatus
    jsr hideSprites
    jsr drawGameOver
    ldx #50
!pause:
    jsr waitForFrame
    jsr updateSound
    dex
    bne !pause-
    jsr waitForFire
    jmp startGame

waitForFire:
    jsr waitForFrame
    jsr updateSound
    jsr readInput
    lda inputPressed
    and #INPUT_FIRE
    beq waitForFire
    rts

waitForFrame:
    lda $d012
    cmp #FRAME_RASTER
    bcs waitForFrame
!aboveVillage:
    lda $d012
    cmp #VILLAGE_RASTER
    bcc !aboveVillage-
    lda #VILLAGE_SHARED_COLOR_LIGHT
    sta $d022
    lda #VILLAGE_SHARED_COLOR_DARK
    sta $d023
    lda #FRAME_RASTER
!waiting:
    cmp $d012
    bne !waiting-
    lda #HEN_SHARED_COLOR_LIGHT
    sta $d022
    lda #HEN_SHARED_COLOR_DARK
    sta $d023
    inc frameCounter
    rts

setupVic:
    lda #BLACK
    sta $d020
    lda #BLUE
    sta $d021
    lda #(SCREEN / $400) << 4 | (CHARSET / $800) << 1
    sta $d018
    lda #%00011000
    sta $d016
    lda #%00011011
    sta $d011
    lda $dd00
    ora #%00000011
    sta $dd00
    rts

#import "input.asm"
#import "sound.asm"
#import "game.asm"
#import "screen.asm"
.errorif * > SPRITE_DATA, "code runs into the sprites"

#import "sprites.asm"
#import "charset.asm"
#if CRACKED
#import "intro.asm"
#endif
