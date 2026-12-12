use std::collections::BTreeSet;

use crate::*;

type Segment = ((usize, usize), (usize, usize));

const SOLUTIONS: [&[Segment]; 5] = [
    &[((4, 1), (4, 11)), ((4, 13), (4, 22))],
    &[
        ((8, 9), (8, 11)),
        ((8, 13), (8, 15)),
        ((8, 0), (8, 7)),
        ((6, 0), (7, 0)),
        ((8, 17), (8, 20)),
        ((5, 20), (7, 20)),
    ],
    &[
        ((4, 1), (4, 8)),
        ((0, 8), (3, 8)),
        ((0, 9), (0, 10)),
        ((5, 8), (8, 8)),
        ((8, 9), (8, 10)),
        ((0, 14), (0, 16)),
        ((1, 16), (3, 16)),
        ((8, 14), (8, 15)),
        ((4, 17), (4, 22)),
        ((8, 17), (8, 18)),
    ],
    &[
        ((4, 4), (4, 11)),
        ((4, 13), (4, 20)),
        ((5, 4), (7, 4)),
        ((5, 20), (7, 20)),
        ((9, 4), (12, 4)),
        ((9, 20), (12, 20)),
        ((12, 5), (12, 19)),
    ],
    &[
        ((8, 1), (8, 8)),
        ((4, 8), (7, 8)),
        ((4, 9), (4, 10)),
        ((9, 8), (12, 8)),
        ((12, 9), (12, 10)),
        ((4, 14), (4, 15)),
        ((12, 14), (12, 15)),
        ((4, 5), (4, 7)),
        ((4, 0), (4, 3)),
        ((2, 0), (3, 0)),
        ((4, 17), (4, 22)),
        ((12, 17), (12, 22)),
    ],
];

fn cells_of(segments: &[Segment]) -> BTreeSet<usize> {
    segments
        .iter()
        .flat_map(|((top, left), (bottom, right))| {
            (*top..=*bottom).flat_map(move |row| (*left..=*right).map(move |column| row * COLUMNS + column))
        })
        .collect()
}

fn working_game(level_index: usize) -> Blackout {
    let mut game = Blackout::new(7);
    game.start_level(level_index);
    game.creatures.clear();
    game.confirm();
    game
}

fn lay(game: &mut Blackout, cells: &BTreeSet<usize>) {
    game.reel_engaged = true;
    for cell in cells {
        assert!(game.tiles[*cell].carries_cable(), "cell {cell} cannot carry cable");
        game.worker = *cell;
        game.lay_cable_if_reeling();
    }
    game.reel_engaged = false;
}

fn solved_game(level_index: usize) -> Blackout {
    let mut game = working_game(level_index);
    let cells = cells_of(SOLUTIONS[level_index]);
    assert!(cells.len() <= game.cable_left, "level {level_index} needs {} cable", cells.len());
    lay(&mut game, &cells);
    game
}

#[test]
fn maps_are_complete() {
    for level in LEVELS {
        assert!(level.map.iter().all(|row| row.len() == COLUMNS));
        assert_eq!(level.map.iter().flat_map(|row| row.bytes()).filter(|symbol| *symbol == b'S').count(), 1);
    }
}

#[test]
fn every_level_has_an_affordable_solution() {
    for level_index in 0..LEVELS.len() {
        let game = solved_game(level_index);
        assert!(
            game.network.all_customers_lit(),
            "level {level_index}: {}/{}",
            game.network.customers_lit,
            game.network.customers_total
        );
    }
}

#[test]
fn every_cable_cell_is_reachable_on_foot() {
    for level_index in 0..LEVELS.len() {
        let game = working_game(level_index);
        let mut reached = BTreeSet::from([game.worker]);
        let mut pending = vec![game.worker];
        while let Some(cell) = pending.pop() {
            for next in neighbours(cell).chain(far_tunnel_mouth(&game.tiles, cell)) {
                if game.tiles[next].walkable() && reached.insert(next) {
                    pending.push(next);
                }
            }
        }
        assert!(cells_of(SOLUTIONS[level_index]).is_subset(&reached), "level {level_index}");
    }
}

