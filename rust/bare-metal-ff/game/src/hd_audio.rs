use alloc::format;
use alloc::string::String;
use alloc::vec::Vec;
use core::arch::asm;
use core::time::Duration;

use uefi::boot;

use crate::hd_codec::{Codec, CodecOutputs};
use crate::pci::{PciDevice, SharedMemory};
use crate::synthesizer::Synthesizer;

const PCI_VENDOR: u32 = 0x00;
const PCI_CLASS: u32 = 0x08;
const PCI_REGISTER_BASE: u32 = 0x10;
const PCI_INTEL_TRAFFIC_CLASS: u32 = 0x44;
const PCI_INTEL_CLOCK_GATING: u32 = 0x48;
const HD_AUDIO_CLASS: u32 = 0x0403;
const SIGNAL_PROCESSOR_AUDIO_CLASS: u32 = 0x0401;
const INTEL: u32 = 0x8086;
const TRAFFIC_CLASS_BITS: u32 = 0x07;
const LINK_CLOCK_GATING: u32 = 1 << 6;

const CAPABILITIES: u32 = 0x00;
const GLOBAL_CONTROL: u32 = 0x08;
const CODECS_PRESENT: u32 = 0x0E;
const EXTENDED_CAPABILITIES: u32 = 0x14;
const INTERRUPT_CONTROL: u32 = 0x20;
const COMMANDS_BASE: u32 = 0x40;
const COMMANDS_WRITE_POINTER: u32 = 0x48;
const COMMANDS_READ_POINTER: u32 = 0x4A;
const COMMANDS_CONTROL: u32 = 0x4C;
const COMMANDS_SIZE: u32 = 0x4E;
const ANSWERS_BASE: u32 = 0x50;
const ANSWERS_WRITE_POINTER: u32 = 0x58;
const ANSWERS_INTERRUPT_COUNT: u32 = 0x5A;
const ANSWERS_CONTROL: u32 = 0x5C;
const ANSWERS_STATUS: u32 = 0x5D;
const ANSWERS_SIZE: u32 = 0x5E;
const FIRST_STREAM: u32 = 0x80;
const STREAM_SPACING: u32 = 0x20;

const STREAM_CONTROL: u32 = 0x00;
const STREAM_POSITION: u32 = 0x04;
const STREAM_RING_BYTES: u32 = 0x08;
const STREAM_LAST_BUFFER: u32 = 0x0C;
const STREAM_FORMAT: u32 = 0x12;
const STREAM_BUFFER_LIST: u32 = 0x18;

const OUT_OF_RESET: u32 = 1;
const POINTER_RESET: u16 = 1 << 15;
const COMMANDS_RUN: u8 = 0x02;
const ANSWERS_RUN: u8 = 0x03;
const ANSWERS_SEEN: u8 = 0x05;
const RING_OF_256: u8 = 0x02;
const STREAM_RESET: u32 = 1 << 0;
const STREAM_RUN: u32 = 1 << 1;
const STREAM_TAG: u32 = 1;
const STREAM_TAG_SHIFT: u32 = 20;
const STEREO_16_BIT_48_KHZ: u16 = 0x0011;
const PROCESSING_PIPE_CAPABILITY: u32 = 3;
const PROCESSING_PIPE_BITS: u32 = 0b11 << 30;

const RING_ENTRIES: usize = 256;
const COMMANDS_OFFSET: usize = 0;
const BUFFER_LIST_OFFSET: usize = 1024;
const ANSWERS_OFFSET: usize = 2048;
const SAMPLES_OFFSET: usize = 4096;
const SHARED_PAGES: usize = 16;
const CACHE_LINE: usize = 64;

const BUFFER_COUNT: usize = 32;
const FRAMES_PER_BUFFER: usize = 480;
const BYTES_PER_BUFFER: usize = FRAMES_PER_BUFFER * 4;
const BUFFERS_AHEAD: usize = 7;

#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Debug)]
pub enum HdAudioProblem {
    NoController,
    ControllerSilent,
    NoCodec,
    NoAnalogOutput,
    StreamStuck,
}

impl HdAudioProblem {
    pub fn message(self) -> &'static str {
        match self {
            HdAudioProblem::NoController => "no HD audio chip found",
            HdAudioProblem::ControllerSilent => "HD audio chip did not start",
            HdAudioProblem::NoCodec => "no sound codec answered",
            HdAudioProblem::NoAnalogOutput => "no speaker or headphone output",
            HdAudioProblem::StreamStuck => "HD audio stream did not move",
        }
    }
}

