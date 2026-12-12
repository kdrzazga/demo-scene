#![no_std]
#![no_main]

extern crate alloc;

mod blackout_view;
mod canvas;
mod catalog;
mod console;
mod menu;
mod random;
mod scene;
mod sprites;

use uefi::{Status, entry};

use catalog::CATALOG;
use console::Console;
use menu::Menu;

#[entry]
fn main() -> Status {
    uefi::helpers::init().unwrap();
    let mut console = Console::open();
    Menu::new(CATALOG).run(&mut console);
    console.close();
    Status::SUCCESS
}
