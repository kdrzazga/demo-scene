use alloc::vec::Vec;
use core::time::Duration;

use uefi::boot;

const ROOT_NODE: u32 = 0;
const GET_PARAMETER: u32 = 0xF00;
const GET_CONNECTION_LIST: u32 = 0xF02;
const GET_POWER_STATE: u32 = 0xF05;
const GET_DEFAULT_CONFIGURATION: u32 = 0xF1C;
const SELECT_CONNECTION: u32 = 0x701;
const SET_POWER_STATE: u32 = 0x705;
const SET_STREAM: u32 = 0x706;
const SET_PIN_CONTROL: u32 = 0x707;
const SET_EXTERNAL_AMPLIFIER: u32 = 0x70C;
const SET_FORMAT: u32 = 0x2;
const SET_AMPLIFIER: u32 = 0x3;

const VENDOR_ID: u32 = 0x00;
const CHILD_NODES: u32 = 0x04;
const FUNCTION_GROUP_KIND: u32 = 0x05;
const WIDGET_CAPABILITIES: u32 = 0x09;
const PIN_CAPABILITIES: u32 = 0x0C;
const INPUT_AMPLIFIER: u32 = 0x0D;
const CONNECTION_COUNT: u32 = 0x0E;
const OUTPUT_AMPLIFIER: u32 = 0x12;

const AUDIO_FUNCTION_GROUP: u32 = 1;
const HAS_INPUT_AMPLIFIER: u32 = 1 << 1;
const HAS_OUTPUT_AMPLIFIER: u32 = 1 << 2;
const OVERRIDES_AMPLIFIER: u32 = 1 << 3;
const HAS_CONNECTIONS: u32 = 1 << 8;
const IS_DIGITAL: u32 = 1 << 9;
const HAS_POWER_CONTROL: u32 = 1 << 10;

const PIN_DRIVES_HEADPHONES: u32 = 1 << 3;
const PIN_CAN_OUTPUT: u32 = 1 << 4;
const PIN_HAS_EXTERNAL_AMPLIFIER: u32 = 1 << 16;
const PIN_OUTPUT_ON: u32 = 0x40;
const PIN_HEADPHONE_DRIVE_ON: u32 = 0x80;
const EXTERNAL_AMPLIFIER_ON: u32 = 0x02;
const NOTHING_CONNECTED: u32 = 1;
const LINE_OUT: u32 = 0;
const SPEAKER: u32 = 1;
const HEADPHONES: u32 = 2;

const AMPLIFY_OUTPUT: u32 = 0x8000;
const AMPLIFY_INPUT: u32 = 0x4000;
const BOTH_CHANNELS: u32 = 0x3000;
const MUTED: u32 = 0x80;
const LONGEST_PATH: usize = 6;

#[derive(Clone, Copy, PartialEq)]
enum WidgetKind {
    Converter,
    Mixer,
    Selector,
    Pin,
    Other,
}

struct Widget {
    node: u32,
    capabilities: u32,
    kind: WidgetKind,
    inputs: Vec<u32>,
}

struct PathStep {
    widget_index: usize,
    input_index: usize,
}

pub struct CodecOutputs {
    pub vendor_id: u32,
    pub pins: Vec<u32>,
}

pub struct Codec<Ask: FnMut(u32) -> Option<u32>> {
    address: u32,
    ask: Ask,
}

impl<Ask: FnMut(u32) -> Option<u32>> Codec<Ask> {
    pub fn new(address: u32, ask: Ask) -> Self {
        Self { address, ask }
    }

