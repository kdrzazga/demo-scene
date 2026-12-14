use std::collections::HashSet;

use crate::enemies::Track;
use crate::levels::{Level, Theme};
use crate::monster::PROTECTED_TICKS;
use crate::*;

const IDLE: Controls = Controls { left: false, right: false, jump: false, drop: false };
const LEFT: Controls = Controls { left: true, ..IDLE };
const RIGHT: Controls = Controls { right: true, ..IDLE };
const JUMP: Controls = Controls { jump: true, ..IDLE };
const DROP: Controls = Controls { drop: true, ..IDLE };

fn playing_game_without_enemies() -> FruitMonster {
    let mut game = FruitMonster::new();
    game.proceed();
    game.enemies.clear();
    game
}

fn updated(game: &mut FruitMonster, controls: Controls, ticks: usize) {
    for _ in 0..ticks {
        game.update(controls);
    }
}

fn highest_feet_line(game: &mut FruitMonster, ticks_held: usize) -> i32 {
    let mut highest = i32::MAX;
    for tick in 0..100 {
        game.update(if tick < ticks_held { JUMP } else { IDLE });
        highest = highest.min(game.monster.feet_line());
    }
    highest
}

#[test]
fn maps_are_complete_and_bananas_are_the_most_common_fruit() {
    for level in &LEVELS {
        assert!(level.map.iter().all(|row| row.len() == COLUMNS), "{}", level.name);
        let fruits = fruits_of(level);
        let count = |kind| fruits.iter().filter(|fruit| fruit.kind == kind).count();
        assert!(count(FruitKind::Banana) > count(FruitKind::Cherries), "{}", level.name);
        assert!(count(FruitKind::Cherries) > count(FruitKind::Apple), "{}", level.name);
        assert!(count(FruitKind::Apple) > 0, "{}", level.name);
    }
}

#[test]
fn walking_enemies_stay_on_their_platforms() {
    for level in &LEVELS {
        for plan in level.enemies {
            assert!(plan.patrol.contains(&plan.start), "{} {:?}", level.name, plan.kind);
            if let Track::Row(row) = plan.track
                && !plan.kind.flies()
            {
                for x in *plan.patrol.start()..plan.patrol.end() + 12 {
                    let symbol = level.symbol_at((x / 4) as usize, row as usize);
                    assert_eq!(symbol, b'=', "{} {:?} at {x}", level.name, plan.kind);
                }
            }
        }
    }
}

#[test]
fn jump_height_depends_on_hold_time_and_gravity() {
    let mut game = playing_game_without_enemies();
    let ground = game.monster.feet_line();
    let full_jump = ground - highest_feet_line(&mut game, 60);
    let short_jump = ground - highest_feet_line(&mut game, 3);
    assert!((33..48).contains(&full_jump), "{full_jump}");
    assert!(short_jump < full_jump / 2 + 4, "{short_jump}");

    game.level_index = LEVELS.iter().position(|level| level.theme == Theme::Space).unwrap();
    let space_jump = ground - highest_feet_line(&mut game, 60);
    assert!(space_jump * 10 > full_jump * 14, "{space_jump}");
}

#[test]
fn held_jump_does_not_repeat() {
    let mut game = playing_game_without_enemies();
    updated(&mut game, JUMP, 300);
    assert_eq!(game.noises.iter().filter(|noise| **noise == Noise::Jumped).count(), 1);
    assert!(game.monster.is_on_ground);
}

#[test]
fn down_drops_through_platforms_but_not_through_the_ground() {
    let mut game = playing_game_without_enemies();
    game.monster.x_units = 8 * 4 * UNITS_PER_STEP;
    game.monster.feet_units = 19 * 8 * UNITS_PER_STEP;
    updated(&mut game, IDLE, 5);
    assert_eq!(game.monster.feet_line(), 19 * 8);
    updated(&mut game, DROP, 60);
    assert_eq!(game.monster.feet_line(), 23 * 8);
    updated(&mut game, IDLE, 1);
    updated(&mut game, DROP, 60);
    assert_eq!(game.monster.feet_line(), 23 * 8);
}

