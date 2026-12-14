use blackout::{Blackout, Direction, TICKS_PER_SECOND};
use coldboots::{Campaign, Noise, Orders, Stage};
use chickencoop::{Phase, ChickenCoop};
use fruitmonster::{Controls, FruitMonster};
use heldkeys::{Action, HeldKeys};
use uefi::proto::console::text::{Key, ScanCode};

use crate::blackout_view::BlackoutView;
use crate::cold_boots_view::ColdBootsView;
use crate::console::Console;
use crate::fruit_monster_view::FruitMonsterView;
use crate::keyboard::Keyboard;
use crate::mouse::{Mouse, PointerPosition};
use crate::chicken_coop_view::ChickenCoopView;
use crate::scene::Scene;
use crate::sound::{Sound, SoundOutput};
use crate::synthesizer::Effect;

pub struct CatalogEntry {
    pub title: &'static str,
    pub description: &'static str,
    pub launch: fn(&mut Console),
}

pub static CATALOG: &[CatalogEntry] = &[
    CatalogEntry {
        title: "FF",
        description: "Animation related to Final Fight game with a twist",
        launch: play_final_fight_animation,
    },
    CatalogEntry {
        title: "Blackout",
        description: "The city is dark and a storm is coming. Lay cable, balance the transformers and keep every light on until the grid is stable. Beware of rats, spiders and bats.",
        launch: play_blackout,
    },
    CatalogEntry {
        title: "Cold Boots",
        description: "Lead mountain volunteers against runaway robots. Wade rivers, hold the high ground and blow up the huts. Two missions in snow, one in the jungle. Mouse needed.",
        launch: play_cold_boots,
    },
    CatalogEntry {
        title: "Chicken Coop",
        description: "Five hens, one basket. Catch the painted eggs, hold the basket overhead for double points, leave the rotten ones and carry every full basket to the cart.",
        launch: play_chicken_coop,
    },
    CatalogEntry {
        title: "Fruit Monster",
        description: "A hungry little dragon eats bananas, cherries and apples on five levels: garden, cave, Egypt, the Arctic and outer space. Jump over everything that moves.",
        launch: play_fruit_monster,
    },
];

fn play_final_fight_animation(console: &mut Console) {
    let mut scene = Scene::new(0x1992_0b0e);
    let mut simulated_ticks = console.elapsed_ticks(scene.ticks_per_second);
    while !console.pressed_keys().contains(&Key::Special(ScanCode::ESCAPE)) {
        let due_ticks = console.elapsed_ticks(scene.ticks_per_second);
        if simulated_ticks == due_ticks {
            console.rest();
            continue;
        }
        while simulated_ticks < due_ticks {
            scene.update();
            simulated_ticks += 1;
        }
        scene.render(&mut console.canvas);
        console.present();
    }
}

fn play_blackout(console: &mut Console) {
    let mut game = Blackout::new(console.elapsed_ticks(1000) as u32);
    let view = BlackoutView::new();
    let mut simulated_ticks = console.elapsed_ticks(TICKS_PER_SECOND);
    loop {
        for key in console.pressed_keys() {
            match key {
                Key::Special(ScanCode::ESCAPE) => return,
                Key::Special(ScanCode::UP) => game.walk(Direction::Up),
                Key::Special(ScanCode::DOWN) => game.walk(Direction::Down),
                Key::Special(ScanCode::LEFT) => game.walk(Direction::Left),
                Key::Special(ScanCode::RIGHT) => game.walk(Direction::Right),
                Key::Printable(character) => match char::from(character) {
                    ' ' => game.toggle_reel(),
                    '\r' => game.confirm(),
                    'x' | 'X' => game.pick_up_cable(),
                    'r' | 'R' => game.start_level(game.level_index),
                    _ => {}
                },
                _ => {}
            }
        }
        let due_ticks = console.elapsed_ticks(TICKS_PER_SECOND);
        if simulated_ticks == due_ticks {
            console.rest();
            continue;
        }
        while simulated_ticks < due_ticks {
            game.update();
            simulated_ticks += 1;
        }
        view.render(&game, simulated_ticks, &mut console.canvas);
        console.present();
    }
}

