#![cfg_attr(not(test), no_std)]

extern crate alloc;

pub mod enemies;
pub mod levels;
pub mod monster;
#[cfg(test)]
mod tests;

use alloc::vec::Vec;

use enemies::Enemy;
use levels::{COLUMNS, FIRST_MAP_ROW, LEVELS, Level, MAP_ROWS};
use monster::Monster;

pub const TICKS_PER_SECOND: usize = 50;
pub const UNITS_PER_STEP: i32 = 256;
pub const EARTH_GRAVITY: i32 = 0x30;
pub const SPACE_GRAVITY: i32 = 0x20;
pub const MAXIMUM_LIVES: usize = 3;
pub const DYING_TICKS: usize = 50;
pub const LEVEL_DONE_TICKS: usize = 80;

#[derive(Clone, Copy, Default, PartialEq, Debug)]
pub struct Controls {
    pub left: bool,
    pub right: bool,
    pub jump: bool,
    pub drop: bool,
}

#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub enum FruitKind {
    Banana,
    Cherries,
    Apple,
}

impl FruitKind {
    fn from_symbol(symbol: u8) -> Option<Self> {
        match symbol {
            b'b' => Some(FruitKind::Banana),
            b'c' => Some(FruitKind::Cherries),
            b'a' => Some(FruitKind::Apple),
            _ => None,
        }
    }

    pub fn points(self) -> usize {
        match self {
            FruitKind::Banana => 3,
            FruitKind::Cherries => 4,
            FruitKind::Apple => 5,
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub struct Fruit {
    pub kind: FruitKind,
    pub column: usize,
    pub row: usize,
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Phase {
    Title,
    Playing,
    Dying,
    LevelDone,
    Over,
    Victory,
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Noise {
    Started,
    Jumped,
    Eaten,
    Hurt,
    LevelDone,
}

pub struct FruitMonster {
    pub phase: Phase,
    pub level_index: usize,
    pub monster: Monster,
    pub enemies: Vec<Enemy>,
    pub fruits: Vec<Fruit>,
    pub score: usize,
    pub best_score: usize,
    pub lives: usize,
    pub noises: Vec<Noise>,
    pub tick: usize,
    ticks_in_pause: usize,
    previous_controls: Controls,
}

impl FruitMonster {
    pub fn new() -> Self {
        let mut game = Self {
            phase: Phase::Title,
            level_index: 0,
            monster: Monster::at_start(),
            enemies: Vec::new(),
            fruits: Vec::new(),
            score: 0,
            best_score: 0,
            lives: MAXIMUM_LIVES,
            noises: Vec::new(),
            tick: 0,
            ticks_in_pause: 0,
            previous_controls: Controls::default(),
        };
        game.open_level(0);
        game
    }

    pub fn level(&self) -> &'static Level {
        &LEVELS[self.level_index]
    }

    pub fn proceed(&mut self) {
        match self.phase {
            Phase::Title => {
                self.score = 0;
                self.lives = MAXIMUM_LIVES;
                self.open_level(0);
                self.phase = Phase::Playing;
                self.noises.push(Noise::Started);
            }
            Phase::Over | Phase::Victory => {
                self.open_level(0);
                self.phase = Phase::Title;
            }
            Phase::Playing | Phase::Dying | Phase::LevelDone => {}
        }
    }

    pub fn update(&mut self, controls: Controls) {
        self.tick += 1;
        match self.phase {
            Phase::Playing => self.play(controls),
            Phase::Dying => self.finish_pause(DYING_TICKS),
            Phase::LevelDone => self.finish_pause(LEVEL_DONE_TICKS),
            Phase::Title | Phase::Over | Phase::Victory => {}
        }
        self.previous_controls = controls;
    }

    fn open_level(&mut self, level_index: usize) {
        self.level_index = level_index;
        self.fruits = fruits_of(self.level());
        self.enemies = self.level().enemies.iter().map(Enemy::new).collect();
        self.monster = Monster::at_start();
    }

    fn play(&mut self, controls: Controls) {
        let level = self.level();
        if self.monster.advance(level, controls, self.previous_controls) {
            self.noises.push(Noise::Jumped);
        }
        self.eat_one_fruit();
        for enemy in &mut self.enemies {
            enemy.advance(self.tick);
        }
        let touched = self.enemies.iter().any(|enemy| enemy.touches(&self.monster));
        if self.monster.has_fallen_into_pit() || touched && !self.monster.is_protected() {
            self.lives = self.lives.saturating_sub(1);
            self.pause_for(Phase::Dying, Noise::Hurt);
        } else if self.fruits.is_empty() {
            self.pause_for(Phase::LevelDone, Noise::LevelDone);
        }
        self.monster.ticks_protected = self.monster.ticks_protected.saturating_sub(1);
        self.best_score = self.best_score.max(self.score);
    }

    fn eat_one_fruit(&mut self) {
        if let Some(index) = self.fruits.iter().position(|fruit| self.monster.reaches(fruit)) {
            self.score += self.fruits.swap_remove(index).kind.points();
            self.monster.start_eating();
            self.noises.push(Noise::Eaten);
        }
    }

    fn pause_for(&mut self, phase: Phase, noise: Noise) {
        self.phase = phase;
        self.ticks_in_pause = 0;
        self.noises.push(noise);
    }

    fn finish_pause(&mut self, length: usize) {
        self.ticks_in_pause += 1;
        if self.ticks_in_pause < length {
            return;
        }
        match self.phase {
            Phase::Dying if self.lives == 0 => self.phase = Phase::Over,
            Phase::Dying => {
                self.monster = Monster::at_start();
                self.phase = Phase::Playing;
            }
            _ if self.level_index + 1 == LEVELS.len() => self.phase = Phase::Victory,
            _ => {
                self.open_level(self.level_index + 1);
                self.phase = Phase::Playing;
            }
        }
    }
}

impl Default for FruitMonster {
    fn default() -> Self {
        Self::new()
    }
}

pub fn fruits_of(level: &Level) -> Vec<Fruit> {
    (FIRST_MAP_ROW..FIRST_MAP_ROW + MAP_ROWS)
        .flat_map(|row| (0..COLUMNS).map(move |column| (column, row)))
        .filter_map(|(column, row)| {
            FruitKind::from_symbol(level.symbol_at(column, row)).map(|kind| Fruit { kind, column, row })
        })
        .collect()
}
