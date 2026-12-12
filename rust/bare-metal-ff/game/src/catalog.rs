use blackout::{Blackout, Direction, TICKS_PER_SECOND};
use uefi::proto::console::text::{Key, ScanCode};

use crate::blackout_view::BlackoutView;
use crate::console::Console;
use crate::scene::Scene;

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