fn play_cold_boots(console: &mut Console) {
    let mut campaign = Campaign::new(console.elapsed_ticks(1000) as u32);
    let mut view = ColdBootsView::new();
    let screen_center = PointerPosition { x: 500.0, y: 300.0 };
    let mut mouse = Mouse::enable(screen_center, console.canvas.width, console.canvas.height);
    if mouse.is_missing() {
        view.render_missing_mouse(&mut console.canvas);
        console.present();
        while !console.pressed_keys().contains(&Key::Special(ScanCode::ESCAPE)) {
            console.rest();
        }
        return;
    }

    let mut sound = Sound::enable();
    let message_delay_ticks = 45;
    let mut ticks_in_stage = 0;
    let mut pending = Orders::default();
    let mut simulated_ticks = console.elapsed_ticks(coldboots::TICKS_PER_SECOND);
    loop {
        let mut confirmed = false;
        for key in console.pressed_keys() {
            match key {
                Key::Special(ScanCode::ESCAPE) => return,
                Key::Printable(character) => match char::from(character) {
                    ' ' => pending.throw_charge = true,
                    '\r' => confirmed = true,
                    _ => {}
                },
                _ => {}
            }
        }
        let activity = mouse.poll();
        let stage_before = campaign.stage;
        match campaign.stage {
            Stage::Camp => {
                if activity.clicked
                    && let Some(recruit) = view.recruit_under(&campaign, mouse.position)
                {
                    campaign.toggle_recruit(recruit);
                }
                if activity.clicked
                    && let Some(output) = view.sound_output_under(mouse.position)
                {
                    sound.choose(output, Effect::RifleShot, console.elapsed_ticks(coldboots::TICKS_PER_SECOND));
                }
                if confirmed || activity.clicked && view.is_over_depart(mouse.position) {
                    campaign.depart();
                    pending = Orders::default();
                    if let Some(battle) = &campaign.battle {
                        view.follow_squad(battle, mouse.position, &console.canvas, true);
                    }
                }
            }
            Stage::Battle => {
                pending.march |= activity.clicked;
                pending.throw_charge |= activity.middle_clicked;
                pending.shoot |= activity.right_button_held;
            }
            _ if ticks_in_stage >= message_delay_ticks && (confirmed || activity.clicked) => campaign.proceed(),
            _ => {}
        }

        let due_ticks = console.elapsed_ticks(coldboots::TICKS_PER_SECOND);
        sound.refresh(due_ticks);
        if simulated_ticks == due_ticks {
            console.rest();
            continue;
        }
        while simulated_ticks < due_ticks {
            if let Some(battle) = &campaign.battle {
                view.follow_squad(battle, mouse.position, &console.canvas, false);
            }
            pending.pointer = view.point_in_world(mouse.position);
            let battle_is_on = campaign.stage == Stage::Battle;
            campaign.update(pending);
            if let Some(battle) = campaign.battle.as_ref().filter(|_| battle_is_on) {
                for noise in &battle.noises {
                    let effect = match noise {
                        Noise::SquadShot => Effect::RifleShot,
                        Noise::RobotShot => Effect::RobotShot,
                        Noise::Explosion => Effect::Explosion,
                    };
                    sound.play(effect, due_ticks);
                }
            }
            pending = Orders { shoot: activity.right_button_held, ..Orders::default() };
            simulated_ticks += 1;
            ticks_in_stage += 1;
        }
        if campaign.stage != stage_before {
            ticks_in_stage = 0;
        }
        pending = Orders::default();
        view.render(&campaign, &sound, simulated_ticks, mouse.position, &mut console.canvas);
        sound.refresh(due_ticks);
        console.present();
    }
}

