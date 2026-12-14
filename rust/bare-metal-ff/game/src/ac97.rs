use core::ptr::NonNull;
use core::time::Duration;

use uefi::boot::{self, AllocateType, MemoryType, Tpl};

use crate::ports::{read_byte, read_long, write_byte, write_long, write_word};
use crate::synthesizer::Synthesizer;

const PCI_ADDRESS_PORT: u16 = 0xCF8;
const PCI_DATA_PORT: u16 = 0xCFC;
const PCI_COMMAND: u32 = 0x04;
const PCI_CLASS: u32 = 0x08;
const PCI_MIXER_BASE: u32 = 0x10;
const PCI_BUS_MASTER_BASE: u32 = 0x14;
const PORTS_AND_BUS_MASTERING: u32 = 0x05;
const AC97_AUDIO_CLASS: u32 = 0x0401;
const INTEL: u32 = 0x8086;

const MIXER_RESET: u16 = 0x00;
const MIXER_MASTER_VOLUME: u16 = 0x02;
const MIXER_PCM_VOLUME: u16 = 0x18;
const FULL_VOLUME: u16 = 0x0000;
const PCM_UNITY_GAIN: u16 = 0x0808;

const OUTPUT_DESCRIPTOR_BASE: u16 = 0x10;
const OUTPUT_CURRENT_INDEX: u16 = 0x14;
const OUTPUT_LAST_VALID_INDEX: u16 = 0x15;
const OUTPUT_CONTROL: u16 = 0x1B;
const GLOBAL_CONTROL: u16 = 0x2C;
const GLOBAL_STATUS: u16 = 0x30;
const OUTPUT_RUN: u8 = 0x01;
const OUTPUT_RESET: u8 = 0x02;
const LEAVE_COLD_RESET: u32 = 0x02;
const PRIMARY_CODEC_READY: u32 = 0x100;

const PAGE_COUNT: usize = 16;
const DESCRIPTOR_COUNT: usize = 32;
const DESCRIPTOR_TABLE_BYTES: usize = DESCRIPTOR_COUNT * 8;
const FRAMES_PER_BUFFER: usize = 480;
const SAMPLES_PER_BUFFER: usize = FRAMES_PER_BUFFER * 2;
const BUFFERS_AHEAD: usize = 7;

pub struct Ac97 {
    bus_master: u16,
    memory: NonNull<u8>,
    next_buffer: usize,
}

impl Ac97 {
    pub fn enable(synthesizer: &mut Synthesizer) -> Option<Self> {
        let (mixer, bus_master) = find_controller()?;
        write_long(bus_master + GLOBAL_CONTROL, LEAVE_COLD_RESET);
        if !wait_until(|| read_long(bus_master + GLOBAL_STATUS) & PRIMARY_CODEC_READY != 0) {
            return None;
        }
        write_word(mixer + MIXER_RESET, 1);
        boot::stall(Duration::from_millis(1));
        write_word(mixer + MIXER_MASTER_VOLUME, FULL_VOLUME);
        write_word(mixer + MIXER_PCM_VOLUME, PCM_UNITY_GAIN);

        write_byte(bus_master + OUTPUT_CONTROL, OUTPUT_RESET);
        if !wait_until(|| read_byte(bus_master + OUTPUT_CONTROL) & OUTPUT_RESET == 0) {
            return None;
        }
        let below_four_gigabytes = AllocateType::MaxAddress(0xFFFF_FFFF);
        let memory = boot::allocate_pages(below_four_gigabytes, MemoryType::LOADER_DATA, PAGE_COUNT).ok()?;
        let mut card = Self { bus_master, memory, next_buffer: 0 };
        card.write_descriptors();
        write_long(bus_master + OUTPUT_DESCRIPTOR_BASE, memory.as_ptr() as usize as u32);
        for _ in 0..BUFFERS_AHEAD {
            card.fill_next_buffer(synthesizer);
        }
        write_byte(bus_master + OUTPUT_CONTROL, OUTPUT_RUN);
        Some(card)
    }

