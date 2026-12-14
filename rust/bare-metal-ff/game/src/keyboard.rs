use alloc::vec::Vec;
use core::ffi::c_void;
use core::ptr::NonNull;
use core::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use core::time::Duration;

use heldkeys::{Action, HeldKeys, TypedKeys};
use uefi::boot::{self, EventType, OpenProtocolAttributes, OpenProtocolParams, ScopedProtocol, TimerTrigger, Tpl};
use uefi::proto::console::text::{Key, ScanCode};
use uefi::proto::usb::io::{ControlTransfer, UsbIo};
use uefi::{Event, Handle};

use crate::console::Console;
use crate::ports::read_byte;

const DATA_PORT: u16 = 0x60;
const STATUS_PORT: u16 = 0x64;
const OUTPUT_FULL: u8 = 0x01;
const OUTPUT_FROM_MOUSE: u8 = 0x20;
const NO_CONTROLLER: u8 = 0xFF;
const ABOVE_FIRMWARE_KEYBOARD_DRIVER: Tpl = Tpl(20);

const HID_CLASS: u8 = 3;
const BOOT_SUBCLASS: u8 = 1;
const KEYBOARD_PROTOCOL: u8 = 1;
const CLASS_REQUEST_TO_INTERFACE: u8 = 0x21;
const GET_REPORT: u8 = 1;
const INPUT_REPORT: u16 = 0x0100;

static PS2_HELD_BITS: AtomicU32 = AtomicU32::new(0);
static PS2_FOLLOWS_PREFIX: AtomicBool = AtomicBool::new(false);
static PS2_WAS_USED: AtomicBool = AtomicBool::new(false);

unsafe extern "efiapi" fn collect_ps2_scan_codes(_event: Event, _context: Option<NonNull<c_void>>) {
    let mut keys = HeldKeys { bits: PS2_HELD_BITS.load(Ordering::Relaxed) };
    let mut follows_prefix = PS2_FOLLOWS_PREFIX.load(Ordering::Relaxed);
    let longest_burst = 16;
    for _ in 0..longest_burst {
        let status = read_byte(STATUS_PORT);
        if status == NO_CONTROLLER || status & OUTPUT_FULL == 0 || status & OUTPUT_FROM_MOUSE != 0 {
            break;
        }
        keys.accept_scan_code(read_byte(DATA_PORT), &mut follows_prefix);
        PS2_WAS_USED.fetch_or(!keys.is_empty(), Ordering::Relaxed);
    }
    PS2_HELD_BITS.store(keys.bits, Ordering::Relaxed);
    PS2_FOLLOWS_PREFIX.store(follows_prefix, Ordering::Relaxed);
}

struct UsbKeyboard {
    device: ScopedProtocol<UsbIo>,
    interface_number: u16,
    held: HeldKeys,
    failures: usize,
}

impl UsbKeyboard {
    fn open(handle: Handle) -> Option<Self> {
        let parameters = OpenProtocolParams { handle, agent: boot::image_handle(), controller: None };
        let mut device =
            unsafe { boot::open_protocol::<UsbIo>(parameters, OpenProtocolAttributes::GetProtocol) }.ok()?;
        let interface = device.interface_descriptor().ok()?;
        let is_keyboard = interface.interface_class == HID_CLASS
            && interface.interface_subclass == BOOT_SUBCLASS
            && interface.interface_protocol == KEYBOARD_PROTOCOL;
        is_keyboard.then(|| Self {
            device,
            interface_number: interface.interface_number.into(),
            held: HeldKeys::default(),
            failures: 0,
        })
    }

    fn poll(&mut self) {
        let timeout_milliseconds = 5;
        let mut report = [0; 8];
        let outcome = self.device.control_transfer(
            CLASS_REQUEST_TO_INTERFACE,
            GET_REPORT,
            INPUT_REPORT,
            self.interface_number,
            ControlTransfer::DataIn(&mut report),
            timeout_milliseconds,
        );
        if outcome.is_ok() {
            self.held = HeldKeys::from_usb_report(&report);
            self.failures = 0;
        } else {
            self.held = HeldKeys::default();
            self.failures += 1;
        }
    }
}