#[test]
fn storm_front_solution_survives_any_single_cut() {
    let cells = cells_of(SOLUTIONS[3]);
    for cut in &cells {
        let mut game = solved_game(3);
        game.cables[*cut] = Cable::Burnt;
        game.refresh_network();
        let serves_customer_directly =
            neighbours(*cut).any(|next| matches!(game.tiles[next], Tile::Customer(_)));
        assert!(game.network.all_customers_lit() || serves_customer_directly, "cut at {cut}");
    }
}

#[test]
fn overloaded_transformer_trips_its_customers() {
    let mut game = working_game(1);
    lay(&mut game, &cells_of(&[((8, 13), (8, 15)), ((8, 17), (8, 20)), ((5, 20), (7, 20))]));
    assert_eq!(game.network.customers_lit, 1);
    let mut tiles = game.tiles.clone();
    tiles[7 * COLUMNS + 18] = Tile::Customer(Customer::Home);
    let network = Network::analyse(&tiles, &game.cables);
    assert_eq!(network.customers_lit, 0);
    assert_eq!(network.voltages[8 * COLUMNS + 17], Voltage::Overloaded);
}

#[test]
fn feeder_cable_does_not_light_customers() {
    let mut game = working_game(0);
    lay(&mut game, &cells_of(&[((4, 1), (4, 11))]));
    assert_eq!(game.network.customers_lit, 0);
    assert_eq!(game.network.voltages[4 * COLUMNS + 1], Voltage::Feeder);
}

#[test]
fn holding_the_lights_wins_the_level_and_neglect_loses_it() {
    let mut winner = solved_game(0);
    for _ in 0..winner.level().seconds_to_hold * TICKS_PER_SECOND {
        winner.update();
    }
    assert_eq!(winner.phase, Phase::LevelWon);
    winner.confirm();
    assert_eq!((winner.level_index, winner.phase), (1, Phase::Briefing));

    let mut loser = working_game(0);
    for _ in 0..loser.level().seconds_until_dawn * TICKS_PER_SECOND {
        loser.update();
    }
    assert_eq!(loser.phase, Phase::Dawn);
}

#[test]
fn lightning_burns_cable_and_walking_with_the_reel_repairs_it_for_free() {
    let mut game = working_game(3);
    game.toggle_reel();
    game.walk(Direction::Right);
    let cable_cell = game.worker;
    let cable_left = game.cable_left;
    for _ in 0..game.level().seconds_between_strikes * TICKS_PER_SECOND {
        game.update();
    }
    assert_eq!(game.cables[cable_cell], Cable::Burnt);
    game.walk(Direction::Right);
    game.walk(Direction::Left);
    assert_eq!(game.cables[cable_cell], Cable::Intact);
    assert_eq!(game.cable_left, cable_left - 1);
}

#[test]
fn tunnel_carries_the_worker_and_the_cable() {
    let mut game = working_game(2);
    let near = 10;
    let far = 14;
    game.worker = near;
    game.toggle_reel();
    game.confirm();
    assert_eq!(game.worker, far);
    assert_eq!((game.cables[near], game.cables[far]), (Cable::Intact, Cable::Intact));
}

fn advance(game: &mut Blackout, ticks: usize) {
    for _ in 0..ticks {
        game.update();
    }
}

#[test]
fn rat_finds_dead_cable_and_bites_through_it() {
    let mut game = working_game(0);
    lay(&mut game, &cells_of(&[((4, 18), (4, 22))]));
    game.worker = game.substation();
    game.creatures.push(Creature::at(Species::Rat, 4 * COLUMNS + 24));
    advance(&mut game, 5 * TICKS_PER_SECOND);
    assert_eq!(game.cables[4 * COLUMNS + 22], Cable::Burnt);
}

#[test]
fn live_cable_kills_rats_and_spiders_but_not_bats() {
    for (row, column) in [(4, 5), (4, 18)] {
        for species in [Species::Rat, Species::Spider, Species::Bat] {
            let mut game = solved_game(0);
            game.worker = game.substation();
            game.creatures.push(Creature::at(species, row * COLUMNS + column));
            game.update();
            assert_eq!(game.creatures[0].is_being_electrocuted(), species != Species::Bat, "{species:?}");
            assert!(game.network.all_customers_lit());
        }
    }
}

