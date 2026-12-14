use alloc::format;
use alloc::string::String;
use core::time::Duration;

use uefi::boot;

use crate::ac97::Ac97;
use crate::hd_audio::{HdAudio, HdAudioProblem};
use crate::ports::{read_byte, write_byte};
use crate::synthesizer::{Effect, Synthesizer};

const TIMER_HERTZ: u32 = 1_193_182;
const TIMER_COMMAND_PORT: u16 = 0x43;
const TIMER_SPEAKER_PORT: u16 = 0x42;
const SPEAKER_GATE_PORT: u16 = 0x61;
const SPEAKER_SQUARE_WAVE: u8 = 0xB6;
const TIMER_GATE: u8 = 0x01;
const SPEAKER_DATA: u8 = 0x02;
const TIMER_OUTPUT: u8 = 0x20;
const WRITABLE_GATE_BITS: u8 = 0x0F;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum SoundOutput {
    Card,
    Speaker,
}

enum Card {
    HdAudio(HdAudio),
    Ac97(Ac97),
}

pub struct Sound {
    synthesizer: Synthesizer,
    card: Result<Card, HdAudioProblem>,
    speaker: Speaker,
    pub output: SoundOutput,
}

impl Sound {
    pub fn enable() -> Self {
        let mut synthesizer = Synthesizer::new();
        let card = match HdAudio::enable(&mut synthesizer) {
            Ok(card) => Ok(Card::HdAudio(card)),
            Err(problem) => Ac97::enable(&mut synthesizer).map(Card::Ac97).ok_or(problem),
        };
        let output = if card.is_ok() { SoundOutput::Card } else { SoundOutput::Speaker };
        Self { synthesizer, card, speaker: Speaker::enable(), output }
    }

    pub fn card_works(&self) -> bool {
        self.card.is_ok()
    }

    pub fn card_description(&self) -> String {
        match &self.card {
            Ok(Card::HdAudio(card)) => format!("HD audio: {}", card.description()),
            Ok(Card::Ac97(_)) => "HD audio: using the older AC97 card".into(),
            Err(problem) => format!("HD audio: {}", problem.message()),
        }
    }

    pub fn choose(&mut self, output: SoundOutput, test_effect: Effect, tick: usize) {
        if output == SoundOutput::Card && !self.card_works() {
            return;
        }
        self.speaker.playing = None;
        self.output = output;
        self.play(test_effect, tick);
    }

    pub fn play(&mut self, effect: Effect, tick: usize) {
        match self.output {
            SoundOutput::Card => self.synthesizer.play(effect),
            SoundOutput::Speaker => self.speaker.play(effect, tick),
        }
    }

    pub fn refresh(&mut self, tick: usize) {
        self.speaker.refresh(tick);
        match &mut self.card {
            Ok(Card::HdAudio(card)) => card.refill(&mut self.synthesizer),
            Ok(Card::Ac97(card)) => card.refill(&mut self.synthesizer),
            Err(_) => {}
        }
    }
}

struct Speaker {
    timer_works: bool,
    playing: Option<(Effect, usize)>,
    sounding_hertz: Option<u32>,
}

impl Speaker {
    fn enable() -> Self {
        Self { timer_works: timer_makes_tones(), playing: None, sounding_hertz: None }
    }

    fn play(&mut self, effect: Effect, tick: usize) {
        let explosion_continues = matches!(self.playing, Some((Effect::Explosion, _)));
        if effect == Effect::Explosion || !explosion_continues {
            self.playing = Some((effect, tick));
        }
    }

    fn refresh(&mut self, tick: usize) {
        let hertz = self
            .playing
            .and_then(|(effect, started_at_tick)| effect.speaker_hertz(tick.saturating_sub(started_at_tick)));
        if hertz.is_none() {
            self.playing = None;
        }
        if !self.timer_works {
            if let Some(hertz) = hertz {
                pulse_speaker(hertz);
            }
            return;
        }
        if hertz == self.sounding_hertz {
            return;
        }
        match hertz {
            Some(hertz) => {
                start_timer_tone(hertz);
                change_gate(TIMER_GATE | SPEAKER_DATA, 0);
            }
            None => change_gate(0, TIMER_GATE | SPEAKER_DATA),
        }
        self.sounding_hertz = hertz;
    }
}

impl Drop for Speaker {
    fn drop(&mut self) {
        change_gate(0, TIMER_GATE | SPEAKER_DATA);
    }
}

fn change_gate(raised_bits: u8, lowered_bits: u8) {
    let current = read_byte(SPEAKER_GATE_PORT) & WRITABLE_GATE_BITS;
    write_byte(SPEAKER_GATE_PORT, current & !lowered_bits | raised_bits);
}

fn start_timer_tone(hertz: u32) {
    let [low, high, ..] = (TIMER_HERTZ / hertz).to_le_bytes();
    write_byte(TIMER_COMMAND_PORT, SPEAKER_SQUARE_WAVE);
    write_byte(TIMER_SPEAKER_PORT, low);
    write_byte(TIMER_SPEAKER_PORT, high);
}

fn timer_makes_tones() -> bool {
    start_timer_tone(1000);
    change_gate(TIMER_GATE, SPEAKER_DATA);
    let first_output = read_byte(SPEAKER_GATE_PORT) & TIMER_OUTPUT;
    let output_changes = (0..200).any(|_| {
        boot::stall(Duration::from_micros(50));
        read_byte(SPEAKER_GATE_PORT) & TIMER_OUTPUT != first_output
    });
    change_gate(0, TIMER_GATE | SPEAKER_DATA);
    output_changes
}

fn pulse_speaker(hertz: u32) {
    let pulse_milliseconds = 4;
    let half_period = Duration::from_micros(500_000 / hertz as u64);
    for _ in 0..(hertz * pulse_milliseconds / 1000).max(1) {
        change_gate(SPEAKER_DATA, TIMER_GATE);
        boot::stall(half_period);
        change_gate(0, TIMER_GATE | SPEAKER_DATA);
        boot::stall(half_period);
    }
}
