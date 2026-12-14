#![cfg_attr(not(test), no_std)]

#[cfg(test)]
mod tests;

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Action {
    Left,
    Right,
    Up,
    Down,
    Jump,
    Confirm,
    Leave,
    SwitchSound,
}

struct KeyRow {
    action: Action,
    scan_code: u8,
    is_extended: bool,
    usb_usage: u8,
}

const fn key(action: Action, scan_code: u8, is_extended: bool, usb_usage: u8) -> KeyRow {
    KeyRow { action, scan_code, is_extended, usb_usage }
}

const KEYS: [KeyRow; 15] = [
    key(Action::Left, 0x4B, true, 0x50),
    key(Action::Right, 0x4D, true, 0x4F),
    key(Action::Up, 0x48, true, 0x52),
    key(Action::Down, 0x50, true, 0x51),
    key(Action::Left, 0x1E, false, 0x04),
    key(Action::Right, 0x20, false, 0x07),
    key(Action::Up, 0x11, false, 0x1A),
    key(Action::Down, 0x1F, false, 0x16),
    key(Action::Jump, 0x39, false, 0x2C),
    key(Action::Jump, 0x2A, false, 0xE1),
    key(Action::Jump, 0x36, false, 0xE5),
    key(Action::Confirm, 0x1C, false, 0x28),
    key(Action::Confirm, 0x1C, true, 0x58),
    key(Action::Leave, 0x01, false, 0x29),
    key(Action::SwitchSound, 0x32, false, 0x10),
];

const EXTENDED_PREFIX: u8 = 0xE0;
const RELEASED: u8 = 0x80;
const FIRST_MODIFIER_USAGE: u8 = 0xE0;

#[derive(Clone, Copy, Default, PartialEq, Debug)]
pub struct HeldKeys {
    pub bits: u32,
}

impl HeldKeys {
    pub fn is_held(self, action: Action) -> bool {
        KEYS.iter().enumerate().any(|(index, row)| row.action == action && self.bits & 1 << index != 0)
    }

    pub fn union(self, other: Self) -> Self {
        Self { bits: self.bits | other.bits }
    }

    pub fn is_empty(self) -> bool {
        self.bits == 0
    }

    pub fn accept_scan_code(&mut self, byte: u8, follows_prefix: &mut bool) {
        if byte == EXTENDED_PREFIX {
            *follows_prefix = true;
            return;
        }
        let is_extended = core::mem::take(follows_prefix);
        let scan_code = byte & !RELEASED;
        for (index, row) in KEYS.iter().enumerate() {
            if row.scan_code == scan_code && row.is_extended == is_extended {
                if byte & RELEASED == 0 {
                    self.bits |= 1 << index;
                } else {
                    self.bits &= !(1 << index);
                }
            }
        }
    }

    pub fn from_usb_report(report: &[u8; 8]) -> Self {
        let [modifiers, _reserved, pressed_usages @ ..] = report;
        let mut bits = 0;
        for (index, row) in KEYS.iter().enumerate() {
            let is_pressed = match row.usb_usage.checked_sub(FIRST_MODIFIER_USAGE) {
                Some(modifier) => modifiers & 1 << modifier != 0,
                None => pressed_usages.contains(&row.usb_usage),
            };
            bits |= u32::from(is_pressed) << index;
        }
        Self { bits }
    }
}

#[derive(Default)]
pub struct TypedKeys {
    held_until: [u64; KEYS.len()],
}

impl TypedKeys {
    pub fn type_action(&mut self, action: Action, milliseconds: u64) {
        let wait_for_first_repeat = 550;
        let wait_for_next_repeat = 180;
        let Some(typed) = KEYS.iter().position(|row| row.action == action) else {
            return;
        };
        let repeats = self.held_until[typed] > milliseconds;
        let opposite = match action {
            Action::Left => Some(Action::Right),
            Action::Right => Some(Action::Left),
            _ => None,
        };
        for (held_until, row) in self.held_until.iter_mut().zip(&KEYS) {
            let is_walking = matches!(row.action, Action::Left | Action::Right) && *held_until > milliseconds;
            if Some(row.action) == opposite || action == Action::Down && is_walking {
                *held_until = 0;
            } else if is_walking && row.action != action {
                *held_until = milliseconds + wait_for_first_repeat;
            }
        }
        let wait = if repeats { wait_for_next_repeat } else { wait_for_first_repeat };
        self.held_until[typed] = self.held_until[typed].max(milliseconds + wait);
    }

    pub fn held(&self, milliseconds: u64) -> HeldKeys {
        let mut bits = 0;
        for (index, held_until) in self.held_until.iter().enumerate() {
            bits |= u32::from(*held_until > milliseconds) << index;
        }
        HeldKeys { bits }
    }
}
