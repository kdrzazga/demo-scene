#![cfg_attr(not(test), no_std)]

extern crate alloc;

#[cfg(test)]
mod tests;

use alloc::vec::Vec;

pub const TICKS_PER_SECOND: usize = 60;
pub const HEN_COUNT: usize = 5;
pub const CART_LANE: usize = HEN_COUNT;
pub const LANE_CENTERS: [f32; HEN_COUNT + 1] = [120.0, 270.0, 420.0, 570.0, 720.0, 890.0];
pub const NEST_BOTTOM: f32 = 160.0;
pub const RAISED_BASKET_TOP: f32 = 384.0;
pub const LOWERED_BASKET_TOP: f32 = 476.0;
pub const GROUND: f32 = 545.0;
pub const BASKET_CAPACITY: usize = 8;
pub const MAXIMUM_LIVES: usize = 3;
pub const FULL_BASKETS_PER_LIFE: usize = 3;
pub const SPLAT_TICKS: usize = 50;

const EGGS_PER_WAVE: usize = 12;
const CLUCKING_TICKS: usize = 30;
const CATCH_DEPTH: f32 = 22.0;
const CATCH_HALF_WIDTH: f32 = 36.0;
const FULL_BASKET_BONUS: usize = 10;
const HERO_SPEED: f32 = 19.0;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum EggKind {
    Painted,
    Golden,
    Rotten,
}

