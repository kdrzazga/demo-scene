use crate::*;

const FULL_SQUAD: [usize; 4] = [0, 1, 2, 3];

fn field(map: &'static [&'static str]) -> Battle {
    let mission = Mission { name: "", briefing: "", climate: Climate::Snow, map };
    Battle::new(&mission, &[0], 5)
}

fn pointing_at(pointer: Point) -> Orders {
    Orders { pointer, ..Orders::default() }
}

fn bot_orders(battle: &Battle) -> Orders {
    let leader = battle.leader_position().unwrap();
    let by_distance = |first: &Point, second: &Point| first.distance_to(leader).total_cmp(&second.distance_to(leader));
    let nearest_robot = battle
        .robots
        .iter()
        .map(|robot| robot.position)
        .filter(|robot| robot.distance_to(leader) < 250.0 && battle.map.clear_shot(leader, *robot))
        .min_by(by_distance);
    if let Some(robot) = nearest_robot {
        return Orders { shoot: true, ..pointing_at(robot) };
    }
    let nearest_hut = battle
        .huts
        .iter()
        .filter(|hut| hut.standing)
        .min_by(|first, second| by_distance(&first.center, &second.center));
    match nearest_hut {
        Some(hut) if hut.center.distance_to(leader) < 200.0 => Orders { throw_charge: true, ..pointing_at(hut.center) },
        Some(hut) => Orders { march: battle.tick.is_multiple_of(30), ..pointing_at(hut.doorway) },
        None => Orders::default(),
    }
}

#[test]
fn every_hut_and_robot_is_reachable() {
    for mission in MISSIONS {
        assert!(mission.map.iter().all(|row| row.len() == mission.map[0].len()));
        assert_eq!(mission.map.iter().flat_map(|row| row.bytes()).filter(|symbol| *symbol == b'S').count(), 1);
        let battle = Battle::new(mission, &FULL_SQUAD, 1);
        let distances = battle.map.distances_from(battle.map.tile_at(battle.leader_position().unwrap()));
        let doorways = battle.huts.iter().map(|hut| hut.doorway);
        for place in doorways.chain(battle.robots.iter().map(|robot| robot.position)) {
            assert_ne!(distances[battle.map.tile_at(place)], UNREACHABLE, "{} {place:?}", mission.name);
        }
    }
}

#[test]
fn a_simple_bot_can_win_every_mission() {
    for mission in MISSIONS {
        let mut victories = 0;
        let mut survivors = 0;
        let mut seconds = 0;
        for seed in 1..=20 {
            let mut battle = Battle::new(mission, &FULL_SQUAD, seed * 7919);
            while battle.outcome() == Outcome::Undecided && battle.tick < 8 * 60 * TICKS_PER_SECOND {
                let orders = bot_orders(&battle);
                battle.update(orders);
            }
            victories += usize::from(battle.outcome() == Outcome::Victory);
            survivors += battle.survivors().count();
            seconds += battle.tick / TICKS_PER_SECOND;
        }
        println!("{}: won {victories}/20, survivors {survivors}/80, average {}s", mission.name, seconds / 20);
        assert!(victories >= 5, "{}: {victories}/20", mission.name);
    }
}

fn distance_and_shots(map: &'static [&'static str]) -> (f32, usize) {
    let mut marching = field(map);
    let start = marching.leader_position().unwrap();
    marching.update(Orders { march: true, ..pointing_at(Point::new(600.0, start.y)) });
    for _ in 0..59 {
        marching.update(Orders::default());
    }
    let mut shooting = field(map);
    let mut shots_fired = 0;
    for _ in 0..120 {
        shooting.update(Orders { shoot: true, ..pointing_at(Point::new(600.0, start.y)) });
        shots_fired += usize::from(shooting.squad[0].unit.reload_ticks > 0 && shooting.shots.last().is_some_and(|shot| {
            shot.position.distance_to(start) < 9.0
        }));
    }
    (marching.leader_position().unwrap().distance_to(start), shots_fired)
}

#[test]
fn wading_slows_walking_and_shooting() {
    let (dry_distance, dry_shots) =
        distance_and_shots(&["....................", "S...................", "...................."]);
    let (wet_distance, wet_shots) =
        distance_and_shots(&["~~~~~~~~~~~~~~~~~~~~", "S~~~~~~~~~~~~~~~~~~~", "~~~~~~~~~~~~~~~~~~~~"]);
    assert!(wet_distance < dry_distance * 0.65, "{wet_distance} vs {dry_distance}");
    assert!(dry_shots > 0 && wet_shots > 0);

    let mut wading = field(&["~~~~~~~~~~~~~~~~~~~~", "~~~S~~~~~~~~~~~~~~~~", "~~~~~~~~~~~~~~~~~~~~"]);
    wading.squad[0].unit.position = Point::new(200.0, 48.0);
    wading.update(Orders { shoot: true, ..pointing_at(Point::new(500.0, 48.0)) });
    let wading_reload = wading.squad[0].unit.reload_ticks;
    let mut walking = field(&["....................", "...S................", "...................."]);
    walking.update(Orders { shoot: true, ..pointing_at(Point::new(500.0, 48.0)) });
    assert!(wading_reload > walking.squad[0].unit.reload_ticks * 2);
}

