use alloc::vec;
use alloc::vec::Vec;

use crate::{Blackout, COLUMNS, Cable, Direction, Phase, ROWS, TICKS_PER_SECOND, Tile, Voltage, far_tunnel_mouth, neighbour, neighbours};

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Species {
    Rat,
    Spider,
    Bat,
}

impl Species {
    pub fn ticks_per_step(self) -> usize {
        match self {
            Species::Rat => 22,
            Species::Spider => 32,
            Species::Bat => 9,
        }
    }
}

pub const GNAWING_TICKS: usize = 3 * TICKS_PER_SECOND;
pub const PROTECTION_TICKS: usize = 3 * TICKS_PER_SECOND;
const RAT_SATED_TICKS: usize = 10 * TICKS_PER_SECOND;
const RAT_SCARED_TICKS: usize = 15 * TICKS_PER_SECOND;
const ELECTROCUTED_TICKS: usize = 30 * TICKS_PER_SECOND;
const ELECTROCUTION_VISIBLE_TICKS: usize = 45;
const BAT_CALM_TICKS: usize = 2 * TICKS_PER_SECOND;
const BAT_PUSH_CELLS: usize = 3;
const SPIDER_SIGHT_STEPS: usize = 5;
const MINIMUM_SPAWN_DISTANCE: usize = 8;

pub struct Creature {
    pub species: Species,
    pub cell: usize,
    pub previous_cell: usize,
    pub direction: Direction,
    pub ticks_in_step: usize,
    pub ticks_gnawing: usize,
    pub ticks_absent: usize,
    ticks_sated: usize,
    ticks_calm: usize,
}

impl Creature {
    pub fn at(species: Species, cell: usize) -> Self {
        Self {
            species,
            cell,
            previous_cell: cell,
            direction: Direction::Right,
            ticks_in_step: 0,
            ticks_gnawing: 0,
            ticks_absent: 0,
            ticks_sated: 0,
            ticks_calm: 0,
        }
    }

    pub fn occupied_cell(&self) -> usize {
        if self.ticks_in_step * 2 < self.species.ticks_per_step() { self.previous_cell } else { self.cell }
    }

    pub fn is_being_electrocuted(&self) -> bool {
        self.ticks_absent > ELECTROCUTED_TICKS - ELECTROCUTION_VISIBLE_TICKS
    }

    fn move_to(&mut self, destination: usize) {
        let directions = [Direction::Up, Direction::Down, Direction::Left, Direction::Right];
        match directions.into_iter().find(|direction| neighbour(self.cell, *direction) == Some(destination)) {
            Some(direction) => {
                self.direction = direction;
                self.previous_cell = self.cell;
            }
            None => self.previous_cell = destination,
        }
        self.cell = destination;
        self.ticks_in_step = 0;
    }
}

impl Blackout {
    pub(crate) fn release_creatures(&mut self) {
        let level = self.level();
        let population = [(Species::Rat, level.rats), (Species::Spider, level.spiders), (Species::Bat, level.bats)];
        self.creatures.clear();
        for (species, count) in population {
            for _ in 0..count {
                let mut creature = Creature::at(species, 0);
                self.place_creature(&mut creature);
                self.creatures.push(creature);
            }
        }
    }

    pub(crate) fn advance_creatures(&mut self) {
        let mut creatures = core::mem::take(&mut self.creatures);
        for creature in &mut creatures {
            self.advance_creature(creature);
            self.meet_creature(creature);
        }
        self.creatures = creatures;
    }

    pub(crate) fn meet_creatures(&mut self) {
        let mut creatures = core::mem::take(&mut self.creatures);
        for creature in &mut creatures {
            self.meet_creature(creature);
        }
        self.creatures = creatures;
    }

    fn place_creature(&mut self, creature: &mut Creature) {
        if creature.species == Species::Bat {
            let row = self.random_below(ROWS);
            let flies_right = self.random_below(2) == 0;
            creature.direction = if flies_right { Direction::Right } else { Direction::Left };
            creature.cell = row * COLUMNS + if flies_right { 0 } else { COLUMNS - 1 };
        } else {
            let distant_streets: Vec<usize> = (0..self.tiles.len())
                .filter(|cell| {
                    let row_distance = (cell / COLUMNS).abs_diff(self.worker / COLUMNS);
                    let column_distance = (cell % COLUMNS).abs_diff(self.worker % COLUMNS);
                    self.tiles[*cell] == Tile::Street
                        && !self.is_live_cable(*cell)
                        && row_distance + column_distance >= MINIMUM_SPAWN_DISTANCE
                })
                .collect();
            if distant_streets.is_empty() {
                creature.ticks_absent = TICKS_PER_SECOND;
                return;
            }
            creature.cell = distant_streets[self.random_below(distant_streets.len())];
        }
        creature.previous_cell = creature.cell;
        creature.ticks_in_step = 0;
        creature.ticks_gnawing = 0;
        creature.ticks_sated = 0;
    }