fn play_chicken_coop(console: &mut Console) {
    let ticks_per_second = chickencoop::TICKS_PER_SECOND;
    let mut game = ChickenCoop::new(console.elapsed_ticks(1000) as u32);
    let view = ChickenCoopView::new();
    let mut sound = Sound::enable();
    let mut simulated_ticks = console.elapsed_ticks(ticks_per_second);
    loop {
        for key in console.pressed_keys() {
            match key {
                Key::Special(ScanCode::ESCAPE) => return,
                Key::Special(ScanCode::LEFT) => game.step_left(),
                Key::Special(ScanCode::RIGHT) => game.step_right(),
                Key::Special(ScanCode::UP) => game.raise_basket(true),
                Key::Special(ScanCode::DOWN) => game.raise_basket(false),
                Key::Printable(character) => match char::from(character) {
                    '\r' if game.phase != Phase::Playing => {
                        game.start();
                        sound.play(Effect::BasketEmptied, console.elapsed_ticks(ticks_per_second));
                    }
                    's' | 'S' => {
                        let other_output = match sound.output {
                            SoundOutput::Card => SoundOutput::Speaker,
                            SoundOutput::Speaker => SoundOutput::Card,
                        };
                        sound.choose(other_output, Effect::EggCaught, console.elapsed_ticks(ticks_per_second));
                    }
                    _ => {}
                },
                _ => {}
            }
        }
        let due_ticks = console.elapsed_ticks(ticks_per_second);
        sound.refresh(due_ticks);
        if simulated_ticks == due_ticks {
            console.rest();
            continue;
        }
        while simulated_ticks < due_ticks {
            game.update();
            for noise in &game.noises {
                let effect = match noise {
                    chickencoop::Noise::Cluck => Effect::HenClucks,
                    chickencoop::Noise::Caught => Effect::EggCaught,
                    chickencoop::Noise::Broken => Effect::EggBroken,
                    chickencoop::Noise::BasketEmptied => Effect::BasketEmptied,
                };
                sound.play(effect, due_ticks);
            }
            simulated_ticks += 1;
        }
        view.render(&game, &sound, simulated_ticks, &mut console.canvas);
        sound.refresh(due_ticks);
        console.present();
    }
}

fn play_fruit_monster(console: &mut Console) {
    let ticks_per_second = fruitmonster::TICKS_PER_SECOND;
    let ticks_before_proceeding = 30;
    let mut game = FruitMonster::new();
    let view = FruitMonsterView::new();
    let mut sound = Sound::enable();
    let mut keyboard = Keyboard::open();
    let mut previously_held = HeldKeys::default();
    let mut ticks_in_phase = 0;
    let mut simulated_ticks = console.elapsed_ticks(ticks_per_second);
    loop {
        let due_ticks = console.elapsed_ticks(ticks_per_second);
        sound.refresh(due_ticks);
        if simulated_ticks == due_ticks {
            console.rest();
            continue;
        }
        let held = keyboard.held_keys(console);
        let is_new = |action| held.is_held(action) && !previously_held.is_held(action);
        if is_new(Action::Leave) {
            break;
        }
        if is_new(Action::SwitchSound) {
            let other_output = match sound.output {
                SoundOutput::Card => SoundOutput::Speaker,
                SoundOutput::Speaker => SoundOutput::Card,
            };
            sound.choose(other_output, Effect::FruitEaten, due_ticks);
        }
        let controls = Controls {
            left: held.is_held(Action::Left),
            right: held.is_held(Action::Right),
            jump: held.is_held(Action::Jump) || held.is_held(Action::Up),
            drop: held.is_held(Action::Down),
        };
        while simulated_ticks < due_ticks {
            let phase_before = game.phase;
            game.update(controls);
            simulated_ticks += 1;
            ticks_in_phase = if game.phase == phase_before { ticks_in_phase + 1 } else { 0 };
        }
        if ticks_in_phase >= ticks_before_proceeding && (is_new(Action::Confirm) || is_new(Action::Jump)) {
            let phase_before = game.phase;
            game.proceed();
            if game.phase != phase_before {
                ticks_in_phase = 0;
            }
        }
        for noise in game.noises.drain(..) {
            let effect = match noise {
                fruitmonster::Noise::Started => Effect::BasketEmptied,
                fruitmonster::Noise::Jumped => Effect::MonsterJumps,
                fruitmonster::Noise::Eaten => Effect::FruitEaten,
                fruitmonster::Noise::Hurt => Effect::MonsterHurt,
                fruitmonster::Noise::LevelDone => Effect::LevelCleared,
            };
            sound.play(effect, due_ticks);
        }
        previously_held = held;
        view.render(&game, &sound, &mut console.canvas);
        sound.refresh(due_ticks);
        console.present();
    }
    drop(sound);
    keyboard.wait_until_released(console);
}
