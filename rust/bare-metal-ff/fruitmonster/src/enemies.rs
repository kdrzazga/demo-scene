use core::ops::RangeInclusive;

use crate::UNITS_PER_STEP;
use crate::monster::{MONSTER_HEIGHT, Monster};

const TOUCH_WIDTH: i32 = 8;
const TOUCH_ABOVE: i32 = 11;
const SWAY: [i32; 16] = [0, 1, 2, 3, 3, 3, 2, 1, 0, -1, -2, -3, -3, -3, -2, -1];
const TICKS_PER_SWAY_STEP: usize = 4;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum EnemyKind {
    Beetle,
    Bee,
    Rat,
    Snake,
    Mummy,
    Pharaoh,
    Penguin,
    Owl,
    Saucer,
    Alien,
    Satellite,
}

impl EnemyKind {
    pub fn flies(self) -> bool {
        matches!(self, EnemyKind::Bee | EnemyKind::Pharaoh | EnemyKind::Owl | EnemyKind::Saucer)
    }

    fn touch_below(self) -> i32 {
        match self {
            EnemyKind::Beetle | EnemyKind::Rat => 9,
            EnemyKind::Alien => 12,
            EnemyKind::Saucer | EnemyKind::Satellite => 13,
            EnemyKind::Bee | EnemyKind::Snake | EnemyKind::Penguin | EnemyKind::Owl => 14,
            EnemyKind::Mummy => 16,
            EnemyKind::Pharaoh => 17,
        }
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Track {
    Row(i32),
    Column(i32),
}

pub struct EnemyPlan {
    pub kind: EnemyKind,
    pub track: Track,
    pub start: i32,
    pub patrol: RangeInclusive<i32>,
    pub speed: i32,
}

impl EnemyPlan {
    pub const fn on_row(kind: EnemyKind, row: i32, start: i32, patrol: RangeInclusive<i32>, speed: i32) -> Self {
        Self { kind, track: Track::Row(row), start, patrol, speed }
    }

    pub const fn on_column(kind: EnemyKind, x: i32, start: i32, patrol: RangeInclusive<i32>, speed: i32) -> Self {
        let sprite_screen_top = 50;
        let patrol = *patrol.start() - sprite_screen_top..=*patrol.end() - sprite_screen_top;
        Self { kind, track: Track::Column(x), start: start - sprite_screen_top, patrol, speed }
    }
}

pub struct Enemy {
    pub kind: EnemyKind,
    pub x_units: i32,
    pub top_units: i32,
    pub goes_back: bool,
    track: Track,
    position_units: i32,
    first_units: i32,
    last_units: i32,
    speed: i32,
}

impl Enemy {
    pub fn new(plan: &EnemyPlan) -> Self {
        let mut enemy = Self {
            kind: plan.kind,
            x_units: 0,
            top_units: 0,
            goes_back: false,
            track: plan.track,
            position_units: plan.start * UNITS_PER_STEP,
            first_units: plan.patrol.start() * UNITS_PER_STEP,
            last_units: plan.patrol.end() * UNITS_PER_STEP,
            speed: plan.speed,
        };
        enemy.locate(0);
        enemy
    }

    pub fn advance(&mut self, tick: usize) {
        if self.goes_back {
            self.position_units -= self.speed;
            if self.position_units <= self.first_units {
                self.position_units = self.first_units;
                self.goes_back = false;
            }
        } else {
            self.position_units += self.speed;
            if self.position_units >= self.last_units {
                self.position_units = self.last_units;
                self.goes_back = true;
            }
        }
        self.locate(tick);
    }

    pub fn touches(&self, monster: &Monster) -> bool {
        let across = (self.x_units - monster.x_units).div_euclid(UNITS_PER_STEP);
        let below = self.top_units.div_euclid(UNITS_PER_STEP) - monster.top_line();
        across.abs() < TOUCH_WIDTH && below < self.kind.touch_below() && below > -TOUCH_ABOVE
    }

    fn locate(&mut self, tick: usize) {
        match self.track {
            Track::Row(row) => {
                let sway = if self.kind.flies() { SWAY[tick / TICKS_PER_SWAY_STEP % SWAY.len()] } else { 0 };
                self.x_units = self.position_units;
                self.top_units = (row * 8 - MONSTER_HEIGHT + sway) * UNITS_PER_STEP;
            }
            Track::Column(x) => {
                self.x_units = x * UNITS_PER_STEP;
                self.top_units = self.position_units;
            }
        }
    }
}
