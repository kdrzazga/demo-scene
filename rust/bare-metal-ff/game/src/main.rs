#![no_std]
#![no_main]

extern crate alloc;

mod blackout_view;
mod canvas;
mod catalog;
mod console;
mod menu;
mod mouse;
mod mouse_packets;
mod ps2_mouse;
mod random;
mod scene;
mod sprites;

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