pub struct Keyboard {
    usb_keyboards: Vec<UsbKeyboard>,
    usb_was_used: bool,
    typed: TypedKeys,
    ps2_timer: Option<Event>,
}

impl Keyboard {
    pub fn open() -> Self {
        PS2_HELD_BITS.store(0, Ordering::Relaxed);
        PS2_FOLLOWS_PREFIX.store(false, Ordering::Relaxed);
        PS2_WAS_USED.store(false, Ordering::Relaxed);
        let usb_keyboards =
            boot::find_handles::<UsbIo>().unwrap_or_default().into_iter().filter_map(UsbKeyboard::open).collect();
        Self { usb_keyboards, usb_was_used: false, typed: TypedKeys::default(), ps2_timer: start_ps2_timer() }
    }

    pub fn held_keys(&mut self, console: &Console) -> HeldKeys {
        let milliseconds = console.elapsed_ticks(1000) as u64;
        for key in console.pressed_keys() {
            if let Some(action) = action_of(key) {
                self.typed.type_action(action, milliseconds);
            }
        }

        let failures_before_giving_up = 10;
        self.usb_keyboards.retain(|keyboard| keyboard.failures < failures_before_giving_up);
        let mut held = HeldKeys { bits: PS2_HELD_BITS.load(Ordering::Relaxed) };
        for keyboard in &mut self.usb_keyboards {
            keyboard.poll();
            self.usb_was_used |= !keyboard.held.is_empty();
            held = held.union(keyboard.held);
        }
        if self.usb_was_used || PS2_WAS_USED.load(Ordering::Relaxed) {
            held
        } else {
            self.typed.held(milliseconds)
        }
    }

    pub fn wait_until_released(&mut self, console: &Console) {
        let longest_wait_milliseconds = 1500;
        let quiet_milliseconds = 60;
        let started_at = console.elapsed_ticks(1000);
        let mut held_last_at = started_at;
        loop {
            let now = console.elapsed_ticks(1000);
            if !self.held_keys(console).is_empty() {
                held_last_at = now;
            }
            if now - held_last_at > quiet_milliseconds || now - started_at > longest_wait_milliseconds {
                return;
            }
            console.rest();
        }
    }
}

impl Drop for Keyboard {
    fn drop(&mut self) {
        if let Some(timer) = self.ps2_timer.take() {
            let _ = boot::set_timer(&timer, TimerTrigger::Cancel);
            let _ = boot::close_event(timer);
        }
    }
}

fn start_ps2_timer() -> Option<Event> {
    let timer = unsafe {
        boot::create_event(
            EventType::TIMER | EventType::NOTIFY_SIGNAL,
            ABOVE_FIRMWARE_KEYBOARD_DRIVER,
            Some(collect_ps2_scan_codes),
            None,
        )
    }
    .ok()?;
    boot::set_timer(&timer, TimerTrigger::Periodic(Duration::from_millis(2))).ok()?;
    Some(timer)
}

fn action_of(key: Key) -> Option<Action> {
    match key {
        Key::Special(ScanCode::ESCAPE) => Some(Action::Leave),
        Key::Special(ScanCode::LEFT) => Some(Action::Left),
        Key::Special(ScanCode::RIGHT) => Some(Action::Right),
        Key::Special(ScanCode::UP) => Some(Action::Up),
        Key::Special(ScanCode::DOWN) => Some(Action::Down),
        Key::Printable(character) => match char::from(character).to_ascii_lowercase() {
            'a' => Some(Action::Left),
            'd' => Some(Action::Right),
            'w' => Some(Action::Up),
            's' => Some(Action::Down),
            ' ' => Some(Action::Jump),
            '\r' => Some(Action::Confirm),
            'm' => Some(Action::SwitchSound),
            _ => None,
        },
        _ => None,
    }
}