#[test]
fn eating_gives_points_for_the_kind() {
    for (kind, points) in [(FruitKind::Banana, 3), (FruitKind::Cherries, 4), (FruitKind::Apple, 5)] {
        let mut game = playing_game_without_enemies();
        game.fruits = vec![Fruit { kind, column: 1, row: 21 }, Fruit { kind, column: 30, row: 5 }];
        updated(&mut game, IDLE, 5);
        assert_eq!((game.score, game.best_score, game.fruits.len()), (points, points, 1));
    }
}

#[test]
fn enemy_costs_a_life_only_after_protection_ends() {
    let mut game = FruitMonster::new();
    game.proceed();
    game.enemies.truncate(1);
    game.enemies[0].advance(0);
    game.monster.x_units = game.enemies[0].x_units;
    updated(&mut game, RIGHT, PROTECTED_TICKS);
    assert_eq!((game.phase, game.lives), (Phase::Playing, MAXIMUM_LIVES));
    game.monster.x_units = game.enemies[0].x_units;
    updated(&mut game, IDLE, 1);
    assert_eq!((game.phase, game.lives), (Phase::Dying, MAXIMUM_LIVES - 1));
    updated(&mut game, IDLE, DYING_TICKS);
    assert_eq!(game.phase, Phase::Playing);
    assert!(game.monster.is_protected());
}

#[test]
fn pits_kill_and_the_last_life_ends_the_game_on_the_title() {
    let mut game = playing_game_without_enemies();
    game.open_level(1);
    game.enemies.clear();
    for lives_left in (0..MAXIMUM_LIVES).rev() {
        updated(&mut game, IDLE, 1);
        while game.phase == Phase::Playing {
            updated(&mut game, RIGHT, 1);
        }
        assert_eq!((game.phase, game.lives), (Phase::Dying, lives_left));
        updated(&mut game, IDLE, DYING_TICKS);
    }
    assert_eq!(game.phase, Phase::Over);
    let best_score = game.best_score;
    game.proceed();
    assert_eq!((game.phase, game.best_score, game.level_index), (Phase::Title, best_score, 0));
}

#[test]
fn clearing_every_level_leads_to_victory() {
    let mut game = playing_game_without_enemies();
    for level_index in 0..LEVELS.len() {
        assert_eq!((game.phase, game.level_index), (Phase::Playing, level_index));
        game.enemies.clear();
        game.fruits.clear();
        updated(&mut game, IDLE, 1 + LEVEL_DONE_TICKS);
    }
    assert_eq!(game.phase, Phase::Victory);
    game.proceed();
    assert_eq!(game.phase, Phase::Title);
}

fn reachable_fruits(level: &Level) -> HashSet<Fruit> {
    let fruits = fruits_of(level);
    let mut eaten = HashSet::new();
    let mut visited = HashSet::new();
    let mut waiting = vec![Monster::at_start()];
    while let Some(start) = waiting.pop() {
        for direction in [LEFT, IDLE, RIGHT] {
            for (jump_ticks, drops) in [(0, false), (4, false), (99, false), (0, true)] {
                let mut monster = start.clone();
                let mut previous = IDLE;
                for tick in 0..200 {
                    let controls = Controls { jump: tick < jump_ticks, drop: drops && tick == 0, ..direction };
                    monster.advance(level, controls, previous);
                    previous = controls;
                    eaten.extend(fruits.iter().filter(|fruit| monster.reaches(fruit)));
                    if monster.has_fallen_into_pit() || tick >= 3 && monster.is_on_ground {
                        break;
                    }
                }
                let place = (monster.x_units / 192, monster.feet_line());
                if monster.is_on_ground && visited.insert(place) {
                    waiting.push(monster);
                }
            }
        }
    }
    eaten
}

#[test]
fn every_fruit_can_be_reached() {
    for level in &LEVELS {
        let reachable = reachable_fruits(level);
        let missing: Vec<_> = fruits_of(level).into_iter().filter(|fruit| !reachable.contains(fruit)).collect();
        assert!(missing.is_empty(), "{}: {missing:?}", level.name);
    }
}
