.const SID = $d400
.const SID_VOLUME = $d418
.const VOICE_FREQUENCY_HIGH = 1
.const VOICE_PULSE_HIGH = 3
.const VOICE_CONTROL = 4
.const VOICE_ATTACK_DECAY = 5
.const VOICE_SUSTAIN_RELEASE = 6
.const GATE = 1

.const WAVE_TRIANGLE = $10
.const WAVE_SAW = $20
.const WAVE_PULSE = $40
.const WAVE_NOISE = $80


initSound:
    ldx #$18
    lda #0
!clear:
    sta SID,x
    dex
    bpl !clear-
    lda #$08
    sta SID + VOICE_PULSE_HIGH
    sta SID + 7 + VOICE_PULSE_HIGH
    sta SID + 14 + VOICE_PULSE_HIGH
    lda #$0f
    sta SID_VOLUME
    ldx #2
    lda #0
!voice:
    sta soundTimer,x
    dex
    bpl !voice-
    rts

playEffect:
    stx soundSavedX
    sty soundSavedY
    tax
    ldy effectVoice,x
    lda effectFrequency,x
    sta soundFrequency,y
    lda effectDelta,x
    sta soundDelta,y
    lda effectDuration,x
    sta soundTimer,y
    lda effectWaveform,x
    sta soundWaveform,y
    lda voiceRegisterOffset,y
    tay
    lda #0
    sta SID + VOICE_CONTROL,y
    lda effectAttackDecay,x
    sta SID + VOICE_ATTACK_DECAY,y
    lda effectSustainRelease,x
    sta SID + VOICE_SUSTAIN_RELEASE,y
    lda effectFrequency,x
    sta SID + VOICE_FREQUENCY_HIGH,y
    lda effectWaveform,x
    ora #GATE
    sta SID + VOICE_CONTROL,y
    ldx soundSavedX
    ldy soundSavedY
    rts

updateSound:
    ldx #2
!voice:
    lda soundTimer,x
    beq !next+
    ldy voiceRegisterOffset,x
    dec soundTimer,x
    bne !sweep+
    lda soundWaveform,x
    sta SID + VOICE_CONTROL,y
    jmp !next+
!sweep:
    lda soundFrequency,x
    clc
    adc soundDelta,x
    sta soundFrequency,x
    sta SID + VOICE_FREQUENCY_HIGH,y
!next:
    dex
    bpl !voice-
    rts

voiceRegisterOffset:
    .byte 0, 7, 14

effectVoice:
    .byte 0, 0, 1, 2, 0, 1, 2, 2
effectWaveform:
    .byte WAVE_PULSE, WAVE_TRIANGLE, WAVE_NOISE, WAVE_NOISE, WAVE_SAW, WAVE_TRIANGLE, WAVE_PULSE, WAVE_TRIANGLE
effectFrequency:
    .byte $30, $28, $06, $40, $30, $10, $18, $10
effectDelta:
    .byte 0, 6, 0, $fe, $ff, 3, 1, 2
effectDuration:
    .byte 2, 8, 6, 20, 40, 24, 60, 30
effectAttackDecay:
    .byte $00, $08, $08, $09, $0a, $08, $0c, $0a
effectSustainRelease:
    .byte $00, $00, $00, $00, $00, $00, $00, $00

soundTimer:
    .byte 0, 0, 0
soundFrequency:
    .byte 0, 0, 0
soundDelta:
    .byte 0, 0, 0
soundWaveform:
    .byte 0, 0, 0
soundSavedX:
    .byte 0
soundSavedY:
    .byte 0
