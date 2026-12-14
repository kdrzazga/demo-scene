use alloc::vec::Vec;

pub const SAMPLES_PER_SECOND: u32 = 48_000;
const MAXIMUM_VOICES: usize = 12;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Effect {
    RifleShot,
    RobotShot,
    Explosion,
    HenClucks,
    EggCaught,
    EggBroken,
    BasketEmptied,
    MonsterJumps,
    FruitEaten,
    MonsterHurt,
    LevelCleared,
}

struct Recipe {
    milliseconds: u32,
    first_hertz: u32,
    last_hertz: u32,
    tone_level: i32,
    noise_level: i32,
    noise_smoothing: i32,
}

impl Effect {
    fn recipe(self) -> Recipe {
        match self {
            Effect::RifleShot => Recipe {
                milliseconds: 110,
                first_hertz: 620,
                last_hertz: 110,
                tone_level: 2200,
                noise_level: 6500,
                noise_smoothing: 2,
            },
            Effect::RobotShot => Recipe {
                milliseconds: 170,
                first_hertz: 1500,
                last_hertz: 380,
                tone_level: 3000,
                noise_level: 400,
                noise_smoothing: 1,
            },
            Effect::Explosion => Recipe {
                milliseconds: 800,
                first_hertz: 90,
                last_hertz: 30,
                tone_level: 5000,
                noise_level: 26_000,
                noise_smoothing: 14,
            },
            Effect::HenClucks => Recipe {
                milliseconds: 90,
                first_hertz: 620,
                last_hertz: 980,
                tone_level: 1500,
                noise_level: 600,
                noise_smoothing: 2,
            },
            Effect::EggCaught => Recipe {
                milliseconds: 140,
                first_hertz: 700,
                last_hertz: 1300,
                tone_level: 3200,
                noise_level: 0,
                noise_smoothing: 1,
            },
            Effect::EggBroken => Recipe {
                milliseconds: 260,
                first_hertz: 340,
                last_hertz: 70,
                tone_level: 3000,
                noise_level: 11_000,
                noise_smoothing: 3,
            },
            Effect::BasketEmptied => Recipe {
                milliseconds: 600,
                first_hertz: 440,
                last_hertz: 1760,
                tone_level: 3600,
                noise_level: 0,
                noise_smoothing: 1,
            },
            Effect::MonsterJumps => Recipe {
                milliseconds: 150,
                first_hertz: 300,
                last_hertz: 720,
                tone_level: 2200,
                noise_level: 0,
                noise_smoothing: 1,
            },
            Effect::FruitEaten => Recipe {
                milliseconds: 130,
                first_hertz: 560,
                last_hertz: 1120,
                tone_level: 3200,
                noise_level: 900,
                noise_smoothing: 1,
            },
            Effect::MonsterHurt => Recipe {
                milliseconds: 420,
                first_hertz: 520,
                last_hertz: 60,
                tone_level: 3400,
                noise_level: 9000,
                noise_smoothing: 4,
            },
            Effect::LevelCleared => Recipe {
                milliseconds: 900,
                first_hertz: 420,
                last_hertz: 1680,
                tone_level: 3600,
                noise_level: 0,
                noise_smoothing: 1,
            },
        }
    }

    pub fn speaker_hertz(self, tick: usize) -> Option<u32> {
        let steps: &[u32] = match self {
            Effect::RifleShot => &[2400, 1300, 1900, 800],
            Effect::RobotShot => &[3200, 2700, 2200, 1800, 1400, 1100],
            Effect::Explosion => &[1100, 420, 900, 350, 760, 520, 300, 640, 260, 480, 340, 240, 420, 220, 360, 280, 200, 320, 240, 200],
            Effect::HenClucks => &[900, 1200, 900],
            Effect::EggCaught => &[1200, 1500, 1900, 2400],
            Effect::EggBroken => &[900, 500, 760, 420, 600, 340, 460, 280],
            Effect::BasketEmptied => &[800, 800, 800, 1000, 1000, 1000, 1200, 1200, 1200, 1600, 1600, 1600, 1600, 1600],
            Effect::MonsterJumps => &[500, 600, 700, 850, 1000],
            Effect::FruitEaten => &[1100, 1400, 1700, 2200],
            Effect::MonsterHurt => &[1200, 700, 1000, 560, 820, 460, 640, 380, 500, 300, 380, 240],
            Effect::LevelCleared => &[
                800, 800, 800, 800, 1000, 1000, 1000, 1000, 1200, 1200, 1200, 1200, 1600, 1600, 1600, 1600, 1200, 1200,
                1200, 1600, 1600, 1600, 1600, 1600, 1600, 1600,
            ],
        };
        steps.get(tick).copied()
    }
}

struct Voice {
    recipe: Recipe,
    age: u32,
    length: u32,
    phase: u32,
    pitch_percent: u32,
    smoothed_noise: i32,
}

pub struct Synthesizer {
    voices: Vec<Voice>,
    noise_state: u32,
}

impl Synthesizer {
    pub fn new() -> Self {
        Self { voices: Vec::new(), noise_state: 0x2545_F491 }
    }

    pub fn play(&mut self, effect: Effect) {
        if self.voices.len() >= MAXIMUM_VOICES {
            self.voices.remove(0);
        }
        let recipe = effect.recipe();
        let length = recipe.milliseconds * SAMPLES_PER_SECOND / 1000;
        let pitch_percent = 85 + next_noise(&mut self.noise_state) % 31;
        self.voices.push(Voice { recipe, age: 0, length, phase: 0, pitch_percent, smoothed_noise: 0 });
    }

    pub fn next_sample(&mut self) -> i16 {
        let mut mixed = 0;
        for voice in &mut self.voices {
            mixed += voice.next_sample(&mut self.noise_state);
        }
        self.voices.retain(|voice| voice.age < voice.length);
        mixed.clamp(-30_000, 30_000) as i16
    }
}

impl Voice {
    fn next_sample(&mut self, noise_state: &mut u32) -> i32 {
        let remaining = (self.length - self.age) as i64;
        let length = self.length as i64;
        let loudness = (remaining * remaining * 256 / (length * length)) as i32;
        let first_hertz = self.recipe.first_hertz as i64;
        let last_hertz = self.recipe.last_hertz as i64;
        let hertz = last_hertz + (first_hertz - last_hertz) * remaining / length;
        let hertz = hertz as u64 * self.pitch_percent as u64 / 100;
        self.phase = self.phase.wrapping_add(((hertz << 32) / SAMPLES_PER_SECOND as u64) as u32);
        let tone = if self.phase < 1 << 31 { self.recipe.tone_level } else { -self.recipe.tone_level };

        let raw_noise = (next_noise(noise_state) >> 16) as i32 - 32_768;
        self.smoothed_noise += (raw_noise - self.smoothed_noise) / self.recipe.noise_smoothing;
        let noise = self.smoothed_noise * (self.recipe.noise_level / 16) / 2048;

        self.age += 1;
        (tone + noise) * loudness / 256
    }
}

fn next_noise(state: &mut u32) -> u32 {
    *state ^= *state << 13;
    *state ^= *state >> 17;
    *state ^= *state << 5;
    *state
}
