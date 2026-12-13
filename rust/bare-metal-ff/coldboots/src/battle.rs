use alloc::vec::Vec;

use crate::geometry::Random;
use crate::{Mission, Point, TILE_SIZE, Terrain, TerrainMap, UNREACHABLE};

pub const VOLUNTEER_HEALTH: u32 = 3;
pub const CHARGE_RELOAD_TICKS: usize = 150;
pub const BLAST_TICKS: usize = 24;
const VOLUNTEER_SPEED: f32 = 1.5;
const ROBOT_SPEED: f32 = 1.1;
const WADING_SPEED_FACTOR: f32 = 0.45;
const VOLUNTEER_RELOAD_TICKS: usize = 16;
const WADING_RELOAD_TICKS: usize = 44;
const VOLUNTEER_RANGE: f32 = 270.0;
const ROBOT_HEALTH: u32 = 3;
const ROBOT_RANGE: f32 = 190.0;
const ROBOT_SIGHT: f32 = 330.0;
const ROBOT_RELOAD_TICKS: usize = 100;
const ROBOT_GRUDGE_TICKS: usize = 300;
const HIGH_GROUND_RANGE_FACTOR: f32 = 1.35;
const SQUAD_SHOT_SPEED: f32 = 8.0;
const ROBOT_SHOT_SPEED: f32 = 3.4;
const HIT_RADIUS: f32 = 13.0;
const PERSONAL_SPACE: f32 = 20.0;
const CHARGE_RANGE: f32 = 230.0;
const CHARGE_FLIGHT_TICKS: usize = 35;
const BLAST_RADIUS: f32 = 60.0;
const HUT_SPAWN_TICKS: usize = 360;
const ROBOTS_PER_HUT: usize = 4;

#[derive(Clone, Copy, Default)]
pub struct Orders {
    pub pointer: Point,
    pub march: bool,
    pub shoot: bool,
    pub throw_charge: bool,
}

pub struct Unit {
    pub position: Point,
    pub faces_left: bool,
    pub walking: bool,
    pub health: u32,
    pub ticks_since_hit: usize,
    pub(crate) reload_ticks: usize,
    roam_direction: Point,
}

impl Unit {
    fn new(position: Point, health: u32) -> Self {
        Self {
            position,
            faces_left: false,
            walking: false,
            health,
            ticks_since_hit: usize::MAX,
            reload_ticks: 0,
            roam_direction: Point::default(),
        }
    }

    pub fn alive(&self) -> bool {
        self.health > 0
    }

    fn move_to(&mut self, destination: Point) {
        let movement = destination - self.position;
        self.walking = movement.length() > 0.05;
        if movement.x.abs() > 0.1 {
            self.faces_left = movement.x < 0.0;
        }
        self.position = destination;
    }

    fn take_hit(&mut self) {
        self.health = self.health.saturating_sub(1);
        self.ticks_since_hit = 0;
    }
}

pub struct Volunteer {
    pub roster_index: usize,
    pub unit: Unit,
}

pub struct Hut {
    pub top_left_tile: usize,
    pub center: Point,
    pub doorway: Point,
    pub standing: bool,
    pub on_plateau: bool,
    ticks_until_spawn: usize,
}

pub struct Shot {
    pub position: Point,
    pub from_squad: bool,
    velocity: Point,
    remaining_distance: f32,
    fired_from_high: bool,
}

pub struct Charge {
    pub origin: Point,
    pub destination: Point,
    pub ticks_in_flight: usize,
}