pub struct HdAudio {
    memory: SharedMemory,
    device: PciDevice,
    stream: u32,
    command_index: usize,
    answer_index: usize,
    next_buffer: usize,
    last_playing: usize,
    outputs: Vec<CodecOutputs>,
}

impl HdAudio {
    pub fn enable(synthesizer: &mut Synthesizer) -> Result<Self, HdAudioProblem> {
        let mut problem = HdAudioProblem::NoController;
        for device in PciDevice::all().into_iter().filter(is_hd_audio) {
            match Self::start(device, synthesizer) {
                Ok(card) => return Ok(card),
                Err(device_problem) => problem = problem.max(device_problem),
            }
        }
        Err(problem)
    }

    pub fn description(&self) -> String {
        let pin_count: usize = self.outputs.iter().map(|codec| codec.pins.len()).sum();
        let codec_names: Vec<String> =
            self.outputs.iter().map(|codec| format!("{:08X}", codec.vendor_id)).collect();
        format!("codec {}, outputs: {pin_count}", codec_names.join(" "))
    }

    fn start(device: PciDevice, synthesizer: &mut Synthesizer) -> Result<Self, HdAudioProblem> {
        device.enable();
        let capabilities = device.read16(CAPABILITIES);
        let input_streams = u32::from(capabilities >> 8 & 0xF);
        let output_streams = capabilities >> 12 & 0xF;
        if capabilities == u16::MAX || output_streams == 0 {
            return Err(HdAudioProblem::ControllerSilent);
        }
        let memory = device.share_memory(SHARED_PAGES).ok_or(HdAudioProblem::ControllerSilent)?;
        let mut card = Self {
            memory,
            device,
            stream: FIRST_STREAM + input_streams * STREAM_SPACING,
            command_index: 0,
            answer_index: 0,
            next_buffer: 0,
            last_playing: 0,
            outputs: Vec::new(),
        };
        if !card.reset_controller() {
            return Err(HdAudioProblem::ControllerSilent);
        }
        if !wait_until(|| card.device.read16(CODECS_PRESENT) != 0) {
            return Err(HdAudioProblem::NoCodec);
        }
        let codecs_present = card.device.read16(CODECS_PRESENT);
        card.start_command_rings();
        card.prepare_stream();

        let mut any_codec_answered = false;
        for address in (0..15).filter(|address| codecs_present & 1 << address != 0) {
            let mut codec = Codec::new(address, |command| card.ask_codec(command));
            if let Some(outputs) = codec.route_stream_to_outputs(STREAM_TAG, STEREO_16_BIT_48_KHZ.into()) {
                any_codec_answered = true;
                if !outputs.pins.is_empty() {
                    card.outputs.push(outputs);
                }
            }
        }
        if card.outputs.is_empty() {
            let silent = !any_codec_answered;
            return Err(if silent { HdAudioProblem::NoCodec } else { HdAudioProblem::NoAnalogOutput });
        }

        for _ in 0..BUFFERS_AHEAD {
            card.fill_next_buffer(synthesizer);
        }
        let stream_tag = STREAM_TAG << STREAM_TAG_SHIFT;
        card.device.write32(card.stream + STREAM_CONTROL, stream_tag | STREAM_RUN);
        if !wait_until(|| card.device.read32(card.stream + STREAM_POSITION) != 0) {
            return Err(HdAudioProblem::StreamStuck);
        }
        Ok(card)
    }

    fn reset_controller(&self) -> bool {
        let device = &self.device;
        let is_intel = device.read_configuration(PCI_VENDOR) & 0xFFFF == INTEL;
        let has_extended_capabilities = device.read16(EXTENDED_CAPABILITIES) != 0;
        let gates_link_clock = is_intel && has_extended_capabilities;
        if is_intel {
            let traffic_class = device.read_configuration(PCI_INTEL_TRAFFIC_CLASS);
            device.write_configuration(PCI_INTEL_TRAFFIC_CLASS, traffic_class & !TRAFFIC_CLASS_BITS);
        }
        let clock_gating = device.read_configuration(PCI_INTEL_CLOCK_GATING);
        if gates_link_clock {
            device.write_configuration(PCI_INTEL_CLOCK_GATING, clock_gating & !LINK_CLOCK_GATING);
        }

        let control = device.read32(GLOBAL_CONTROL);
        device.write32(GLOBAL_CONTROL, control & !OUT_OF_RESET);
        let entered_reset = wait_until(|| device.read32(GLOBAL_CONTROL) & OUT_OF_RESET == 0);
        boot::stall(Duration::from_millis(1));
        device.write32(GLOBAL_CONTROL, OUT_OF_RESET);
        let left_reset = wait_until(|| device.read32(GLOBAL_CONTROL) & OUT_OF_RESET != 0);
        boot::stall(Duration::from_millis(2));

        if gates_link_clock {
            device.write_configuration(PCI_INTEL_CLOCK_GATING, clock_gating);
        }
        device.write32(INTERRUPT_CONTROL, 0);
        if is_intel {
            self.bypass_signal_processor();
        }
        entered_reset && left_reset
    }