impl EggKind {
    fn points(self) -> usize {
        match self {
            EggKind::Painted => 1,
            EggKind::Golden => 5,
            EggKind::Rotten => 0,
        }
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Phase {
    Title,
    Playing,
    Over,
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Noise {
    Cluck,
    Caught,
    Broken,
    BasketEmptied,
}

pub struct Egg {
    pub lane: usize,
    pub kind: EggKind,
    pub bottom: f32,
}

pub struct Splat {
    pub lane: usize,
    pub kind: EggKind,
    pub ticks_left: usize,
}

pub struct CluckingHen {
    pub lane: usize,
    pub kind: EggKind,
    pub ticks_left: usize,
}

pub struct ChickenCoop {
    pub phase: Phase,
    pub score: usize,
    pub best_score: usize,
    pub lives: usize,
    pub wave: usize,
    pub lane: usize,
    pub basket_center: f32,
    pub faces_left: bool,
    pub basket_raised: bool,
    pub eggs_in_basket: usize,
    pub full_baskets: usize,
    pub ticks_walking: usize,
    pub eggs: Vec<Egg>,
    pub splats: Vec<Splat>,
    pub clucking_hen: Option<CluckingHen>,
    pub noises: Vec<Noise>,
    ticks_until_cluck: usize,
    eggs_caught_in_wave: usize,
    random_state: u32,
}

impl ChickenCoop {
    pub fn new(seed: u32) -> Self {
        let first_lane = 2;
        Self {
            phase: Phase::Title,
            score: 0,
            best_score: 0,
            lives: MAXIMUM_LIVES,
            wave: 1,
            lane: first_lane,
            basket_center: LANE_CENTERS[first_lane],
            faces_left: false,
            basket_raised: false,
            eggs_in_basket: 0,
            full_baskets: 0,
            ticks_walking: 0,
            eggs: Vec::new(),
            splats: Vec::new(),
            clucking_hen: None,
            noises: Vec::new(),
            ticks_until_cluck: TICKS_PER_SECOND,
            eggs_caught_in_wave: 0,
            random_state: seed.max(1),
        }
    }

    pub fn start(&mut self) {
        if self.phase == Phase::Playing {
            return;
        }
        let best_score = self.best_score;
        *self = Self::new(self.random_state);
        self.best_score = best_score;
        self.phase = Phase::Playing;
    }

    pub fn step_left(&mut self) {
        if self.phase == Phase::Playing {
            self.lane = self.lane.saturating_sub(1);
            self.faces_left = true;
        }
    }

    pub fn step_right(&mut self) {
        if self.phase == Phase::Playing {
            self.lane = (self.lane + 1).min(CART_LANE);
            self.faces_left = false;
        }
    }

    pub fn raise_basket(&mut self, raised: bool) {
        if self.phase == Phase::Playing {
            self.basket_raised = raised;
        }
    }

    pub fn basket_is_full(&self) -> bool {
        self.eggs_in_basket == BASKET_CAPACITY
    }

    pub fn fall_speed(&self) -> f32 {
        (1.5 + 0.2 * (self.wave - 1) as f32).min(4.5)
    }

    pub fn update(&mut self) {
        self.noises.clear();
        if self.phase != Phase::Playing {
            return;
        }
        self.walk();
        self.unload_at_cart();
        self.advance_hens();
        self.advance_eggs();
        for splat in &mut self.splats {
            splat.ticks_left -= 1;
        }
        self.splats.retain(|splat| splat.ticks_left > 0);
        self.best_score = self.best_score.max(self.score);
        if self.lives == 0 {
            self.phase = Phase::Over;
        }
    }

    fn walk(&mut self) {
        let distance = LANE_CENTERS[self.lane] - self.basket_center;
        if distance == 0.0 {
            self.ticks_walking = 0;
            return;
        }
        self.basket_center += distance.clamp(-HERO_SPEED, HERO_SPEED);
        self.ticks_walking += 1;
    }

    fn unload_at_cart(&mut self) {
        if !self.basket_is_full() || self.basket_center != LANE_CENTERS[CART_LANE] {
            return;
        }
        self.eggs_in_basket = 0;
        self.score += FULL_BASKET_BONUS;
        self.full_baskets += 1;
        if self.full_baskets.is_multiple_of(FULL_BASKETS_PER_LIFE) {
            self.lives = (self.lives + 1).min(MAXIMUM_LIVES);
        }
        self.noises.push(Noise::BasketEmptied);
    }

    fn advance_hens(&mut self) {
        if let Some(hen) = &mut self.clucking_hen {
            hen.ticks_left -= 1;
            if hen.ticks_left == 0 {
                self.eggs.push(Egg { lane: hen.lane, kind: hen.kind, bottom: NEST_BOTTOM });
                self.clucking_hen = None;
            }
            return;
        }
        if self.ticks_until_cluck > 0 {
            self.ticks_until_cluck -= 1;
            return;
        }
        let edible_eggs_falling = self.eggs.iter().filter(|egg| egg.kind != EggKind::Rotten).count();
        if self.eggs_in_basket + edible_eggs_falling >= BASKET_CAPACITY {
            return;
        }
        let lane = self.random_below(HEN_COUNT);
        let kind = match self.random_below(10) {
            0 => EggKind::Golden,
            1 | 2 if self.wave > 1 => EggKind::Rotten,
            _ => EggKind::Painted,
        };
        self.clucking_hen = Some(CluckingHen { lane, kind, ticks_left: CLUCKING_TICKS });
        self.ticks_until_cluck = 80usize.saturating_sub(7 * (self.wave - 1)).max(14);
        self.noises.push(Noise::Cluck);
    }

    fn advance_eggs(&mut self) {
        let fall_speed = self.fall_speed();
        let basket_top = if self.basket_raised { RAISED_BASKET_TOP } else { LOWERED_BASKET_TOP };
        let mut falling = core::mem::take(&mut self.eggs);
        falling.retain_mut(|egg| {
            egg.bottom += fall_speed;
            let above_basket = (self.basket_center - LANE_CENTERS[egg.lane]).abs() < CATCH_HALF_WIDTH;
            let at_basket_height = (basket_top..basket_top + CATCH_DEPTH).contains(&egg.bottom);
            if above_basket && at_basket_height && !self.basket_is_full() {
                self.catch(egg.kind);
                return false;
            }
            if egg.bottom >= GROUND {
                self.smash(egg);
                return false;
            }
            true
        });
        self.eggs = falling;
    }

    fn catch(&mut self, kind: EggKind) {
        if kind == EggKind::Rotten {
            self.lives = self.lives.saturating_sub(1);
            self.noises.push(Noise::Broken);
            return;
        }
        self.score += kind.points() * if self.basket_raised { 2 } else { 1 };
        self.eggs_in_basket += 1;
        self.eggs_caught_in_wave += 1;
        if self.eggs_caught_in_wave == EGGS_PER_WAVE {
            self.eggs_caught_in_wave = 0;
            self.wave += 1;
        }
        self.noises.push(Noise::Caught);
    }

    fn smash(&mut self, egg: &Egg) {
        if egg.kind != EggKind::Rotten {
            self.lives = self.lives.saturating_sub(1);
        }
        self.splats.push(Splat { lane: egg.lane, kind: egg.kind, ticks_left: SPLAT_TICKS });
        self.noises.push(Noise::Broken);
    }

    fn random_below(&mut self, limit: usize) -> usize {
        self.random_state ^= self.random_state << 13;
        self.random_state ^= self.random_state >> 17;
        self.random_state ^= self.random_state << 5;
        (self.random_state >> 8) as usize % limit
    }
}
