use core::arch::asm;
use core::time::Duration;

use uefi::boot::{self, Tpl};

use crate::mouse_packets::{MousePacket, PacketDecoder};

const DATA_PORT: u16 = 0x60;
const CONTROL_PORT: u16 = 0x64;
const OUTPUT_FULL: u8 = 0x01;
const INPUT_FULL: u8 = 0x02;
const OUTPUT_FROM_MOUSE: u8 = 0x20;
const NO_CONTROLLER: u8 = 0xFF;
const DISABLE_MOUSE_PORT: u8 = 0xA7;
const ENABLE_MOUSE_PORT: u8 = 0xA8;
const ADDRESS_MOUSE: u8 = 0xD4;
const SET_DEFAULTS: u8 = 0xF6;
const START_REPORTING: u8 = 0xF4;
const STOP_REPORTING: u8 = 0xF5;
const ACKNOWLEDGED: u8 = 0xFA;
const WAIT_ATTEMPTS: usize = 10_000;

pub struct Ps2Mouse {
    decoder: PacketDecoder,
}

impl Ps2Mouse {
    pub fn enable() -> Option<Self> {
        if controller_status() == NO_CONTROLLER {
            return None;
        }
        let _keyboard_driver_paused = unsafe { boot::raise_tpl(Tpl::NOTIFY) };
        send_control(ENABLE_MOUSE_PORT);
        discard_mouse_bytes();
        if command_mouse(SET_DEFAULTS) && command_mouse(START_REPORTING) {
            Some(Self { decoder: PacketDecoder::default() })
        } else {
            send_control(DISABLE_MOUSE_PORT);
            None
        }
    }

    pub fn next_packet(&mut self) -> Option<MousePacket> {
        while let Some(byte) = read_mouse_byte() {
            if let Some(packet) = self.decoder.accept(byte) {
                return Some(packet);
            }
        }
        None
    }
}

impl Drop for Ps2Mouse {
    fn drop(&mut self) {
        let _keyboard_driver_paused = unsafe { boot::raise_tpl(Tpl::NOTIFY) };
        command_mouse(STOP_REPORTING);
        send_control(DISABLE_MOUSE_PORT);
        discard_mouse_bytes();
    }
}

fn read_port(port: u16) -> u8 {
    let value: u8;
    unsafe { asm!("in al, dx", in("dx") port, out("al") value, options(nomem, nostack, preserves_flags)) };
    value
}

fn write_port(port: u16, value: u8) {
    unsafe { asm!("out dx, al", in("dx") port, in("al") value, options(nomem, nostack, preserves_flags)) };
}

fn controller_status() -> u8 {
    read_port(CONTROL_PORT)
}

fn wait_until(condition: impl Fn(u8) -> bool) -> bool {
    for _ in 0..WAIT_ATTEMPTS {
        if condition(controller_status()) {
            return true;
        }
        boot::stall(Duration::from_micros(10));
    }
    false
}

fn send_control(command: u8) {
    wait_until(|status| status & INPUT_FULL == 0);
    write_port(CONTROL_PORT, command);
    wait_until(|status| status & INPUT_FULL == 0);
}

fn read_mouse_byte() -> Option<u8> {
    let mouse_output = OUTPUT_FULL | OUTPUT_FROM_MOUSE;
    let status = controller_status();
    (status != NO_CONTROLLER && status & mouse_output == mouse_output).then(|| read_port(DATA_PORT))
}

fn discard_mouse_bytes() {
    for _ in 0..64 {
        if read_mouse_byte().is_none() {
            return;
        }
    }
}

fn command_mouse(command: u8) -> bool {
    send_control(ADDRESS_MOUSE);
    write_port(DATA_PORT, command);
    for _ in 0..64 {
        if !wait_until(|status| status & OUTPUT_FULL != 0) {
            return false;
        }
        let from_mouse = controller_status() & OUTPUT_FROM_MOUSE != 0;
        if read_port(DATA_PORT) == ACKNOWLEDGED && from_mouse {
            return true;
        }
    }
    false
}