    fn bypass_signal_processor(&self) {
        let mut capability = u32::from(self.device.read16(EXTENDED_CAPABILITIES));
        for _ in 0..16 {
            if capability == 0 || capability == 0xFFFF {
                return;
            }
            let header = self.device.read32(capability);
            if header >> 16 & 0xFFF == PROCESSING_PIPE_CAPABILITY {
                let control = self.device.read32(capability + 4);
                self.device.write32(capability + 4, control & !PROCESSING_PIPE_BITS);
                return;
            }
            capability = header & 0xFFFF;
        }
    }

    fn start_command_rings(&self) {
        let device = &self.device;
        device.write8(COMMANDS_CONTROL, 0);
        device.write8(ANSWERS_CONTROL, 0);
        wait_until(|| device.read8(COMMANDS_CONTROL) & COMMANDS_RUN == 0);
        wait_until(|| device.read8(ANSWERS_CONTROL) & COMMANDS_RUN == 0);
        self.write_address(COMMANDS_BASE, COMMANDS_OFFSET);
        self.write_address(ANSWERS_BASE, ANSWERS_OFFSET);
        device.write8(COMMANDS_SIZE, RING_OF_256);
        device.write8(ANSWERS_SIZE, RING_OF_256);

        device.write16(COMMANDS_WRITE_POINTER, 0);
        device.write16(COMMANDS_READ_POINTER, POINTER_RESET);
        boot::stall(Duration::from_micros(100));
        device.write16(COMMANDS_READ_POINTER, 0);
        boot::stall(Duration::from_micros(100));
        device.write16(ANSWERS_WRITE_POINTER, POINTER_RESET);
        device.write16(ANSWERS_INTERRUPT_COUNT, 1);
        device.write8(ANSWERS_STATUS, ANSWERS_SEEN);
        device.write8(COMMANDS_CONTROL, COMMANDS_RUN);
        device.write8(ANSWERS_CONTROL, ANSWERS_RUN);
    }

    fn write_address(&self, register: u32, offset: usize) {
        let address = self.memory.device_address + offset as u64;
        self.device.write32(register, address as u32);
        self.device.write32(register + 4, (address >> 32) as u32);
    }

    fn ask_codec(&mut self, command: u32) -> Option<u32> {
        self.command_index = (self.command_index + 1) % RING_ENTRIES;
        let command_offset = COMMANDS_OFFSET + self.command_index * 4;
        self.write_shared(command_offset, command);
        self.flush_cache(command_offset, 4);
        self.device.write16(COMMANDS_WRITE_POINTER, self.command_index as u16);

        let mut patience = 2000;
        loop {
            while usize::from(self.device.read16(ANSWERS_WRITE_POINTER)) % RING_ENTRIES == self.answer_index {
                patience -= 1;
                if patience == 0 {
                    return None;
                }
                boot::stall(Duration::from_micros(10));
            }
            self.answer_index = (self.answer_index + 1) % RING_ENTRIES;
            let answer_offset = ANSWERS_OFFSET + self.answer_index * 8;
            self.flush_cache(answer_offset, 8);
            let answer = self.read_shared(answer_offset);
            let origin = self.read_shared(answer_offset + 4);
            self.device.write8(ANSWERS_STATUS, ANSWERS_SEEN);
            let unsolicited = origin & 0x10 != 0;
            if !unsolicited && origin & 0xF == command >> 28 {
                return Some(answer);
            }
        }
    }

    fn prepare_stream(&self) {
        let device = &self.device;
        let control = self.stream + STREAM_CONTROL;
        device.write32(control, 0);
        wait_until(|| device.read32(control) & STREAM_RUN == 0);
        device.write32(control, STREAM_RESET);
        wait_until(|| device.read32(control) & STREAM_RESET != 0);
        device.write32(control, 0);
        wait_until(|| device.read32(control) & STREAM_RESET == 0);

        for buffer in 0..BUFFER_COUNT {
            let entry = BUFFER_LIST_OFFSET + buffer * 16;
            let address = self.memory.device_address + sample_offset(buffer) as u64;
            self.write_shared(entry, address as u32);
            self.write_shared(entry + 4, (address >> 32) as u32);
            self.write_shared(entry + 8, BYTES_PER_BUFFER as u32);
            self.write_shared(entry + 12, 0);
        }
        self.flush_cache(BUFFER_LIST_OFFSET, BUFFER_COUNT * 16);
        self.flush_cache(SAMPLES_OFFSET, BUFFER_COUNT * BYTES_PER_BUFFER);

        device.write32(control, STREAM_TAG << STREAM_TAG_SHIFT);
        device.write32(self.stream + STREAM_RING_BYTES, (BUFFER_COUNT * BYTES_PER_BUFFER) as u32);
        device.write16(self.stream + STREAM_LAST_BUFFER, BUFFER_COUNT as u16 - 1);
        device.write16(self.stream + STREAM_FORMAT, STEREO_16_BIT_48_KHZ);
        self.write_address(self.stream + STREAM_BUFFER_LIST, BUFFER_LIST_OFFSET);
    }

