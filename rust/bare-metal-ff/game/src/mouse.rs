use alloc::vec::Vec;

use uefi::boot::{self, OpenProtocolAttributes, OpenProtocolParams, ScopedProtocol};
use uefi::proto::ProtocolPointer;
use uefi::proto::console::pointer::{AbsolutePointer, Pointer};
use uefi::proto::device_path::DevicePath;
use uefi::proto::usb::io::UsbIo;

use crate::ps2_mouse::Ps2Mouse;

#[derive(Clone, Copy)]
pub struct PointerPosition {
    pub x: f32,
    pub y: f32,
}

#[derive(Default)]
pub struct MouseActivity {
    pub moved: bool,
    pub clicked: bool,
    pub middle_clicked: bool,
    pub right_button_held: bool,
}

#[derive(Clone, Copy, Default)]
struct ButtonState {
    left: bool,
    right: bool,
    middle: bool,
}

enum MouseSource {
    Firmware { relative: Vec<ScopedProtocol<Pointer>>, absolute: Vec<ScopedProtocol<AbsolutePointer>> },
    Ps2(Ps2Mouse),
    Missing,
}

impl MouseSource {
    fn firmware_devices(only_attached: bool) -> Option<Self> {
        let relative = pointer_devices::<Pointer>(only_attached);
        let absolute = pointer_devices::<AbsolutePointer>(only_attached);
        let found = !relative.is_empty() || !absolute.is_empty();
        found.then_some(MouseSource::Firmware { relative, absolute })
    }
}

pub struct Mouse {
    pub position: PointerPosition,
    source: MouseSource,
    area_width: f32,
    area_height: f32,
    buttons: ButtonState,
    has_moved: bool,
    pixels_per_millimetre: f32,
}

impl Mouse {
    pub fn enable(position: PointerPosition, area_width: usize, area_height: usize) -> Self {
        let source = MouseSource::firmware_devices(true)
            .or_else(|| {
                connect_usb_drivers();
                MouseSource::firmware_devices(true)
            })
            .or_else(|| Ps2Mouse::enable().map(MouseSource::Ps2))
            .or_else(|| MouseSource::firmware_devices(false))
            .unwrap_or(MouseSource::Missing);
        Self {
            position,
            source,
            area_width: area_width as f32,
            area_height: area_height as f32,
            buttons: ButtonState::default(),
            has_moved: false,
            pixels_per_millimetre: 8.0,
        }
    }

    pub fn is_missing(&self) -> bool {
        matches!(self.source, MouseSource::Missing)
    }

    pub fn is_in_use(&self) -> bool {
        self.has_moved
    }

    pub fn poll(&mut self) -> MouseActivity {
        let mut position = self.position;
        let mut button_states: Vec<ButtonState> = Vec::new();
        match &mut self.source {
            MouseSource::Missing => {}
            MouseSource::Ps2(mouse) => {
                while let Some(packet) = mouse.next_packet() {
                    position.x += packet.rightward as f32;
                    position.y += packet.downward as f32;
                    button_states.push(ButtonState {
                        left: packet.left_button,
                        right: packet.right_button,
                        middle: packet.middle_button,
                    });
                }
            }
            MouseSource::Firmware { relative, absolute } => {
                for device in relative {
                    if let Ok(Some(state)) = device.read_state() {
                        let mode = device.mode();
                        let pixels_per_count_x = self.pixels_per_millimetre / mode.resolution_x.max(1) as f32;
                        let pixels_per_count_y = self.pixels_per_millimetre / mode.resolution_y.max(1) as f32;
                        position.x += state.relative_movement_x as f32 * pixels_per_count_x;
                        position.y += state.relative_movement_y as f32 * pixels_per_count_y;
                        button_states.push(ButtonState {
                            left: state.left_button.into(),
                            right: state.right_button.into(),
                            middle: false,
                        });
                    }
                }
                for device in absolute {
                    if let Ok(Some(state)) = device.read_state() {
                        let mode = device.mode();
                        let share = |current: u64, minimum: u64, maximum: u64| {
                            current.saturating_sub(minimum) as f32 / maximum.saturating_sub(minimum).max(1) as f32
                        };
                        position.x = self.area_width * share(state.current_x, mode.absolute_min_x, mode.absolute_max_x);
                        position.y = self.area_height * share(state.current_y, mode.absolute_min_y, mode.absolute_max_y);
                        button_states.push(ButtonState {
                            left: state.active_buttons & 1 != 0,
                            right: state.active_buttons & 2 != 0,
                            middle: state.active_buttons & 4 != 0,
                        });
                    }
                }
            }
        }

        position.x = position.x.clamp(0.0, self.area_width - 1.0);
        position.y = position.y.clamp(0.0, self.area_height - 1.0);
        let mut activity = MouseActivity {
            moved: position.x != self.position.x || position.y != self.position.y,
            right_button_held: self.buttons.right,
            ..MouseActivity::default()
        };
        self.position = position;
        self.has_moved |= activity.moved;
        for buttons in button_states {
            activity.clicked |= buttons.left && !self.buttons.left;
            activity.middle_clicked |= buttons.middle && !self.buttons.middle;
            activity.right_button_held |= buttons.right;
            self.buttons = buttons;
        }
        activity
    }
}

fn connect_usb_drivers() {
    for handle in boot::find_handles::<UsbIo>().unwrap_or_default() {
        let _ = boot::connect_controller(handle, &[], None, true);
    }
}

fn pointer_devices<P: ProtocolPointer + ?Sized>(only_attached: bool) -> Vec<ScopedProtocol<P>> {
    let parameters = |handle| OpenProtocolParams { handle, agent: boot::image_handle(), controller: None };
    boot::find_handles::<P>()
        .unwrap_or_default()
        .into_iter()
        .filter(|handle| !only_attached || boot::test_protocol::<DevicePath>(parameters(*handle)).unwrap_or(false))
        .filter_map(|handle| unsafe {
            boot::open_protocol::<P>(parameters(handle), OpenProtocolAttributes::GetProtocol).ok()
        })
        .collect()
}
