#![cfg_attr(not(test), no_std)]

extern crate alloc;

mod battle;
mod geometry;
mod missions;
mod terrain;
#[cfg(test)]
mod tests;

use alloc::vec::Vec;

pub use battle::{
    BLAST_TICKS, Battle, Blast, CHARGE_RELOAD_TICKS, Charge, Hut, Noise, Orders, Outcome, Shot, Unit, VOLUNTEER_HEALTH,
    Volunteer,
};
pub use geometry::Point;
pub use missions::{Climate, MISSIONS, Mission};
pub use terrain::{TILE_SIZE, Terrain, TerrainMap, UNREACHABLE};

pub const TICKS_PER_SECOND: usize = 60;
pub const SQUAD_SIZE: usize = 4;
const FIRST_VOLUNTEERS: usize = 12;
const VOLUNTEERS_AFTER_VICTORY: usize = 3;
const VOLUNTEER_NAMES: [&str; 18] = [
    "Zbychu", "Rychu", "Michu", "Jachu", "Zdzichu", "Krzychu", "Czechu", "Wiechu", "Lechu", "Olek", "Bolek", "Tolek",
    "Rolek", "Tymek", "Szymek", "Lolek", "Jaro", "Maro",
];

pub struct Recruit {
    pub name: &'static str,
    pub missions_survived: usize,
    pub selected: bool,
    pub fallen: bool,
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Stage {
    Camp,
    Battle,
    MissionWon,
    MissionLost,
    CampaignWon,
    CampaignLost,
}

pub struct Campaign {
    pub stage: Stage,
    pub mission_index: usize,
    pub roster: Vec<Recruit>,
    pub battle: Option<Battle>,
    seed: u32,
}

impl Campaign {
    pub fn new(seed: u32) -> Self {
        let mut campaign =
            Self { stage: Stage::Camp, mission_index: 0, roster: Vec::new(), battle: None, seed: seed.max(1) };
        campaign.welcome_volunteers(FIRST_VOLUNTEERS);
        campaign.fill_squad();
        campaign
    }

    pub fn mission(&self) -> &'static Mission {
        &MISSIONS[self.mission_index]
    }

    pub fn selected_count(&self) -> usize {
        self.roster.iter().filter(|recruit| recruit.selected).count()
    }

    pub fn toggle_recruit(&mut self, roster_index: usize) {
        if self.stage != Stage::Camp {
            return;
        }
        let squad_is_full = self.selected_count() >= SQUAD_SIZE;
        if let Some(recruit) = self.roster.get_mut(roster_index)
            && !recruit.fallen
            && (recruit.selected || !squad_is_full)
        {
            recruit.selected = !recruit.selected;
        }
    }

    pub fn depart(&mut self) {
        if self.stage != Stage::Camp || self.selected_count() == 0 {
            return;
        }
        let squad: Vec<usize> = (0..self.roster.len()).filter(|index| self.roster[*index].selected).collect();
        self.seed = self.seed.wrapping_mul(0x9E37_79B9).wrapping_add(1);
        self.battle = Some(Battle::new(self.mission(), &squad, self.seed));
        self.stage = Stage::Battle;
    }

    pub fn update(&mut self, orders: Orders) {
        if self.stage != Stage::Battle {
            return;
        }
        let Some(battle) = &mut self.battle else {
            return;
        };
        battle.update(orders);
        let outcome = battle.outcome();
        if outcome != Outcome::Undecided {
            self.finish_battle(outcome);
        }
    }

    pub fn proceed(&mut self) {
        match self.stage {
            Stage::MissionWon => {
                self.mission_index += 1;
                self.welcome_volunteers(VOLUNTEERS_AFTER_VICTORY);
                self.return_to_camp();
            }
            Stage::MissionLost => self.return_to_camp(),
            Stage::CampaignWon | Stage::CampaignLost => *self = Campaign::new(self.seed),
            Stage::Camp | Stage::Battle => {}
        }
    }

    fn return_to_camp(&mut self) {
        self.battle = None;
        self.stage = Stage::Camp;
        self.fill_squad();
    }

    fn finish_battle(&mut self, outcome: Outcome) {
        if let Some(battle) = &self.battle {
            for volunteer in &battle.squad {
                let recruit = &mut self.roster[volunteer.roster_index];
                if volunteer.unit.alive() {
                    recruit.missions_survived += 1;
                } else {
                    recruit.fallen = true;
                    recruit.selected = false;
                }
            }
        }
        let last_mission = self.mission_index + 1 == MISSIONS.len();
        let nobody_left = self.roster.iter().all(|recruit| recruit.fallen);
        self.stage = match outcome {
            Outcome::Victory if last_mission => Stage::CampaignWon,
            Outcome::Victory => Stage::MissionWon,
            _ if nobody_left => Stage::CampaignLost,
            _ => Stage::MissionLost,
        };
    }

    fn welcome_volunteers(&mut self, count: usize) {
        for _ in 0..count {
            if let Some(name) = VOLUNTEER_NAMES.get(self.roster.len()) {
                self.roster.push(Recruit { name, missions_survived: 0, selected: false, fallen: false });
            }
        }
    }

    fn fill_squad(&mut self) {
        while self.selected_count() < SQUAD_SIZE {
            match self.roster.iter_mut().find(|recruit| !recruit.selected && !recruit.fallen) {
                Some(recruit) => recruit.selected = true,
                None => return,
            }
        }
    }
}
