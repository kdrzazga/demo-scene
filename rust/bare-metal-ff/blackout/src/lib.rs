#![cfg_attr(not(test), no_std)]

extern crate alloc;

mod creatures;
mod levels;
mod network;
#[cfg(test)]
mod tests;

use alloc::vec;
use alloc::vec::Vec;

pub use creatures::{Creature, GNAWING_TICKS, Species};
pub use levels::{LEVELS, Level};
pub use network::{Network, Voltage};

pub const COLUMNS: usize = 25;
pub const ROWS: usize = 13;
pub const TICKS_PER_SECOND: usize = 60;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Customer {
    Home,
    Office,
    Gym,
}

impl Customer {
    pub fn load(self) -> usize {
        match self {
            Customer::Home => 1,
            Customer::Office => 2,
            Customer::Gym => 3,
        }
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Tile {
    Street,
    Building,
    Park,
    Water,
    Substation,
    Transformer { capacity: usize },
    Customer(Customer),
    Tunnel(u8),
}

impl Tile {
    fn from_symbol(symbol: u8) -> Self {
        match symbol {
            b'.' => Tile::Street,
            b'p' => Tile::Park,
            b'~' => Tile::Water,
            b'S' => Tile::Substation,
            b't' => Tile::Transformer { capacity: 3 },
            b'T' => Tile::Transformer { capacity: 6 },
            b'h' => Tile::Customer(Customer::Home),
            b'o' => Tile::Customer(Customer::Office),
            b'g' => Tile::Customer(Customer::Gym),
            b'1'..=b'9' => Tile::Tunnel(symbol - b'0'),
            _ => Tile::Building,
        }
    }

    fn walkable(self) -> bool {
        self.carries_cable() || matches!(self, Tile::Substation | Tile::Transformer { .. })
    }

    fn carries_cable(self) -> bool {
        matches!(self, Tile::Street | Tile::Tunnel(_))
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Cable {
    Absent,
    Intact,
    Burnt,
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Phase {
    Briefing,
    Working,
    LevelWon,
    Dawn,
    Perished,
    Finished,
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Direction {
    Up,
    Down,
    Left,
    Right,
}

pub struct Blackout {
    pub level_index: usize,
    pub phase: Phase,
    pub tiles: Vec<Tile>,
    pub cables: Vec<Cable>,
    pub network: Network,
    pub worker: usize,
    pub worker_direction: Direction,
    pub steps_walked: usize,
    pub reel_engaged: bool,
    pub cable_left: usize,
    pub ticks_until_dawn: usize,
    pub ticks_held: usize,
    pub strike_target: Option<usize>,
    pub ticks_since_strike: usize,
    pub creatures: Vec<Creature>,
    pub lives: usize,
    pub protection_ticks: usize,
    ticks_until_strike: usize,
    strike_warning_ticks: usize,
    random_state: u32,
}

impl Blackout {
    pub fn new(seed: u32) -> Self {
        let mut game = Self {
            level_index: 0,
            phase: Phase::Briefing,
            tiles: Vec::new(),
            cables: Vec::new(),
            network: Network::default(),
            worker: 0,
            worker_direction: Direction::Right,
            steps_walked: 0,
            reel_engaged: false,
            cable_left: 0,
            ticks_until_dawn: 0,
            ticks_held: 0,
            strike_target: None,
            ticks_since_strike: usize::MAX,
            creatures: Vec::new(),
            lives: 0,
            protection_ticks: 0,
            ticks_until_strike: 0,
            strike_warning_ticks: 4 * TICKS_PER_SECOND,
            random_state: seed.max(1),
        };
        game.start_level(0);
        game
    }

    pub fn level(&self) -> &'static Level {
        &LEVELS[self.level_index]
    }

    pub fn start_level(&mut self, level_index: usize) {
        self.level_index = level_index;
        let level = self.level();
        self.phase = Phase::Briefing;
        self.tiles = level.map.iter().flat_map(|row| row.bytes().map(Tile::from_symbol)).collect();
        self.cables = vec![Cable::Absent; self.tiles.len()];
        self.worker = self.substation();
        self.lives = 3;
        self.protection_ticks = 0;
        self.worker_direction = Direction::Right;
        self.steps_walked = 0;
        self.reel_engaged = false;
        self.cable_left = level.cable_length;
        self.ticks_until_dawn = level.seconds_until_dawn * TICKS_PER_SECOND;
        self.ticks_held = 0;
        self.strike_target = None;
        self.ticks_since_strike = usize::MAX;
        self.ticks_until_strike = level.seconds_between_strikes * TICKS_PER_SECOND;
        self.refresh_network();
        self.release_creatures();
    }

    fn substation(&self) -> usize {
        self.tiles.iter().position(|tile| *tile == Tile::Substation).unwrap_or(0)
    }

    pub fn confirm(&mut self) {
        match self.phase {
            Phase::Briefing => self.phase = Phase::Working,
            Phase::Working => self.use_tunnel(),
            Phase::LevelWon => self.start_level(self.level_index + 1),
            Phase::Dawn | Phase::Perished => self.start_level(self.level_index),
            Phase::Finished => self.start_level(0),
        }
    }

    pub fn walk(&mut self, direction: Direction) {
        if self.phase != Phase::Working {
            return;
        }
        self.worker_direction = direction;
        if let Some(destination) = neighbour(self.worker, direction)
            && self.tiles[destination].walkable()
        {
            self.worker = destination;
            self.steps_walked += 1;
            self.lay_cable_if_reeling();
            self.meet_creatures();
        }
    }

    pub fn toggle_reel(&mut self) {
        if self.phase == Phase::Working {
            self.reel_engaged = !self.reel_engaged;
            self.lay_cable_if_reeling();
        }
    }

    pub fn pick_up_cable(&mut self) {
        if self.phase == Phase::Working && self.cables[self.worker] != Cable::Absent {
            self.cables[self.worker] = Cable::Absent;
            self.cable_left += 1;
            self.reel_engaged = false;
            self.refresh_network();
        }
    }

    pub fn update(&mut self) {
        if self.phase != Phase::Working {
            return;
        }
        self.ticks_since_strike = self.ticks_since_strike.saturating_add(1);
        self.protection_ticks = self.protection_ticks.saturating_sub(1);
        self.advance_storm();
        self.advance_creatures();
        if self.phase != Phase::Working {
            return;
        }
        if self.network.all_customers_lit() {
            self.ticks_held += 1;
        } else if self.ticks_until_dawn.is_multiple_of(2) {
            self.ticks_held = self.ticks_held.saturating_sub(1);
        }
        self.ticks_until_dawn = self.ticks_until_dawn.saturating_sub(1);
        if self.ticks_held >= self.level().seconds_to_hold * TICKS_PER_SECOND {
            let last_level = self.level_index + 1 == LEVELS.len();
            self.phase = if last_level { Phase::Finished } else { Phase::LevelWon };
        } else if self.ticks_until_dawn == 0 {
            self.phase = Phase::Dawn;
        }
    }

    fn use_tunnel(&mut self) {
        if let Some(far_mouth) = far_tunnel_mouth(&self.tiles, self.worker) {
            self.worker = far_mouth;
            self.lay_cable_if_reeling();
            self.meet_creatures();
        }
    }

    fn lay_cable_if_reeling(&mut self) {
        if !self.reel_engaged || !self.tiles[self.worker].carries_cable() {
            return;
        }
        match self.cables[self.worker] {
            Cable::Intact => return,
            Cable::Burnt => {}
            Cable::Absent if self.cable_left == 0 => return,
            Cable::Absent => self.cable_left -= 1,
        }
        self.cables[self.worker] = Cable::Intact;
        self.refresh_network();
    }

    fn refresh_network(&mut self) {
        self.network = Network::analyse(&self.tiles, &self.cables);
    }

    fn advance_storm(&mut self) {
        let strike_interval = self.level().seconds_between_strikes * TICKS_PER_SECOND;
        if strike_interval == 0 {
            return;
        }
        self.ticks_until_strike -= 1;
        if self.ticks_until_strike == self.strike_warning_ticks {
            self.strike_target = self.choose_strike_target();
        }
        if self.ticks_until_strike == 0 {
            self.ticks_until_strike = strike_interval;
            if let Some(target) = self.strike_target.take() {
                self.ticks_since_strike = 0;
                if self.cables[target] == Cable::Intact {
                    self.cables[target] = Cable::Burnt;
                    self.refresh_network();
                }
            }
        }
    }

    fn choose_strike_target(&mut self) -> Option<usize> {
        let exposed: Vec<usize> = (0..self.tiles.len())
            .filter(|cell| self.cables[*cell] == Cable::Intact && self.tiles[*cell] == Tile::Street)
            .collect();
        if exposed.is_empty() {
            return None;
        }
        Some(exposed[self.random_below(exposed.len())])
    }

    fn random_below(&mut self, limit: usize) -> usize {
        self.random_state ^= self.random_state << 13;
        self.random_state ^= self.random_state >> 17;
        self.random_state ^= self.random_state << 5;
        (self.random_state >> 8) as usize % limit
    }
}

pub fn neighbour(cell: usize, direction: Direction) -> Option<usize> {
    let (row, column) = (cell / COLUMNS, cell % COLUMNS);
    match direction {
        Direction::Up if row > 0 => Some(cell - COLUMNS),
        Direction::Down if row + 1 < ROWS => Some(cell + COLUMNS),
        Direction::Left if column > 0 => Some(cell - 1),
        Direction::Right if column + 1 < COLUMNS => Some(cell + 1),
        _ => None,
    }
}

pub fn neighbours(cell: usize) -> impl Iterator<Item = usize> {
    [Direction::Up, Direction::Down, Direction::Left, Direction::Right]
        .into_iter()
        .filter_map(move |direction| neighbour(cell, direction))
}

pub fn far_tunnel_mouth(tiles: &[Tile], cell: usize) -> Option<usize> {
    if !matches!(tiles[cell], Tile::Tunnel(_)) {
        return None;
    }
    (0..tiles.len()).find(|other| *other != cell && tiles[*other] == tiles[cell])
}