    pub fn route_stream_to_outputs(&mut self, stream_tag: u32, format: u32) -> Option<CodecOutputs> {
        let vendor_id = self.parameter(ROOT_NODE, VENDOR_ID)?;
        let mut pins = Vec::new();
        for group in self.children(ROOT_NODE)? {
            if self.parameter(group, FUNCTION_GROUP_KIND)? & 0xFF != AUDIO_FUNCTION_GROUP {
                continue;
            }
            self.power_up(group)?;
            let widgets = self.read_widgets(group)?;
            for widget in widgets.iter().filter(|widget| widget.capabilities & HAS_POWER_CONTROL != 0) {
                self.command(widget.node, SET_POWER_STATE, 0)?;
            }
            for (pin_index, pin) in widgets.iter().enumerate() {
                if pin.kind != WidgetKind::Pin || pin.capabilities & IS_DIGITAL != 0 {
                    continue;
                }
                let pin_capabilities = self.parameter(pin.node, PIN_CAPABILITIES)?;
                let configuration = self.command(pin.node, GET_DEFAULT_CONFIGURATION, 0)?;
                let output_device = configuration >> 20 & 0xF;
                let connected = configuration >> 30 != NOTHING_CONNECTED;
                let plays_sound = matches!(output_device, LINE_OUT | SPEAKER | HEADPHONES);
                if pin_capabilities & PIN_CAN_OUTPUT == 0 || !connected || !plays_sound {
                    continue;
                }
                let Some(path) = shortest_path_to_converter(&widgets, pin_index) else {
                    continue;
                };
                self.open_path(group, &widgets, &path, stream_tag, format)?;

                let drives_headphones = output_device == HEADPHONES && pin_capabilities & PIN_DRIVES_HEADPHONES != 0;
                let drive = if drives_headphones { PIN_HEADPHONE_DRIVE_ON } else { 0 };
                self.command(pin.node, SET_PIN_CONTROL, PIN_OUTPUT_ON | drive)?;
                if pin_capabilities & PIN_HAS_EXTERNAL_AMPLIFIER != 0 {
                    self.command(pin.node, SET_EXTERNAL_AMPLIFIER, EXTERNAL_AMPLIFIER_ON)?;
                }
                pins.push(pin.node);
            }
        }
        Some(CodecOutputs { vendor_id, pins })
    }

    fn command(&mut self, node: u32, verb: u32, payload: u32) -> Option<u32> {
        (self.ask)(self.address << 28 | node << 20 | verb << 8 | payload)
    }

    fn wide_command(&mut self, node: u32, verb: u32, payload: u32) -> Option<u32> {
        (self.ask)(self.address << 28 | node << 20 | verb << 16 | payload)
    }

    fn parameter(&mut self, node: u32, parameter: u32) -> Option<u32> {
        self.command(node, GET_PARAMETER, parameter)
    }

    fn children(&mut self, node: u32) -> Option<core::ops::Range<u32>> {
        let answer = self.parameter(node, CHILD_NODES)?;
        let first = answer >> 16 & 0xFF;
        Some(first..first + (answer & 0xFF))
    }

    fn power_up(&mut self, group: u32) -> Option<()> {
        self.command(group, SET_POWER_STATE, 0)?;
        for _ in 0..200 {
            let actual_state = self.command(group, GET_POWER_STATE, 0)? >> 4 & 0xF;
            if actual_state == 0 {
                break;
            }
            boot::stall(Duration::from_millis(1));
        }
        Some(())
    }

    fn read_widgets(&mut self, group: u32) -> Option<Vec<Widget>> {
        let mut widgets = Vec::new();
        for node in self.children(group)? {
            let capabilities = self.parameter(node, WIDGET_CAPABILITIES)?;
            let kind = match capabilities >> 20 & 0xF {
                0 => WidgetKind::Converter,
                2 => WidgetKind::Mixer,
                3 => WidgetKind::Selector,
                4 => WidgetKind::Pin,
                _ => WidgetKind::Other,
            };
            let inputs = if capabilities & HAS_CONNECTIONS != 0 { self.read_inputs(node)? } else { Vec::new() };
            widgets.push(Widget { node, capabilities, kind, inputs });
        }
        Some(widgets)
    }