impl Charge {
    pub fn flight_progress(&self) -> f32 {
        self.ticks_in_flight as f32 / CHARGE_FLIGHT_TICKS as f32
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Noise {
    SquadShot,
    RobotShot,
    Explosion,
}

pub struct Blast {
    pub center: Point,
    pub age_ticks: usize,
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Outcome {
    Undecided,
    Victory,
    Defeat,
}

pub struct Battle {
    pub map: TerrainMap,
    pub squad: Vec<Volunteer>,
    pub robots: Vec<Unit>,
    pub huts: Vec<Hut>,
    pub shots: Vec<Shot>,
    pub charges: Vec<Charge>,
    pub blasts: Vec<Blast>,
    pub noises: Vec<Noise>,
    pub march_target: Option<Point>,
    pub charge_reload_ticks: usize,
    pub tick: usize,
    march_distances: Vec<u32>,
    hunt_distances: Vec<u32>,
    random: Random,
}

impl Battle {
    pub fn new(mission: &Mission, roster_indices: &[usize], seed: u32) -> Self {
        let map = TerrainMap::parse(mission.map);
        let mut start = 0;
        let mut robots = Vec::new();
        let mut huts = Vec::new();
        for (tile, symbol) in mission.map.iter().flat_map(|row| row.bytes()).enumerate() {
            match symbol {
                b'S' => start = tile,
                b'r' | b'R' => robots.push(Unit::new(map.tile_center(tile), ROBOT_HEALTH)),
                b'H' | b'K' => huts.push(Hut {
                    top_left_tile: tile,
                    center: map.tile_center(tile) + Point::new(TILE_SIZE / 2.0, TILE_SIZE / 2.0),
                    doorway: map.tile_center(tile + map.columns * 2),
                    standing: true,
                    on_plateau: symbol == b'K',
                    ticks_until_spawn: HUT_SPAWN_TICKS,
                }),
                _ => {}
            }
        }
        let start_position = map.tile_center(start);
        let squad = roster_indices
            .iter()
            .enumerate()
            .map(|(place, roster_index)| {
                let offset = Point::new((place % 2) as f32 * 24.0 - 12.0, (place / 2) as f32 * 24.0 - 12.0);
                Volunteer {
                    roster_index: *roster_index,
                    unit: Unit::new(start_position + offset, VOLUNTEER_HEALTH),
                }
            })
            .collect();
        let hunt_distances = map.distances_from(start);
        Self {
            march_distances: hunt_distances.clone(),
            hunt_distances,
            map,
            squad,
            robots,
            huts,
            shots: Vec::new(),
            charges: Vec::new(),
            blasts: Vec::new(),
            noises: Vec::new(),
            march_target: None,
            charge_reload_ticks: 0,
            tick: 0,
            random: Random::new(seed),
        }
    }

    pub fn survivors(&self) -> impl Iterator<Item = &Volunteer> {
        self.squad.iter().filter(|volunteer| volunteer.unit.alive())
    }

    pub fn leader_position(&self) -> Option<Point> {
        self.survivors().next().map(|leader| leader.unit.position)
    }

    pub fn huts_standing(&self) -> usize {
        self.huts.iter().filter(|hut| hut.standing).count()
    }

    pub fn outcome(&self) -> Outcome {
        if self.survivors().next().is_none() {
            Outcome::Defeat
        } else if self.huts_standing() == 0 && self.robots.is_empty() {
            Outcome::Victory
        } else {
            Outcome::Undecided
        }
    }

    pub fn update(&mut self, orders: Orders) {
        self.tick += 1;
        self.noises.clear();
        self.charge_reload_ticks = self.charge_reload_ticks.saturating_sub(1);
        if orders.march {
            self.march_to(orders.pointer);
        }
        self.move_squad();
        if orders.shoot {
            self.fire_squad_weapons(orders.pointer);
        }
        if orders.throw_charge {
            self.throw_charge(orders.pointer);
        }
        self.spawn_robots();
        self.advance_robots();
        self.advance_shots();
        self.advance_charges();
        self.robots.retain(Unit::alive);
    }

    fn march_to(&mut self, destination: Point) {
        let Some(leader) = self.leader_position() else {
            return;
        };
        let reachable = self.map.distances_from(self.map.tile_at(leader));
        let wanted_tile = self.map.tile_at(destination);
        let (target_tile, target) = if reachable[wanted_tile] != UNREACHABLE {
            (wanted_tile, destination)
        } else {
            let nearest_tile = (0..reachable.len())
                .filter(|tile| reachable[*tile] != UNREACHABLE)
                .min_by(|first, second| {
                    let first_distance = self.map.tile_center(*first).distance_to(destination);
                    first_distance.total_cmp(&self.map.tile_center(*second).distance_to(destination))
                })
                .unwrap_or(wanted_tile);
            (nearest_tile, self.map.tile_center(nearest_tile))
        };
        self.march_distances = self.map.distances_from(target_tile);
        self.march_target = Some(target);
    }

    fn move_squad(&mut self) {
        for volunteer in &mut self.squad {
            let unit = &mut volunteer.unit;
            unit.reload_ticks = unit.reload_ticks.saturating_sub(1);
            unit.ticks_since_hit = unit.ticks_since_hit.saturating_add(1);
            unit.walking = false;
        }
        let mut arrived_before = 0;
        for index in 0..self.squad.len() {
            if !self.squad[index].unit.alive() {
                continue;
            }
            let position = self.squad[index].unit.position;
            let mut walked = position;
            if let Some(target) = self.march_target {
                let stopping_distance = 4.0 + arrived_before as f32 * 14.0;
                arrived_before += 1;
                if position.distance_to(target) > stopping_distance {
                    let speed = VOLUNTEER_SPEED * self.speed_factor(position);
                    walked = self.map.follow(position, target, &self.march_distances, speed);
                }
            }
            let crowding_gap = self.squad[..index]
                .iter()
                .filter(|other| other.unit.alive())
                .map(|other| walked - other.unit.position)
                .find(|gap| gap.length() < PERSONAL_SPACE);
            let spread_out = match crowding_gap {
                Some(gap) if gap.length() < 0.5 => self.map.step(walked, Point::new(0.7, 0.4)),
                Some(gap) => self.map.step(walked, gap.scaled_to(0.8)),
                None => walked,
            };
            let unit = &mut self.squad[index].unit;
            unit.move_to(walked);
            unit.position = spread_out;
        }
    }

    fn speed_factor(&self, position: Point) -> f32 {
        if self.map.terrain_at(position) == Terrain::Water { WADING_SPEED_FACTOR } else { 1.0 }
    }

    fn range_from(&self, position: Point, range: f32) -> f32 {
        if self.map.is_high(position) { range * HIGH_GROUND_RANGE_FACTOR } else { range }
    }

    fn fire_squad_weapons(&mut self, target: Point) {
        for index in 0..self.squad.len() {
            let unit = &self.squad[index].unit;
            if !unit.alive() || unit.reload_ticks > 0 {
                continue;
            }
            let position = unit.position;
            let wading = self.map.terrain_at(position) == Terrain::Water;
            let aim = target + Point::new(self.random.spread(7.0), self.random.spread(7.0));
            self.fire(position, aim, SQUAD_SHOT_SPEED, VOLUNTEER_RANGE, true);
            let unit = &mut self.squad[index].unit;
            unit.reload_ticks = if wading { WADING_RELOAD_TICKS } else { VOLUNTEER_RELOAD_TICKS };
            unit.faces_left = target.x < position.x;
        }
    }

    fn fire(&mut self, origin: Point, target: Point, speed: f32, range: f32, from_squad: bool) {
        self.noises.push(if from_squad { Noise::SquadShot } else { Noise::RobotShot });
        self.shots.push(Shot {
            position: origin,
            from_squad,
            velocity: (target - origin).scaled_to(speed),
            remaining_distance: self.range_from(origin, range),
            fired_from_high: self.map.is_high(origin),
        });
    }

    fn throw_charge(&mut self, target: Point) {
        let Some(origin) = self.leader_position() else {
            return;
        };
        if self.charge_reload_ticks > 0 {
            return;
        }
        let reach = self.range_from(origin, CHARGE_RANGE);
        let flight = target - origin;
        let destination = if flight.length() > reach { origin + flight.scaled_to(reach) } else { target };
        self.charges.push(Charge { origin, destination, ticks_in_flight: 0 });
        self.charge_reload_ticks = CHARGE_RELOAD_TICKS;
    }

    fn spawn_robots(&mut self) {
        let robot_limit = self.huts_standing() * ROBOTS_PER_HUT;
        for hut in self.huts.iter_mut().filter(|hut| hut.standing) {
            hut.ticks_until_spawn -= 1;
            if hut.ticks_until_spawn == 0 {
                hut.ticks_until_spawn = HUT_SPAWN_TICKS;
                if self.robots.len() < robot_limit {
                    self.robots.push(Unit::new(hut.doorway, ROBOT_HEALTH));
                }
            }
        }
    }

    fn advance_robots(&mut self) {
        let Some(leader) = self.leader_position() else {
            return;
        };
        if self.tick.is_multiple_of(20) {
            self.hunt_distances = self.map.distances_from(self.map.tile_at(leader));
        }
        let everyone_hunts = self.huts_standing() == 0;
        let mut robots = core::mem::take(&mut self.robots);
        for robot in &mut robots {
            robot.reload_ticks = robot.reload_ticks.saturating_sub(1);
            robot.ticks_since_hit = robot.ticks_since_hit.saturating_add(1);
            robot.walking = false;
            let position = robot.position;
            let nearest_volunteer = self
                .survivors()
                .map(|volunteer| volunteer.unit.position)
                .min_by(|first, second| first.distance_to(position).total_cmp(&second.distance_to(position)))
                .unwrap_or(leader);
            let distance = position.distance_to(nearest_volunteer);
            let in_range = distance < self.range_from(position, ROBOT_RANGE);
            if in_range && self.map.clear_shot(position, nearest_volunteer) {
                robot.faces_left = nearest_volunteer.x < position.x;
                if robot.reload_ticks == 0 {
                    let aim = nearest_volunteer + Point::new(self.random.spread(26.0), self.random.spread(26.0));
                    self.fire(position, aim, ROBOT_SHOT_SPEED, ROBOT_RANGE * 1.3, false);
                    let wading = self.map.terrain_at(position) == Terrain::Water;
                    robot.reload_ticks = if wading { ROBOT_RELOAD_TICKS * 2 } else { ROBOT_RELOAD_TICKS };
                }
                continue;
            }
            let speed = ROBOT_SPEED * self.speed_factor(position);
            if everyone_hunts || distance < ROBOT_SIGHT || robot.ticks_since_hit < ROBOT_GRUDGE_TICKS {
                robot.move_to(self.map.follow(position, leader, &self.hunt_distances, speed));
            } else {
                if self.random.unit() < 0.01 {
                    let direction = Point::new(self.random.spread(1.0), self.random.spread(1.0));
                    let rests = self.random.unit() < 0.4;
                    robot.roam_direction = if rests { Point::default() } else { direction.scaled_to(0.5) };
                }
                robot.move_to(self.map.step(position, robot.roam_direction));
            }
        }
        self.robots = robots;
    }

    fn advance_shots(&mut self) {
        let mut shots = core::mem::take(&mut self.shots);
        shots.retain_mut(|shot| {
            let stride = shot.velocity.length();
            shot.position = shot.position + shot.velocity;
            shot.remaining_distance -= stride;
            if stride == 0.0
                || shot.remaining_distance <= 0.0
                || self.map.stops_shot(shot.position, shot.fired_from_high)
            {
                return false;
            }
            let position = shot.position;
            let is_struck = |unit: &Unit| unit.alive() && unit.position.distance_to(position) < HIT_RADIUS;
            let struck = if shot.from_squad {
                self.robots.iter_mut().find(|robot| is_struck(robot))
            } else {
                self.squad.iter_mut().map(|volunteer| &mut volunteer.unit).find(|unit| is_struck(unit))
            };
            match struck {
                Some(unit) => {
                    unit.take_hit();
                    false
                }
                None => true,
            }
        });
        self.shots = shots;
    }

    fn advance_charges(&mut self) {
        for blast in &mut self.blasts {
            blast.age_ticks += 1;
        }
        self.blasts.retain(|blast| blast.age_ticks < BLAST_TICKS);
        let mut landed = Vec::new();
        self.charges.retain_mut(|charge| {
            charge.ticks_in_flight += 1;
            let still_flying = charge.ticks_in_flight < CHARGE_FLIGHT_TICKS;
            if !still_flying {
                landed.push(charge.destination);
            }
            still_flying
        });
        for center in landed {
            self.explode(center);
        }
    }

    fn explode(&mut self, center: Point) {
        self.noises.push(Noise::Explosion);
        self.blasts.push(Blast { center, age_ticks: 0 });
        for robot in &mut self.robots {
            if robot.position.distance_to(center) < BLAST_RADIUS {
                robot.health = 0;
            }
        }
        for hut in &mut self.huts {
            if hut.standing && hut.center.distance_to(center) < BLAST_RADIUS {
                hut.standing = false;
                self.blasts.push(Blast { center: hut.center, age_ticks: 0 });
                let foundation = if hut.on_plateau { Terrain::Plateau } else { Terrain::Ground };
                for tile in [0, 1, self.map.columns, self.map.columns + 1] {
                    self.map.tiles[hut.top_left_tile + tile] = foundation;
                }
            }
        }
    }
}
