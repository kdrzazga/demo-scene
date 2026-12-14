#![no_std]
#![no_main]

extern crate alloc;

mod ac97;
mod blackout_view;
mod canvas;
mod catalog;
mod cold_boots_view;
mod console;
mod fruit_monster_art;
mod fruit_monster_view;
mod hd_audio;
mod hd_codec;
mod keyboard;
mod menu;
mod mouse;
mod mouse_packets;
mod pci;
mod ports;
mod ps2_mouse;
mod random;
mod chicken_coop_view;
mod scene;
mod sound;
mod sprites;
mod synthesizer;

use uefi::{Status, boot, entry};

use catalog::CATALOG;
use console::Console;
use menu::Menu;

#[entry]
fn main() -> Status {
    uefi::helpers::init().unwrap();
    let watchdog_disabled = 0;
    let _ = boot::set_watchdog_timer(watchdog_disabled, 0x1_0000, None);
    let mut console = Console::open();
    Menu::new(CATALOG).run(&mut console);
    console.close();
    Status::SUCCESS
}
