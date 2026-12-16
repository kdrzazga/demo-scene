initSound:
    lda #0
    ldx #$18
!clear:
    sta SID,x
    dex
    bpl !clear-
    lda #$0f
    sta SID_VOLUME
    rts

playSfx:
    stx sfxSavedX
    tax
    lda sfxFrequencyLo,x
    sta SID + 0
    lda sfxFrequencyHi,x
    sta SID + 1
    lda #$00
    sta SID + 2
    lda #$08
    sta SID + 3
    lda sfxAttackDecay,x
    sta SID + 5
    lda #$00
    sta SID + 6
    lda #0
    sta SID + 4
    lda sfxWaveform,x
    sta SID + 4
    ldx sfxSavedX
    rts

sfxSavedX:
    .byte 0

sfxFrequencyLo:
    .byte <sidFrequency(1047), <sidFrequency(659), <sidFrequency(1200), <sidFrequency(110), <sidFrequency(300), <sidFrequency(523)
sfxFrequencyHi:
    .byte >sidFrequency(1047), >sidFrequency(659), >sidFrequency(1200), >sidFrequency(110), >sidFrequency(300), >sidFrequency(523)
sfxWaveform:
    .byte $11, $41, $81, $21, $81, $11
sfxAttackDecay:
    .byte $02, $05, $07, $09, $0a, $09

.function note(frames, lead, echo, drone) {
    .return List().add(frames, lead, echo, drone)
}

.function toccataPhrase(octave, drone) {
    .return List().add(
        note(3, 880 * octave, 440 * octave, 0),
        note(2, 784 * octave, 392 * octave, 0),
        note(14, 880 * octave, 440 * octave, 0),
        note(6, 0, 0, 0),
        note(3, 784 * octave, 392 * octave, 0),
        note(3, 698.46 * octave, 349.23 * octave, 0),
        note(3, 659.26 * octave, 329.63 * octave, 0),
        note(3, 587.33 * octave, 293.66 * octave, 0),
        note(9, 554.37 * octave, 277.18 * octave, 0),
        note(20, 587.33 * octave, 293.66 * octave, drone))
}

.var introScore = List()
.eval introScore.addAll(toccataPhrase(1, 73.42))
.eval introScore.add(note(30, 0, 0, 0))
.const INTRO_STEPS = introScore.size()

playIntroMusic:
    jsr initSound
    lda #$00
    sta SID + VOICE_STRIDE + 2
    lda #$08
    sta SID + VOICE_STRIDE + 3
    ldx #0
!voice:
    ldy introVoiceOffset,x
    lda #$00
    sta SID + 5,y
    lda #$f6
    sta SID + 6,y
    inx
    cpx #3
    bne !voice-
    lda #0
    sta introStep
!step:
    ldx introStep
    lda introFrames,x
    sta introFramesLeft
    ldy #0
!setVoice:
    lda introStep
    clc
    adc introColumn,y
    tax
    lda introFrequencyLo,x
    ora introFrequencyHi,x
    beq !silent+
    lda introFrequencyLo,x
    pha
    lda introFrequencyHi,x
    ldx introVoiceOffset,y
    sta SID + 1,x
    pla
    sta SID + 0,x
    lda introWaveform,y
    and #$fe
    sta SID + 4,x
    lda introWaveform,y
    sta SID + 4,x
    jmp !nextVoice+
!silent:
    ldx introVoiceOffset,y
    lda introWaveform,y
    and #$fe
    sta SID + 4,x
!nextVoice:
    iny
    cpy #3
    bne !setVoice-
!hold:
    jsr waitForFrame
    jsr pollInput
    lda inputPressed
    and #INPUT_FIRE
    bne !finished+
    dec introFramesLeft
    bne !hold-
    inc introStep
    lda introStep
    cmp #INTRO_STEPS
    bne !step-
!finished:
    ldx #0
!release:
    ldy introVoiceOffset,x
    lda introWaveform,x
    and #$fe
    sta SID + 4,y
    inx
    cpx #3
    bne !release-
    jmp waitForRelease

introVoiceOffset:
    .byte 0, VOICE_STRIDE, VOICE_STRIDE * 2
introWaveform:
    .byte $21, $41, $11
introColumn:
    .byte 0, INTRO_STEPS, INTRO_STEPS * 2
introStep:
    .byte 0
introFramesLeft:
    .byte 0
introFrames:
    .fill INTRO_STEPS, introScore.get(i).get(0)
introFrequencyLo:
    .for (var voice = 1; voice <= 3; voice++) {
        .fill INTRO_STEPS, <sidFrequency(introScore.get(i).get(voice))
    }
introFrequencyHi:
    .for (var voice = 1; voice <= 3; voice++) {
        .fill INTRO_STEPS, >sidFrequency(introScore.get(i).get(voice))
    }
.assert "intro score fits one index", INTRO_STEPS * 3 <= 256, true