    pub fn refill(&mut self, synthesizer: &mut Synthesizer) {
        let position = self.device.read32(self.stream + STREAM_POSITION) as usize;
        let playing = position / BYTES_PER_BUFFER % BUFFER_COUNT;
        while self.last_playing != playing {
            self.write_buffer(self.last_playing, || 0);
            self.last_playing = (self.last_playing + 1) % BUFFER_COUNT;
        }
        let mut buffers_ahead = (self.next_buffer + BUFFER_COUNT - playing) % BUFFER_COUNT;
        if buffers_ahead == 0 || buffers_ahead > BUFFERS_AHEAD {
            self.next_buffer = (playing + 1) % BUFFER_COUNT;
            buffers_ahead = 1;
        }
        for _ in buffers_ahead..BUFFERS_AHEAD {
            self.fill_next_buffer(synthesizer);
        }
    }

    fn fill_next_buffer(&mut self, synthesizer: &mut Synthesizer) {
        self.write_buffer(self.next_buffer, || synthesizer.next_sample() / 2);
        self.next_buffer = (self.next_buffer + 1) % BUFFER_COUNT;
    }

    fn write_buffer(&self, buffer: usize, mut next_sample: impl FnMut() -> i16) {
        let start = sample_offset(buffer);
        for frame in 0..FRAMES_PER_BUFFER {
            let sample = u32::from(next_sample() as u16);
            self.write_shared(start + frame * 4, sample << 16 | sample);
        }
        self.flush_cache(start, BYTES_PER_BUFFER);
    }

    fn write_shared(&self, offset: usize, value: u32) {
        unsafe { self.memory.host_address.add(offset).cast::<u32>().write_volatile(value) };
    }

    fn read_shared(&self, offset: usize) -> u32 {
        unsafe { self.memory.host_address.add(offset).cast::<u32>().read_volatile() }
    }

    fn flush_cache(&self, offset: usize, length: usize) {
        for line in (offset / CACHE_LINE * CACHE_LINE..offset + length).step_by(CACHE_LINE) {
            let address = unsafe { self.memory.host_address.add(line) };
            unsafe { asm!("clflush [{}]", in(reg) address, options(nostack, preserves_flags)) };
        }
        unsafe { asm!("mfence", options(nostack, preserves_flags)) };
    }
}

impl Drop for HdAudio {
    fn drop(&mut self) {
        let device = &self.device;
        let control = self.stream + STREAM_CONTROL;
        device.write32(control, 0);
        wait_until(|| device.read32(control) & STREAM_RUN == 0);
        device.write8(COMMANDS_CONTROL, 0);
        device.write8(ANSWERS_CONTROL, 0);
        wait_until(|| device.read8(ANSWERS_CONTROL) & COMMANDS_RUN == 0);
        let global_control = device.read32(GLOBAL_CONTROL);
        device.write32(GLOBAL_CONTROL, global_control & !OUT_OF_RESET);
        wait_until(|| device.read32(GLOBAL_CONTROL) & OUT_OF_RESET == 0);
    }
}

fn is_hd_audio(device: &PciDevice) -> bool {
    let is_intel = device.read_configuration(PCI_VENDOR) & 0xFFFF == INTEL;
    let has_memory_registers = device.read_configuration(PCI_REGISTER_BASE) & 1 == 0;
    match device.read_configuration(PCI_CLASS) >> 16 {
        HD_AUDIO_CLASS => has_memory_registers,
        SIGNAL_PROCESSOR_AUDIO_CLASS => is_intel && has_memory_registers,
        _ => false,
    }
}

fn sample_offset(buffer: usize) -> usize {
    SAMPLES_OFFSET + buffer * BYTES_PER_BUFFER
}

fn wait_until(condition: impl Fn() -> bool) -> bool {
    for _ in 0..1000 {
        if condition() {
            return true;
        }
        boot::stall(Duration::from_micros(100));
    }
    false
}
