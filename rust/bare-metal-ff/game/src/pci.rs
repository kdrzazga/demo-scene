use alloc::vec::Vec;
use core::cell::UnsafeCell;
use core::ffi::c_void;
use core::ptr;

use uefi::boot::{self, OpenProtocolAttributes, OpenProtocolParams, ScopedProtocol};
use uefi::proto::unsafe_protocol;
use uefi_raw::protocol::pci::io::{
    PciIoProtocol, PciIoProtocolAttributeOperation, PciIoProtocolAttributes, PciIoProtocolOperation,
    PciIoProtocolWidth,
};
use uefi_raw::table::boot::{AllocateType, MemoryType};

const PAGE_SIZE: usize = 4096;
const COMMAND: u32 = 0x04;
const MEMORY_AND_BUS_MASTERING: u32 = 0x06;
const REGISTER_BAR: u8 = 0;

#[repr(transparent)]
#[unsafe_protocol(PciIoProtocol::GUID)]
struct PciIo(UnsafeCell<PciIoProtocol>);

pub struct PciDevice {
    protocol: ScopedProtocol<PciIo>,
}

impl PciDevice {
    pub fn all() -> Vec<Self> {
        boot::find_handles::<PciIo>()
            .unwrap_or_default()
            .into_iter()
            .filter_map(|handle| {
                let parameters = OpenProtocolParams { handle, agent: boot::image_handle(), controller: None };
                unsafe { boot::open_protocol::<PciIo>(parameters, OpenProtocolAttributes::GetProtocol).ok() }
            })
            .map(|protocol| Self { protocol })
            .collect()
    }

    fn raw(&self) -> *mut PciIoProtocol {
        self.protocol.0.get()
    }

    pub fn enable(&self) {
        let device = self.raw();
        let wanted = PciIoProtocolAttributes::MEMORY | PciIoProtocolAttributes::BUS_MASTER;
        unsafe {
            let _ = ((*device).attributes)(device, PciIoProtocolAttributeOperation::ENABLE, wanted, ptr::null_mut());
        }
        let command = self.read_configuration(COMMAND) & 0xFFFF;
        self.write_configuration(COMMAND, command | MEMORY_AND_BUS_MASTERING);
    }

    pub fn read_configuration(&self, offset: u32) -> u32 {
        let device = self.raw();
        let mut value = u32::MAX;
        unsafe {
            let _ = ((*device).pci.read)(
                device,
                PciIoProtocolWidth::UINT32,
                offset,
                1,
                ptr::from_mut(&mut value).cast(),
            );
        }
        value
    }

    pub fn write_configuration(&self, offset: u32, value: u32) {
        let device = self.raw();
        unsafe {
            let _ =
                ((*device).pci.write)(device, PciIoProtocolWidth::UINT32, offset, 1, ptr::from_ref(&value).cast());
        }
    }

    fn read_register<T>(&self, width: PciIoProtocolWidth, offset: u32, value: &mut T) {
        let device = self.raw();
        unsafe {
            let _ =
                ((*device).mem.read)(device, width, REGISTER_BAR, offset.into(), 1, ptr::from_mut(value).cast());
        }
    }

    fn write_register<T>(&self, width: PciIoProtocolWidth, offset: u32, value: &T) {
        let device = self.raw();
        unsafe {
            let _ =
                ((*device).mem.write)(device, width, REGISTER_BAR, offset.into(), 1, ptr::from_ref(value).cast());
        }
    }

    pub fn read8(&self, offset: u32) -> u8 {
        let mut value = u8::MAX;
        self.read_register(PciIoProtocolWidth::UINT8, offset, &mut value);
        value
    }

    pub fn read16(&self, offset: u32) -> u16 {
        let mut value = u16::MAX;
        self.read_register(PciIoProtocolWidth::UINT16, offset, &mut value);
        value
    }

    pub fn read32(&self, offset: u32) -> u32 {
        let mut value = u32::MAX;
        self.read_register(PciIoProtocolWidth::UINT32, offset, &mut value);
        value
    }

    pub fn write8(&self, offset: u32, value: u8) {
        self.write_register(PciIoProtocolWidth::UINT8, offset, &value);
    }

    pub fn write16(&self, offset: u32, value: u16) {
        self.write_register(PciIoProtocolWidth::UINT16, offset, &value);
    }

    pub fn write32(&self, offset: u32, value: u32) {
        self.write_register(PciIoProtocolWidth::UINT32, offset, &value);
    }

    pub fn share_memory(&self, pages: usize) -> Option<SharedMemory> {
        let device = self.raw();
        let mut host_address: *mut c_void = ptr::null_mut();
        let allocated = unsafe {
            ((*device).allocate_buffer)(
                device,
                AllocateType::ANY_PAGES,
                MemoryType::BOOT_SERVICES_DATA,
                pages,
                &mut host_address,
                PciIoProtocolAttributes::empty(),
            )
        };
        if allocated.is_error() || host_address.is_null() {
            return None;
        }
        let mut byte_count = pages * PAGE_SIZE;
        let mut device_address = 0;
        let mut mapping = ptr::null_mut();
        let mapped = unsafe {
            ptr::write_bytes(host_address.cast::<u8>(), 0, byte_count);
            ((*device).map)(
                device,
                PciIoProtocolOperation::BUS_MASTER_COMMON_BUFFER,
                host_address,
                &mut byte_count,
                &mut device_address,
                &mut mapping,
            )
        };
        if mapped.is_error() || byte_count < pages * PAGE_SIZE {
            unsafe {
                if !mapped.is_error() {
                    let _ = ((*device).unmap)(device, mapping);
                }
                let _ = ((*device).free_buffer)(device, pages, host_address);
            }
            return None;
        }
        Some(SharedMemory { device, pages, mapping, host_address: host_address.cast(), device_address })
    }
}

pub struct SharedMemory {
    device: *mut PciIoProtocol,
    pages: usize,
    mapping: *mut c_void,
    pub host_address: *mut u8,
    pub device_address: u64,
}

impl Drop for SharedMemory {
    fn drop(&mut self) {
        unsafe {
            let _ = ((*self.device).unmap)(self.device, self.mapping);
            let _ = ((*self.device).free_buffer)(self.device, self.pages, self.host_address.cast());
        }
    }
}