    fn read_inputs(&mut self, node: u32) -> Option<Vec<u32>> {
        let description = self.parameter(node, CONNECTION_COUNT)?;
        let entry_count = description & 0x7F;
        let entry_bits = if description & 0x80 != 0 { 16 } else { 8 };
        let entries_per_answer = 32 / entry_bits;
        let range_flag = 1 << (entry_bits - 1);
        let mut inputs: Vec<u32> = Vec::new();
        let mut answer = 0;
        for entry_index in 0..entry_count {
            let place = entry_index % entries_per_answer;
            if place == 0 {
                answer = self.command(node, GET_CONNECTION_LIST, entry_index)?;
            }
            let entry = answer >> (place * entry_bits) & ((1 << entry_bits) - 1);
            let input = entry & !range_flag;
            match inputs.last() {
                Some(previous) if entry & range_flag != 0 => inputs.extend(*previous + 1..=input),
                _ => inputs.push(input),
            }
        }
        Some(inputs)
    }

    fn open_path(
        &mut self,
        group: u32,
        widgets: &[Widget],
        path: &[PathStep],
        stream_tag: u32,
        format: u32,
    ) -> Option<()> {
        for step in path {
            let widget = &widgets[step.widget_index];
            match widget.kind {
                WidgetKind::Converter => {
                    self.wide_command(widget.node, SET_FORMAT, format)?;
                    self.command(widget.node, SET_STREAM, stream_tag << 4)?;
                }
                WidgetKind::Mixer => {}
                _ if widget.inputs.len() > 1 => {
                    self.command(widget.node, SELECT_CONNECTION, step.input_index as u32)?;
                }
                _ => {}
            }
            let amplifies_inputs = matches!(widget.kind, WidgetKind::Mixer | WidgetKind::Selector);
            if widget.capabilities & HAS_INPUT_AMPLIFIER != 0 && amplifies_inputs {
                let gain = self.unity_gain(group, widget, INPUT_AMPLIFIER)?;
                for input_index in 0..widget.inputs.len().min(16) {
                    let setting = if input_index == step.input_index { gain } else { MUTED };
                    let payload = AMPLIFY_INPUT | BOTH_CHANNELS | (input_index as u32) << 8 | setting;
                    self.wide_command(widget.node, SET_AMPLIFIER, payload)?;
                }
            }
            if widget.capabilities & HAS_OUTPUT_AMPLIFIER != 0 {
                let gain = self.unity_gain(group, widget, OUTPUT_AMPLIFIER)?;
                self.wide_command(widget.node, SET_AMPLIFIER, AMPLIFY_OUTPUT | BOTH_CHANNELS | gain)?;
            }
        }
        Some(())
    }

    fn unity_gain(&mut self, group: u32, widget: &Widget, amplifier: u32) -> Option<u32> {
        let described_by = if widget.capabilities & OVERRIDES_AMPLIFIER != 0 { widget.node } else { group };
        let description = self.parameter(described_by, amplifier)?;
        let unity_step = description & 0x7F;
        let highest_step = description >> 8 & 0x7F;
        Some(unity_step.min(highest_step))
    }
}

fn shortest_path_to_converter(widgets: &[Widget], pin_index: usize) -> Option<Vec<PathStep>> {
    (1..=LONGEST_PATH).find_map(|steps_left| path_to_converter(widgets, pin_index, steps_left))
}

fn path_to_converter(widgets: &[Widget], widget_index: usize, steps_left: usize) -> Option<Vec<PathStep>> {
    let widget = &widgets[widget_index];
    if steps_left == 0 {
        return None;
    }
    for (input_index, input) in widget.inputs.iter().enumerate() {
        let Some(source_index) = widgets.iter().position(|candidate| candidate.node == *input) else {
            continue;
        };
        let source = &widgets[source_index];
        let rest = match source.kind {
            WidgetKind::Converter if source.capabilities & IS_DIGITAL == 0 => {
                Some(Vec::from([PathStep { widget_index: source_index, input_index: 0 }]))
            }
            WidgetKind::Mixer | WidgetKind::Selector => path_to_converter(widgets, source_index, steps_left - 1),
            _ => None,
        };
        if let Some(mut path) = rest {
            path.push(PathStep { widget_index, input_index });
            return Some(path);
        }
    }
    None
}