#[test]
fn rat_chewing_dead_cable_dies_when_it_goes_live() {
    let mut game = working_game(0);
    lay(&mut game, &cells_of(&[((4, 2), (4, 11))]));
    game.worker = game.substation();
    game.creatures.push(Creature::at(Species::Rat, 4 * COLUMNS + 8));
    advance(&mut game, 2 * TICKS_PER_SECOND);
    assert!(game.creatures[0].ticks_gnawing > 0);
    lay(&mut game, &cells_of(&[((4, 1), (4, 1))]));
    game.update();
    assert!(game.creatures[0].is_being_electrocuted());
    assert!(game.cables.iter().all(|cable| *cable != Cable::Burnt));
}

#[test]
fn chased_off_rat_is_not_shown_as_electrocuted() {
    let mut game = working_game(0);
    game.creatures.push(Creature::at(Species::Rat, game.worker + 1));
    game.walk(Direction::Right);
    assert!(game.creatures[0].ticks_absent > 0);
    assert!(!game.creatures[0].is_being_electrocuted());
}

#[test]
fn rat_crosses_the_river_through_a_tunnel() {
    let mut game = working_game(2);
    lay(&mut game, &cells_of(&[((0, 16), (0, 16))]));
    game.worker = game.substation();
    game.creatures.push(Creature::at(Species::Rat, 8));
    advance(&mut game, 8 * TICKS_PER_SECOND);
    assert_eq!(game.cables[16], Cable::Burnt);
}

#[test]
fn stepping_on_a_rat_chases_it_off_for_a_while() {
    let mut game = working_game(0);
    game.creatures.push(Creature::at(Species::Rat, game.worker + 1));
    game.walk(Direction::Right);
    assert!(game.creatures[0].ticks_absent > 0);
    let absence = game.creatures[0].ticks_absent;
    advance(&mut game, absence);
    assert_eq!(game.creatures[0].ticks_absent, 0);
    assert_eq!(game.lives, 3);
}

#[test]
fn spider_hunts_the_worker_down_and_three_bites_end_the_shift() {
    let mut game = working_game(0);
    for lives_left in [2, 1, 0] {
        game.protection_ticks = 0;
        game.worker = 4 * COLUMNS + 6;
        game.creatures.clear();
        game.creatures.push(Creature::at(Species::Spider, 4 * COLUMNS + 9));
        advance(&mut game, 3 * TICKS_PER_SECOND);
        assert_eq!(game.lives, lives_left);
        assert_eq!(game.tiles[game.worker], Tile::Substation);
    }
    assert_eq!(game.phase, Phase::Perished);
    game.confirm();
    assert_eq!((game.level_index, game.lives, game.phase), (0, 3, Phase::Briefing));
}

#[test]
fn bat_pushes_the_worker_along_its_flight_without_laying_cable() {
    let mut game = working_game(0);
    game.worker = 4 * COLUMNS + 5;
    game.reel_engaged = true;
    game.creatures.push(Creature::at(Species::Bat, 4 * COLUMNS + 4));
    advance(&mut game, 14);
    assert_eq!(game.worker, 4 * COLUMNS + 8);
    assert!(game.cables.iter().all(|cable| *cable == Cable::Absent));
    assert_eq!(game.lives, 3);
}

#[test]
fn creatures_stay_on_their_ground_in_every_level() {
    for level_index in 0..LEVELS.len() {
        for seed in 1..20 {
            let mut game = Blackout::new(seed);
            game.start_level(level_index);
            let level = game.level();
            assert_eq!(game.creatures.len(), level.rats + level.spiders + level.bats);
            game.confirm();
            for _ in 0..60 * TICKS_PER_SECOND {
                game.update();
                for creature in game.creatures.iter().filter(|creature| creature.species != Species::Bat) {
                    assert!(game.tiles[creature.cell].walkable());
                }
            }
            assert_eq!(game.lives, 3, "the substation is a safe place");
        }
    }
}