#[test]
fn plateau_is_climbed_by_ramp_only_and_commands_the_low_ground() {
    let map = TerrainMap::parse(&[".....", ".^^^.", ".^^^.", "../..", "....."]);
    let low = map.tile_index(0, 1);
    let high = map.tile_index(1, 1);
    assert!(!map.can_step(low, high));
    assert!(map.can_step(map.tile_index(2, 3), map.tile_index(2, 2)));
    let distances = map.distances_from(low);
    assert!(distances[high] != UNREACHABLE && distances[high] > 10);
    assert!(map.clear_shot(map.tile_center(high), map.tile_center(low)));
    assert!(!map.clear_shot(map.tile_center(low), map.tile_center(high)));
}

#[test]
fn huts_send_out_robots_until_a_charge_destroys_them() {
    let mut battle = field(&["..............", ".Hh...........", ".hh...........", "......S.......", ".............."]);
    for _ in 0..10 * TICKS_PER_SECOND {
        battle.squad[0].unit.health = VOLUNTEER_HEALTH;
        battle.update(Orders::default());
    }
    assert!(!battle.robots.is_empty());
    let hut_center = battle.huts[0].center;
    for _ in 0..120 {
        battle.squad[0].unit.health = VOLUNTEER_HEALTH;
        battle.update(Orders { shoot: true, ..pointing_at(hut_center) });
    }
    assert_eq!(battle.huts_standing(), 1, "bullets must not hurt huts");
    battle.update(Orders { throw_charge: true, ..pointing_at(hut_center) });
    for _ in 0..TICKS_PER_SECOND {
        battle.squad[0].unit.health = VOLUNTEER_HEALTH;
        battle.update(Orders::default());
    }
    assert_eq!(battle.huts_standing(), 0);
    assert!(battle.map.terrain_at(hut_center).walkable());
}

#[test]
fn marching_to_a_blocked_spot_goes_as_near_as_possible() {
    let mut battle = field(&["........", ".S...TT.", ".....TT.", "........"]);
    battle.update(Orders { march: true, ..pointing_at(Point::new(5.2 * TILE_SIZE, 1.5 * TILE_SIZE)) });
    for _ in 0..200 {
        battle.update(Orders::default());
    }
    assert!(battle.leader_position().unwrap().x > 4.0 * TILE_SIZE);
}

#[test]
fn squad_is_picked_at_the_camp_and_losses_are_permanent() {
    let mut campaign = Campaign::new(3);
    assert_eq!((campaign.roster.len(), campaign.selected_count()), (12, SQUAD_SIZE));
    campaign.toggle_recruit(7);
    assert!(!campaign.roster[7].selected, "the squad is full");
    campaign.toggle_recruit(0);
    campaign.toggle_recruit(7);
    assert!(campaign.roster[7].selected);
    campaign.depart();
    assert_eq!(campaign.stage, Stage::Battle);
    for volunteer in &mut campaign.battle.as_mut().unwrap().squad {
        volunteer.unit.health = 0;
    }
    campaign.update(Orders::default());
    assert_eq!(campaign.stage, Stage::MissionLost);
    assert!(campaign.roster[7].fallen);
    campaign.proceed();
    assert_eq!((campaign.stage, campaign.mission_index, campaign.selected_count()), (Stage::Camp, 0, SQUAD_SIZE));
    campaign.toggle_recruit(7);
    assert!(!campaign.roster[7].selected);
}

#[test]
fn victory_brings_the_next_mission_and_new_volunteers() {
    let mut campaign = Campaign::new(3);
    for mission_index in 0..MISSIONS.len() {
        assert_eq!(campaign.mission_index, mission_index);
        campaign.depart();
        let battle = campaign.battle.as_mut().unwrap();
        battle.robots.clear();
        for hut in &mut battle.huts {
            hut.standing = false;
        }
        campaign.update(Orders::default());
        if mission_index + 1 < MISSIONS.len() {
            assert_eq!(campaign.stage, Stage::MissionWon);
            campaign.proceed();
            assert_eq!(campaign.roster.len(), 12 + 3 * (mission_index + 1));
        }
    }
    assert_eq!(campaign.stage, Stage::CampaignWon);
    assert_eq!(campaign.roster[0].missions_survived, 3);
}

#[test]
fn every_shot_and_explosion_is_heard_once() {
    let mut battle = field(&["..............", "..............", "......S.......", "..............", ".............."]);
    let target = Point::new(400.0, 80.0);
    battle.update(Orders { shoot: true, ..pointing_at(target) });
    assert_eq!(battle.noises, [Noise::SquadShot]);
    battle.update(Orders { throw_charge: true, ..pointing_at(target) });
    assert!(battle.noises.is_empty());
    let mut explosions = 0;
    for _ in 0..TICKS_PER_SECOND {
        battle.update(Orders::default());
        explosions += battle.noises.iter().filter(|noise| **noise == Noise::Explosion).count();
    }
    assert_eq!(explosions, 1);
}
