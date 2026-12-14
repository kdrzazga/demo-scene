use crate::*;

fn keys_after(bytes: &[u8]) -> HeldKeys {
    let mut keys = HeldKeys::default();
    let mut follows_prefix = false;
    for byte in bytes {
        keys.accept_scan_code(*byte, &mut follows_prefix);
    }
    keys
}

#[test]
fn scan_codes_track_presses_and_releases() {
    assert!(keys_after(&[0xE0, 0x4B]).is_held(Action::Left));
    assert!(keys_after(&[0xE0, 0x4B, 0xE0, 0xCB]).is_empty());
    let running_jump = keys_after(&[0xE0, 0x4D, 0x39]);
    assert!(running_jump.is_held(Action::Right) && running_jump.is_held(Action::Jump));
    assert!(keys_after(&[0xE0, 0x4D, 0x39, 0xB9]).is_held(Action::Right));
}

#[test]
fn both_keys_of_one_action_are_tracked_separately() {
    assert!(keys_after(&[0xE0, 0x4B, 0x1E, 0x9E]).is_held(Action::Left));
}

#[test]
fn fake_shifts_around_arrows_are_ignored() {
    let keys = keys_after(&[0xE0, 0x2A, 0xE0, 0x4B]);
    assert!(keys.is_held(Action::Left) && !keys.is_held(Action::Jump));
}

#[test]
fn usb_reports_hold_keys_and_shifts() {
    let keys = HeldKeys::from_usb_report(&[0x02, 0, 0x4F, 0x29, 0, 0, 0, 0]);
    assert!(keys.is_held(Action::Right) && keys.is_held(Action::Jump) && keys.is_held(Action::Leave));
    assert!(!keys.is_held(Action::Left));
    assert!(HeldKeys::from_usb_report(&[0; 8]).is_empty());
}

#[test]
fn typed_keys_stay_held_between_repeats_and_then_expire() {
    let mut typed = TypedKeys::default();
    typed.type_action(Action::Right, 1000);
    assert!(typed.held(1500).is_held(Action::Right));
    typed.type_action(Action::Right, 1500);
    typed.type_action(Action::Right, 1600);
    assert!(typed.held(1700).is_held(Action::Right));
    assert!(typed.held(1800).is_empty());
}

#[test]
fn typed_jump_keeps_walking_and_the_opposite_direction_turns() {
    let mut typed = TypedKeys::default();
    typed.type_action(Action::Right, 1000);
    typed.type_action(Action::Jump, 1400);
    assert!(typed.held(1900).is_held(Action::Right));
    typed.type_action(Action::Left, 1900);
    assert!(!typed.held(1901).is_held(Action::Right) && typed.held(1901).is_held(Action::Left));
}
