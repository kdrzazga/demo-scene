#include "c64.h"

#define SID_VOICE_COUNT 3
#define SID_VOICE_STRIDE 7
#define SID_FREQUENCY_LOW 0
#define SID_FREQUENCY_HIGH 1
#define SID_PULSE_LOW 2
#define SID_PULSE_HIGH 3
#define SID_CONTROL 4
#define SID_ATTACK_DECAY 5
#define SID_SUSTAIN_RELEASE 6
#define SID_VOLUME 0x18
#define SID_OSCILLATOR3 0x1B
#define SID_ENVELOPE3 0x1C
#define SID_THIRD_VOICE 2

#define CONTROL_GATE 0x01
#define CONTROL_TEST 0x08
#define CONTROL_WAVEFORMS 0xF0
#define CONTROL_PULSE 0x40
#define CONTROL_NOISE 0x80
#define VOLUME_MASK 0x0F
#define PULSE_WIDTH_HIGH_MASK 0x0F
#define PULSE_WIDTH_FULL 0x0FFF
#define NIBBLE_SHIFT 4
#define NIBBLE_MASK 0x0F
#define FULL_LEVEL 15

#define PIT_CLOCKS_PER_MILLISECOND 1193u
#define PIT_CLOCKS_PER_SECOND 1193182u
#define PAL_DIVISOR_NUMERATOR 20318003ul
#define LARGEST_PIT_DIVISOR 0xFFFFul
#define SMALLEST_NOISE_DIVISOR 60u
#define NOISE_DIVISOR_FRACTION_SHIFT 4
#define NOISE_RANDOM_SPAN 3
#define NOISE_STEP_CLOCKS (PIT_CLOCKS_PER_SECOND / 2000u)
#define ARPEGGIO_STEP_CLOCKS (PIT_CLOCKS_PER_SECOND / 60u)

#define PIT_COMMAND_PORT 0x43
#define PIT_SPEAKER_PORT 0x42
#define PIT_SPEAKER_SQUARE_WAVE 0xB6
#define SPEAKER_PORT 0x61
#define SPEAKER_ENABLE_BITS 0x03

#define RANDOM_MULTIPLIER 1103515245ul
#define RANDOM_INCREMENT 12345ul
#define RANDOM_OUTPUT_SHIFT 16

enum envelope_phase {
    PHASE_SILENT,
    PHASE_ATTACK_DECAY,
    PHASE_SUSTAIN,
    PHASE_RELEASE
};

typedef struct {
    byte phase;
    byte release_level;
    unsigned phase_started;
} Voice;

static const word attack_milliseconds[16] = {
    2, 8, 16, 24, 38, 56, 68, 80, 100, 250, 500, 800, 1000, 3000, 5000, 8000
};

static const word decay_release_milliseconds[16] = {
    6, 24, 48, 72, 114, 168, 204, 240, 300, 750, 1500, 2400, 3000, 9000, 15000, 24000
};

static byte registers[SID_REGISTER_COUNT];
static Voice voices[SID_VOICE_COUNT];
static int speaker_on;
static unsigned speaker_divisor;
static int playing_voice;
static unsigned arpeggio_started;
static unsigned noise_started;
static unsigned long random_state = 1;

static byte voice_register(int voice, int offset)
{
    return registers[voice * SID_VOICE_STRIDE + offset];
}

static unsigned random_number(void)
{
    random_state = random_state * RANDOM_MULTIPLIER + RANDOM_INCREMENT;
    return (unsigned)(random_state >> RANDOM_OUTPUT_SHIFT);
}

static unsigned clocks_from_milliseconds(unsigned milliseconds)
{
    return milliseconds * PIT_CLOCKS_PER_MILLISECOND;
}

static unsigned attack_decay_clocks(int voice)
{
    byte attack_decay = voice_register(voice, SID_ATTACK_DECAY);
    return clocks_from_milliseconds(attack_milliseconds[attack_decay >> NIBBLE_SHIFT]
                                    + decay_release_milliseconds[attack_decay & NIBBLE_MASK]);
}

static byte sustain_level(int voice)
{
    return voice_register(voice, SID_SUSTAIN_RELEASE) >> NIBBLE_SHIFT;
}

static unsigned release_clocks(int voice)
{
    unsigned full = decay_release_milliseconds[voice_register(voice, SID_SUSTAIN_RELEASE) & NIBBLE_MASK];
    return clocks_from_milliseconds(full * voices[voice].release_level / FULL_LEVEL);
}

static void advance_envelope(int voice, unsigned now)
{
    Voice *state = &voices[voice];
    unsigned elapsed = now - state->phase_started;
    if (state->phase == PHASE_ATTACK_DECAY && elapsed >= attack_decay_clocks(voice)) {
        state->phase = sustain_level(voice) ? PHASE_SUSTAIN : PHASE_SILENT;
        state->phase_started = now;
    } else if (state->phase == PHASE_RELEASE && elapsed >= release_clocks(voice)) {
        state->phase = PHASE_SILENT;
    }
}