    fn advance_creature(&mut self, creature: &mut Creature) {
        if creature.ticks_absent > 0 {
            creature.ticks_absent -= 1;
            if creature.ticks_absent == 0 {
                self.place_creature(creature);
            }
            return;
        }
        creature.ticks_sated = creature.ticks_sated.saturating_sub(1);
        creature.ticks_calm = creature.ticks_calm.saturating_sub(1);
        creature.ticks_in_step += 1;
        if creature.ticks_in_step < creature.species.ticks_per_step() {
            return;
        }
        match creature.species {
            Species::Rat if creature.ticks_sated == 0 && self.is_edible(creature.cell) => self.gnaw(creature),
            Species::Rat => {
                creature.ticks_gnawing = 0;
                let scent = if creature.ticks_sated == 0 {
                    self.first_step_towards(creature, usize::MAX, |cell| self.is_edible(cell))
                } else {
                    None
                };
                self.step_or_wander(creature, scent);
            }
            Species::Spider => {
                let prey = self.first_step_towards(creature, SPIDER_SIGHT_STEPS, |cell| cell == self.worker);
                self.step_or_wander(creature, prey);
            }
            Species::Bat => match neighbour(creature.cell, creature.direction) {
                Some(destination) => creature.move_to(destination),
                None => self.place_creature(creature),
            },
        }
    }

    fn is_live_cable(&self, cell: usize) -> bool {
        self.cables[cell] == Cable::Intact
            && matches!(self.network.voltages[cell], Voltage::Feeder | Voltage::Supplied)
    }

    fn electrocute(&self, creature: &mut Creature) {
        creature.cell = creature.occupied_cell();
        creature.previous_cell = creature.cell;
        creature.ticks_gnawing = 0;
        creature.ticks_absent = ELECTROCUTED_TICKS;
    }

    fn is_edible(&self, cell: usize) -> bool {
        self.cables[cell] == Cable::Intact && self.tiles[cell] == Tile::Street
    }

    fn gnaw(&mut self, rat: &mut Creature) {
        rat.ticks_gnawing += 1;
        if rat.ticks_gnawing >= GNAWING_TICKS {
            rat.ticks_gnawing = 0;
            rat.ticks_sated = RAT_SATED_TICKS;
            self.cables[rat.cell] = Cable::Burnt;
            self.refresh_network();
        }
    }

    fn exits_for(&self, species: Species, cell: usize) -> Vec<usize> {
        let tunnel = if species == Species::Rat { far_tunnel_mouth(&self.tiles, cell) } else { None };
        neighbours(cell)
            .chain(tunnel)
            .filter(|next| {
                let tile = self.tiles[*next];
                tile.walkable() && (species == Species::Rat || tile != Tile::Substation)
            })
            .collect()
    }

    fn first_step_towards(
        &self,
        creature: &Creature,
        maximum_steps: usize,
        is_goal: impl Fn(usize) -> bool,
    ) -> Option<usize> {
        let mut visited = vec![false; self.tiles.len()];
        visited[creature.cell] = true;
        let mut reached: Vec<(usize, usize, usize)> = vec![(creature.cell, creature.cell, 0)];
        let mut next_index = 0;
        while next_index < reached.len() {
            let (cell, first_step, steps) = reached[next_index];
            next_index += 1;
            if steps > 0 && is_goal(cell) {
                return Some(first_step);
            }
            if steps == maximum_steps {
                continue;
            }
            for exit in self.exits_for(creature.species, cell) {
                if !visited[exit] {
                    visited[exit] = true;
                    reached.push((exit, if steps == 0 { exit } else { first_step }, steps + 1));
                }
            }
        }
        None
    }

    fn step_or_wander(&mut self, creature: &mut Creature, chosen: Option<usize>) {
        let destination = chosen.or_else(|| {
            let exits = self.exits_for(creature.species, creature.cell);
            let onward: Vec<usize> = exits.iter().copied().filter(|exit| *exit != creature.previous_cell).collect();
            let options = if onward.is_empty() { exits } else { onward };
            if options.is_empty() { None } else { Some(options[self.random_below(options.len())]) }
        });
        if let Some(destination) = destination {
            creature.move_to(destination);
        }
    }

    fn meet_creature(&mut self, creature: &mut Creature) {
        if creature.ticks_absent == 0
            && creature.species != Species::Bat
            && self.is_live_cable(creature.occupied_cell())
        {
            self.electrocute(creature);
            return;
        }
        let worker_met = creature.ticks_absent == 0 && creature.occupied_cell() == self.worker;
        if !worker_met || self.phase != Phase::Working {
            return;
        }
        match creature.species {
            Species::Rat => {
                creature.ticks_gnawing = 0;
                creature.ticks_absent = RAT_SCARED_TICKS;
            }
            Species::Spider if self.protection_ticks == 0 => self.lose_life(),
            Species::Bat if creature.ticks_calm == 0 && self.worker != self.substation() => {
                creature.ticks_calm = BAT_CALM_TICKS;
                self.push_worker(creature.direction);
            }
            _ => {}
        }
    }

    fn lose_life(&mut self) {
        self.lives -= 1;
        self.reel_engaged = false;
        self.protection_ticks = PROTECTION_TICKS;
        self.worker = self.substation();
        if self.lives == 0 {
            self.phase = Phase::Perished;
        }
    }

    fn push_worker(&mut self, flight_direction: Direction) {
        let walkable_neighbour = |cell: usize, direction: Direction| {
            neighbour(cell, direction).filter(|destination| self.tiles[*destination].walkable())
        };
        let push_direction = [flight_direction, Direction::Down, Direction::Up]
            .into_iter()
            .find(|direction| walkable_neighbour(self.worker, *direction).is_some());
        let Some(push_direction) = push_direction else {
            return;
        };
        let mut landing_cell = self.worker;
        for _ in 0..BAT_PUSH_CELLS {
            landing_cell = walkable_neighbour(landing_cell, push_direction).unwrap_or(landing_cell);
        }
        self.worker = landing_cell;
    }
}
