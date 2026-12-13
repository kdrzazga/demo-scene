use crate::*;

fn playing_game() -> ChickenCoop {
    let mut game = ChickenCoop::new(7);
    game.start();
    game.ticks_until_cluck = usize::MAX;
    game
}

fn drop_egg(game: &mut ChickenCoop, lane: usize, kind: EggKind) {
    game.eggs.push(Egg { lane, kind, bottom: NEST_BOTTOM });
    while !game.eggs.is_empty() {
        game.update();
    }
}

fn steer_like_a_player(game: &mut ChickenCoop) {
    if game.basket_is_full() {
        if game.lane != CART_LANE {
            game.step_right();
        }
        return;
    }
    let next_egg = game
        .eggs
        .iter()
        .filter(|egg| egg.kind != EggKind::Rotten && egg.bottom < LOWERED_BASKET_TOP + CATCH_DEPTH)
        .max_by(|first, second| first.bottom.total_cmp(&second.bottom));
    let rotten_egg_near = |lane: usize| {
        game.eggs.iter().any(|egg| {
            egg.kind == EggKind::Rotten
                && egg.lane == lane
                && (LOWERED_BASKET_TOP - 60.0..LOWERED_BASKET_TOP + CATCH_DEPTH).contains(&egg.bottom)
        })
    };
    let wanted_lane = match next_egg {
        Some(egg) => egg.lane,
        None if rotten_egg_near(game.lane) => (game.lane + 1) % HEN_COUNT,
        None => game.lane.min(HEN_COUNT - 1),
    };
    if wanted_lane < game.lane {
        game.step_left();
    } else if wanted_lane > game.lane {
        game.step_right();
    }
}

#[test]
fn lowered_basket_is_safe_and_raised_basket_pays_double() {
    let mut game = playing_game();
    drop_egg(&mut game, 2, EggKind::Painted);
    assert_eq!((game.score, game.eggs_in_basket, game.lives), (1, 1, 3));
    game.raise_basket(true);
    drop_egg(&mut game, 2, EggKind::Painted);
    drop_egg(&mut game, 2, EggKind::Golden);
    assert_eq!((game.score, game.eggs_in_basket, game.lives), (13, 3, 3));
}

#[test]
fn a_missed_egg_costs_a_life_and_three_end_the_game() {
    let mut game = playing_game();
    for lives_left in [2, 1, 0] {
        drop_egg(&mut game, 0, EggKind::Painted);
        assert_eq!(game.lives, lives_left);
    }
    assert_eq!(game.phase, Phase::Over);
    game.start();
    assert_eq!((game.phase, game.lives, game.score), (Phase::Playing, 3, 0));
}

#[test]
fn rotten_eggs_hurt_only_when_caught() {
    let mut game = playing_game();
    drop_egg(&mut game, 0, EggKind::Rotten);
    assert_eq!(game.lives, 3);
    drop_egg(&mut game, 2, EggKind::Rotten);
    assert_eq!((game.lives, game.eggs_in_basket), (2, 0));
}

#[test]
fn full_basket_is_emptied_only_at_the_cart_and_every_third_returns_a_life() {
    let mut game = playing_game();
    game.lives = 1;
    for delivered in 1..=FULL_BASKETS_PER_LIFE {
        game.eggs_in_basket = BASKET_CAPACITY;
        while game.lane != CART_LANE {
            game.step_right();
        }
        for _ in 0..TICKS_PER_SECOND {
            game.update();
        }
        assert_eq!((game.eggs_in_basket, game.full_baskets), (0, delivered));
        game.step_left();
        for _ in 0..TICKS_PER_SECOND {
            game.update();
        }
    }
    assert_eq!((game.lives, game.score), (2, 30));
}

#[test]
fn a_fast_egg_never_slips_through_the_basket() {
    for raised in [false, true] {
        let mut game = playing_game();
        game.wave = 100;
        game.raise_basket(raised);
        drop_egg(&mut game, 2, EggKind::Painted);
        assert_eq!(game.eggs_in_basket, 1);
    }
}

#[test]
fn best_score_survives_a_new_game() {
    let mut game = playing_game();
    drop_egg(&mut game, 2, EggKind::Golden);
    game.phase = Phase::Over;
    game.start();
    assert_eq!((game.score, game.best_score), (0, 5));
}

#[test]
fn a_careful_player_gets_far_and_the_game_gets_harder() {
    let ticks_between_key_presses = 6;
    let mut waves = Vec::new();
    for seed in 1..=20 {
        let mut game = ChickenCoop::new(seed);
        game.start();
        for tick in 0..10 * 60 * TICKS_PER_SECOND {
            if tick % ticks_between_key_presses == 0 {
                steer_like_a_player(&mut game);
            }
            game.update();
        }
        waves.push(game.wave);
    }
    waves.sort();
    let typical_wave = waves[waves.len() / 2];
    assert!(waves[0] >= 2 && typical_wave >= 8, "{waves:?}");
}