    pub fn refill(&mut self, synthesizer: &mut Synthesizer) {
        let playing = read_byte(self.bus_master + OUTPUT_CURRENT_INDEX) as usize % DESCRIPTOR_COUNT;
        let buffers_ahead = (self.next_buffer + DESCRIPTOR_COUNT - playing) % DESCRIPTOR_COUNT;
        for _ in buffers_ahead..BUFFERS_AHEAD {
            self.fill_next_buffer(synthesizer);
        }
    }

    fn buffer_start(&self, buffer: usize) -> *mut u8 {
        unsafe { self.memory.as_ptr().add(DESCRIPTOR_TABLE_BYTES + buffer * SAMPLES_PER_BUFFER * 2) }
    }

    fn write_descriptors(&mut self) {
        for buffer in 0..DESCRIPTOR_COUNT {
            let descriptor = unsafe { self.memory.as_ptr().add(buffer * 8).cast::<u32>() };
            let address = self.buffer_start(buffer) as usize as u32;
            unsafe {
                descriptor.write_volatile(address);
                descriptor.add(1).write_volatile(SAMPLES_PER_BUFFER as u32);
            }
        }
    }

    fn fill_next_buffer(&mut self, synthesizer: &mut Synthesizer) {
        let samples = self.buffer_start(self.next_buffer).cast::<i16>();
        for frame in 0..FRAMES_PER_BUFFER {
            let sample = synthesizer.next_sample();
            unsafe {
                samples.add(frame * 2).write_volatile(sample);
                samples.add(frame * 2 + 1).write_volatile(sample);
            }
        }
        write_byte(self.bus_master + OUTPUT_LAST_VALID_INDEX, self.next_buffer as u8);
        self.next_buffer = (self.next_buffer + 1) % DESCRIPTOR_COUNT;
    }
}

impl Drop for Ac97 {
    fn drop(&mut self) {
        let control_port = self.bus_master + OUTPUT_CONTROL;
        write_byte(control_port, 0);
        boot::stall(Duration::from_millis(1));
        write_byte(control_port, OUTPUT_RESET);
        if wait_until(|| read_byte(control_port) & OUTPUT_RESET == 0) {
            let _ = unsafe { boot::free_pages(self.memory, PAGE_COUNT) };
        }
    }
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

fn select_configuration(device: u32, register: u32) {
    write_long(PCI_ADDRESS_PORT, 0x8000_0000 | device << 8 | register);
}

fn read_configuration(device: u32, register: u32) -> u32 {
    select_configuration(device, register);
    read_long(PCI_DATA_PORT)
}

fn find_controller() -> Option<(u16, u16)> {
    let _firmware_paused = unsafe { boot::raise_tpl(Tpl::NOTIFY) };
    let functions_on_chipset_bus = 256;
    let device = (0..functions_on_chipset_bus).find(|device| {
        read_configuration(*device, 0) & 0xFFFF == INTEL
            && read_configuration(*device, PCI_CLASS) >> 16 == AC97_AUDIO_CLASS
    })?;
    let mixer_base = read_configuration(device, PCI_MIXER_BASE);
    let bus_master_base = read_configuration(device, PCI_BUS_MASTER_BASE);
    let uses_ports = |base: u32| base & 1 != 0 && base & 0xFFFC != 0;
    if !uses_ports(mixer_base) || !uses_ports(bus_master_base) {
        return None;
    }
    let command = read_configuration(device, PCI_COMMAND) & 0xFFFF;
    select_configuration(device, PCI_COMMAND);
    write_long(PCI_DATA_PORT, command | PORTS_AND_BUS_MASTERING);
    Some(((mixer_base & 0xFFFC) as u16, (bus_master_base & 0xFFFC) as u16))
}
