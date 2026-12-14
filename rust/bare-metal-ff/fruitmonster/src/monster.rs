use crate::levels::Level;
use crate::{Controls, Fruit, UNITS_PER_STEP};

pub const MONSTER_HEIGHT: i32 = 21;
pub const PROTECTED_TICKS: usize = 100;

const CELL_PIXELS: i32 = 8;
const CELL_STEPS: i32 = 4;
const GROUND_ROW: i32 = 23;
const START_X: i32 = 4;
const RIGHTMOST_X: i32 = 148;
const WALK_SPEED: i32 = 0xC0;
const JUMP_VELOCITY: i32 = -0x400;
const SHORT_JUMP_VELOCITY: i32 = -0x200;
const FASTEST_FALL: i32 = 0x400;
const JUMP_BUFFER_TICKS: usize = 5;
const EATING_TICKS: usize = 10;
const PIT_DEPTH: i32 = 10;
const FOOT_OFFSETS: [i32; 3] = [3, 6, 8];
const BODY_COLUMNS: [i32; 3] = [2, 6, 9];
const BODY_LINES: [i32; 3] = [4, 11, 18];

#[derive(Clone, PartialEq, Debug)]
pub struct Monster {
    pub x_units: i32,
    pub feet_units: i32,
    pub velocity: i32,
    pub is_on_ground: bool,
    pub faces_left: bool,
    pub ticks_walking: usize,
    pub ticks_eating: usize,
    pub ticks_protected: usize,
    ticks_until_jump_is_forgotten: usize,
}

impl Monster {
    pub fn at_start() -> Self {
        Self {
            x_units: START_X * UNITS_PER_STEP,
            feet_units: GROUND_ROW * CELL_PIXELS * UNITS_PER_STEP,
            velocity: 0,
            is_on_ground: true,
            faces_left: false,
            ticks_walking: 0,
            ticks_eating: 0,
            ticks_protected: PROTECTED_TICKS,
            ticks_until_jump_is_forgotten: 0,
        }
    }

    pub fn x(&self) -> i32 {
        self.x_units.div_euclid(UNITS_PER_STEP)
    }

    pub fn feet_line(&self) -> i32 {
        self.feet_units.div_euclid(UNITS_PER_STEP)
    }

    pub fn top_line(&self) -> i32 {
        self.feet_line() - MONSTER_HEIGHT
    }

    pub fn is_protected(&self) -> bool {
        self.ticks_protected > 0
    }

    pub fn has_fallen_into_pit(&self) -> bool {
        self.feet_line() >= GROUND_ROW * CELL_PIXELS + PIT_DEPTH
    }

    pub fn start_eating(&mut self) {
        self.ticks_eating = EATING_TICKS;
    }

    pub fn reaches(&self, fruit: &Fruit) -> bool {
        let covers = |start: usize, cell: i32| (start as i32..start as i32 + 2).contains(&cell);
        BODY_LINES.iter().any(|line| covers(fruit.row, (self.top_line() + line).div_euclid(CELL_PIXELS)))
            && BODY_COLUMNS.iter().any(|offset| covers(fruit.column, (self.x() + offset) / CELL_STEPS))
    }

    pub fn advance(&mut self, level: &Level, controls: Controls, previous: Controls) -> bool {
        self.ticks_eating = self.ticks_eating.saturating_sub(1);
        self.walk(controls);
        let has_jumped = self.jump(controls.jump, controls.jump && !previous.jump);
        if controls.drop && !previous.drop && self.is_on_ground && self.feet_line() < GROUND_ROW * CELL_PIXELS {
            self.feet_units += UNITS_PER_STEP;
        }
        self.fall(level);
        has_jumped
    }

    fn walk(&mut self, controls: Controls) {
        let step = match (controls.left, controls.right) {
            (true, false) => -WALK_SPEED,
            (false, true) => WALK_SPEED,
            _ => {
                self.ticks_walking = 0;
                return;
            }
        };
        self.faces_left = step < 0;
        self.ticks_walking += 1;
        self.x_units = (self.x_units + step).clamp(0, RIGHTMOST_X * UNITS_PER_STEP);
    }

    fn jump(&mut self, jump_is_held: bool, jump_is_new: bool) -> bool {
        if jump_is_new {
            self.ticks_until_jump_is_forgotten = JUMP_BUFFER_TICKS;
        }
        if self.ticks_until_jump_is_forgotten > 0 {
            self.ticks_until_jump_is_forgotten -= 1;
            if self.is_on_ground {
                self.ticks_until_jump_is_forgotten = 0;
                self.is_on_ground = false;
                self.velocity = JUMP_VELOCITY;
                return true;
            }
        }
        if !jump_is_held {
            self.velocity = self.velocity.max(SHORT_JUMP_VELOCITY);
        }
        false
    }

    fn fall(&mut self, level: &Level) {
        let previous_feet_line = self.feet_line();
        self.velocity = (self.velocity + level.gravity).min(FASTEST_FALL);
        self.feet_units += self.velocity;
        self.is_on_ground = false;
        if self.velocity < 0 {
            return;
        }
        let surface_row = self.feet_line().div_euclid(CELL_PIXELS);
        let surface_line = surface_row * CELL_PIXELS;
        if surface_line < previous_feet_line || !(0..=GROUND_ROW).contains(&surface_row) {
            return;
        }
        let has_support = FOOT_OFFSETS
            .iter()
            .any(|offset| level.symbol_at(((self.x() + offset) / CELL_STEPS) as usize, surface_row as usize) == b'=');
        if has_support {
            self.feet_units = surface_line * UNITS_PER_STEP;
            self.velocity = 0;
            self.is_on_ground = true;
        }
    }
}