static void change_gate(int voice, int gate_on, unsigned now)
{
    Voice *state = &voices[voice];
    if (gate_on) {
        state->phase = PHASE_ATTACK_DECAY;
        state->phase_started = now;
    } else if (state->phase == PHASE_ATTACK_DECAY || state->phase == PHASE_SUSTAIN) {
        state->release_level = state->phase == PHASE_SUSTAIN ? sustain_level(voice) : FULL_LEVEL;
        state->phase = PHASE_RELEASE;
        state->phase_started = now;
    }
}

static unsigned long tone_divisor(int voice)
{
    unsigned frequency = voice_register(voice, SID_FREQUENCY_LOW) | voice_register(voice, SID_FREQUENCY_HIGH) << 8;
    if (frequency == 0)
        return 0;
    return PAL_DIVISOR_NUMERATOR / frequency;
}

static int pulse_is_flat(int voice)
{
    unsigned width = voice_register(voice, SID_PULSE_LOW)
                     | (voice_register(voice, SID_PULSE_HIGH) & PULSE_WIDTH_HIGH_MASK) << 8;
    return width == 0 || width == PULSE_WIDTH_FULL;
}

static int voice_audible(int voice)
{
    byte control = voice_register(voice, SID_CONTROL);
    byte waveforms = control & CONTROL_WAVEFORMS;
    unsigned long divisor = tone_divisor(voice);
    if (voices[voice].phase == PHASE_SILENT || !waveforms || (control & CONTROL_TEST))
        return 0;
    if (waveforms == CONTROL_PULSE && pulse_is_flat(voice))
        return 0;
    return divisor != 0 && divisor <= LARGEST_PIT_DIVISOR;
}

static void speaker_silent(void)
{
    if (!speaker_on)
        return;
    port_write(SPEAKER_PORT, port_read(SPEAKER_PORT) & ~SPEAKER_ENABLE_BITS);
    speaker_on = 0;
}

static void speaker_tone(unsigned divisor)
{
    if (speaker_on && divisor == speaker_divisor)
        return;
    port_write(PIT_COMMAND_PORT, PIT_SPEAKER_SQUARE_WAVE);
    port_write(PIT_SPEAKER_PORT, divisor & 0xFF);
    port_write(PIT_SPEAKER_PORT, divisor >> 8);
    speaker_divisor = divisor;
    if (!speaker_on)
        port_write(SPEAKER_PORT, port_read(SPEAKER_PORT) | SPEAKER_ENABLE_BITS);
    speaker_on = 1;
}

static int next_audible_voice(int after)
{
    int step;
    for (step = 1; step <= SID_VOICE_COUNT; step++) {
        int voice = (after + step) % SID_VOICE_COUNT;
        if (voice_audible(voice))
            return voice;
    }
    return -1;
}

static unsigned noise_divisor(unsigned long divisor)
{
    unsigned long noisy = (divisor >> NOISE_DIVISOR_FRACTION_SHIFT) * (1 + random_number() % NOISE_RANDOM_SPAN);
    if (noisy < SMALLEST_NOISE_DIVISOR)
        noisy = SMALLEST_NOISE_DIVISOR;
    return (unsigned)noisy;
}

static void play_voice(int voice, unsigned now)
{
    unsigned long divisor = tone_divisor(voice);
    if (!(voice_register(voice, SID_CONTROL) & CONTROL_NOISE)) {
        speaker_tone((unsigned)divisor);
        return;
    }
    if (speaker_on && voice == playing_voice && now - noise_started < NOISE_STEP_CLOCKS)
        return;
    noise_started = now;
    speaker_tone(noise_divisor(divisor));
}

void sid_update(unsigned now)
{
    int voice;
    for (voice = 0; voice < SID_VOICE_COUNT; voice++)
        if (voices[voice].phase != PHASE_SILENT)
            advance_envelope(voice, now);
    if (!(registers[SID_VOLUME] & VOLUME_MASK)) {
        speaker_silent();
        return;
    }
    voice = playing_voice;
    if (!voice_audible(voice) || now - arpeggio_started >= ARPEGGIO_STEP_CLOCKS) {
        voice = next_audible_voice(playing_voice);
        arpeggio_started = now;
    }
    if (voice < 0) {
        speaker_silent();
        return;
    }
    if (voice != playing_voice)
        noise_started = now - NOISE_STEP_CLOCKS;
    play_voice(voice, now);
    playing_voice = voice;
}

void sid_write(unsigned register_index, byte value)
{
    unsigned now = timer_clock();
    int voice = register_index / SID_VOICE_STRIDE;
    byte previous = registers[register_index];
    registers[register_index] = value;
    if (voice < SID_VOICE_COUNT && register_index % SID_VOICE_STRIDE == SID_CONTROL
        && ((previous ^ value) & CONTROL_GATE))
        change_gate(voice, value & CONTROL_GATE, now);
    sid_update(now);
}

byte sid_read(unsigned register_index)
{
    if (register_index == SID_OSCILLATOR3)
        return (byte)random_number();
    if (register_index == SID_ENVELOPE3)
        return voice_audible(SID_THIRD_VOICE) ? FULL_LEVEL << NIBBLE_SHIFT | FULL_LEVEL : 0;
    return registers[register_index];
}

void sid_silence(void)
{
    int voice;
    for (voice = 0; voice < SID_VOICE_COUNT; voice++)
        voices[voice].phase = PHASE_SILENT;
    speaker_silent();
}
