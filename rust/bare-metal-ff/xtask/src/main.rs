mod iso;

use std::env;
use std::fs;
use std::io::{Cursor, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, ExitCode};

const SECTOR_SIZE: usize = 512;
const DISK_SECTORS: usize = 64 * 1024 * 1024 / SECTOR_SIZE;
const PARTITION_FIRST_SECTOR: usize = 2048;
const PARTITION_ENTRY_COUNT: usize = 128;
const PARTITION_ENTRY_SIZE: usize = 128;
const PARTITION_TABLE_SECTORS: usize = PARTITION_ENTRY_COUNT * PARTITION_ENTRY_SIZE / SECTOR_SIZE;
const EFI_SYSTEM_PARTITION_TYPE: [u8; 16] = [
    0x28, 0x73, 0x2A, 0xC1, 0x1F, 0xF8, 0xD2, 0x11, 0xBA, 0x4B, 0x00, 0xA0, 0xC9, 0x3E, 0xC9, 0x3B,
];
const DISK_GUID: [u8; 16] = [
    0x46, 0x46, 0x19, 0x92, 0xBA, 0x5E, 0x4D, 0x45, 0x8A, 0x11, 0x0F, 0xF1, 0x6E, 0x7A, 0x1B, 0x01,
];
const PARTITION_GUID: [u8; 16] = [
    0x46, 0x46, 0x19, 0x92, 0xBA, 0x5E, 0x4D, 0x45, 0x8A, 0x11, 0x0F, 0xF1, 0x6E, 0x7A, 0x1B, 0x02,
];
const VIRTUALBOX_DISK_UUID: &str = "46461992-ba5e-4d45-8a11-0ff16e7a1b03";
const VIRTUALBOX_MANAGE: &str = r"C:\Program Files\Oracle\VirtualBox\VBoxManage.exe";

fn workspace_root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).parent().unwrap().to_path_buf()
}

fn build_game(root: &Path) -> Result<PathBuf, String> {
    let cargo = env::var("CARGO").unwrap_or_else(|_| "cargo".into());
    let status = Command::new(cargo)
        .current_dir(root)
        .args(["build", "-p", "bare-metal-ff", "--target", "x86_64-unknown-uefi", "--release"])
        .status()
        .map_err(|error| format!("cannot start cargo: {error}"))?;
    if !status.success() {
        return Err("game build failed".into());
    }
    Ok(root.join("target/x86_64-unknown-uefi/release/bare-metal-ff.efi"))
}

fn fill_esp_folder(root: &Path, efi_binary: &[u8]) -> Result<PathBuf, String> {
    let boot_directory = root.join("esp/EFI/BOOT");
    fs::create_dir_all(&boot_directory).map_err(|error| error.to_string())?;
    let boot_file = boot_directory.join("BOOTX64.EFI");
    fs::write(&boot_file, efi_binary).map_err(|error| error.to_string())?;
    Ok(boot_file)
}

fn crc32(bytes: &[u8]) -> u32 {
    let mut crc = 0xFFFF_FFFFu32;
    for &byte in bytes {
        crc ^= byte as u32;
        for _ in 0..8 {
            crc = if crc & 1 != 0 { (crc >> 1) ^ 0xEDB8_8320 } else { crc >> 1 };
        }
    }
    !crc
}

fn last_usable_sector() -> usize {
    DISK_SECTORS - 2 - PARTITION_TABLE_SECTORS
}

fn format_fat32_partition(efi_binary: &[u8], sector_count: usize) -> Result<Vec<u8>, String> {
    let options = fatfs::FormatVolumeOptions::new()
        .fat_type(fatfs::FatType::Fat32)
        .bytes_per_cluster(SECTOR_SIZE as u32)
        .volume_label(*b"FIGHTFINAL ");
    format_fat_volume_with_boot_file(efi_binary, sector_count * SECTOR_SIZE, options)
}

fn format_fat_volume_with_boot_file(
    efi_binary: &[u8],
    volume_bytes: usize,
    options: fatfs::FormatVolumeOptions,
) -> Result<Vec<u8>, String> {
    let mut partition = Cursor::new(vec![0u8; volume_bytes]);
    fatfs::format_volume(&mut partition, options).map_err(|error| format!("format: {error}"))?;
    {
        let file_system = fatfs::FileSystem::new(&mut partition, fatfs::FsOptions::new())
            .map_err(|error| format!("mount: {error}"))?;
        let boot_directory = file_system
            .root_dir()
            .create_dir("EFI")
            .and_then(|efi| efi.create_dir("BOOT"))
            .map_err(|error| format!("mkdir: {error}"))?;
        let mut boot_file = boot_directory
            .create_file("BOOTX64.EFI")
            .map_err(|error| format!("create: {error}"))?;
        boot_file.truncate().map_err(|error| error.to_string())?;
        boot_file.write_all(efi_binary).map_err(|error| format!("write: {error}"))?;
        boot_file.flush().map_err(|error| error.to_string())?;
    }
    Ok(partition.into_inner())
}

fn partition_entries(partition_last_sector: usize) -> Vec<u8> {
    let mut entries = vec![0u8; PARTITION_ENTRY_COUNT * PARTITION_ENTRY_SIZE];
    entries[0..16].copy_from_slice(&EFI_SYSTEM_PARTITION_TYPE);
    entries[16..32].copy_from_slice(&PARTITION_GUID);
    entries[32..40].copy_from_slice(&(PARTITION_FIRST_SECTOR as u64).to_le_bytes());
    entries[40..48].copy_from_slice(&(partition_last_sector as u64).to_le_bytes());
    for (index, code_unit) in "EFI System".encode_utf16().enumerate() {
        entries[56 + index * 2..58 + index * 2].copy_from_slice(&code_unit.to_le_bytes());
    }
    entries
}

fn gpt_header(current_sector: usize, backup_sector: usize, entries_sector: usize, entries_crc: u32) -> [u8; SECTOR_SIZE] {
    let mut header = [0u8; SECTOR_SIZE];
    header[0..8].copy_from_slice(b"EFI PART");
    header[8..12].copy_from_slice(&0x0001_0000u32.to_le_bytes());
    header[12..16].copy_from_slice(&92u32.to_le_bytes());
    header[24..32].copy_from_slice(&(current_sector as u64).to_le_bytes());
    header[32..40].copy_from_slice(&(backup_sector as u64).to_le_bytes());
    header[40..48].copy_from_slice(&((2 + PARTITION_TABLE_SECTORS) as u64).to_le_bytes());
    header[48..56].copy_from_slice(&(last_usable_sector() as u64).to_le_bytes());
    header[56..72].copy_from_slice(&DISK_GUID);
    header[72..80].copy_from_slice(&(entries_sector as u64).to_le_bytes());
    header[80..84].copy_from_slice(&(PARTITION_ENTRY_COUNT as u32).to_le_bytes());
    header[84..88].copy_from_slice(&(PARTITION_ENTRY_SIZE as u32).to_le_bytes());
    header[88..92].copy_from_slice(&entries_crc.to_le_bytes());
    let header_crc = crc32(&header[0..92]);
    header[16..20].copy_from_slice(&header_crc.to_le_bytes());
    header
}

fn protective_mbr() -> [u8; SECTOR_SIZE] {
    let mut mbr = [0u8; SECTOR_SIZE];
    let entry = &mut mbr[446..462];
    entry[1..4].copy_from_slice(&[0x00, 0x02, 0x00]);
    entry[4] = 0xEE;
    entry[5..8].copy_from_slice(&[0xFF, 0xFF, 0xFF]);
    entry[8..12].copy_from_slice(&1u32.to_le_bytes());
    entry[12..16].copy_from_slice(&((DISK_SECTORS - 1).min(u32::MAX as usize) as u32).to_le_bytes());
    mbr[510] = 0x55;
    mbr[511] = 0xAA;
    mbr
}

fn build_disk_image(efi_binary: &[u8]) -> Result<Vec<u8>, String> {
    let partition_last_sector = last_usable_sector();
    let partition_sectors = partition_last_sector - PARTITION_FIRST_SECTOR + 1;
    let partition = format_fat32_partition(efi_binary, partition_sectors)?;

    let entries = partition_entries(partition_last_sector);
    let entries_crc = crc32(&entries);
    let backup_header_sector = DISK_SECTORS - 1;
    let backup_entries_sector = backup_header_sector - PARTITION_TABLE_SECTORS;

    let mut disk = vec![0u8; DISK_SECTORS * SECTOR_SIZE];
    let mut place = |sector: usize, bytes: &[u8]| {
        disk[sector * SECTOR_SIZE..sector * SECTOR_SIZE + bytes.len()].copy_from_slice(bytes);
    };
    place(0, &protective_mbr());
    place(1, &gpt_header(1, backup_header_sector, 2, entries_crc));
    place(2, &entries);
    place(PARTITION_FIRST_SECTOR, &partition);
    place(backup_entries_sector, &entries);
    place(backup_header_sector, &gpt_header(backup_header_sector, 1, backup_entries_sector, entries_crc));
    Ok(disk)
}

fn build_iso_boot_image(efi_binary: &[u8]) -> Result<Vec<u8>, String> {
    let mebibyte = 1024 * 1024;
    let volume_bytes = (efi_binary.len() + 2 * mebibyte).div_ceil(mebibyte) * mebibyte;
    if volume_bytes > iso::MAXIMUM_BOOT_IMAGE_BYTES {
        return Err(format!("efi binary too large for a CD boot image ({} bytes)", efi_binary.len()));
    }
    let options = fatfs::FormatVolumeOptions::new().volume_label(*b"FIGHTFINAL ");
    format_fat_volume_with_boot_file(efi_binary, volume_bytes, options)
}

fn convert_to_vdi(image_path: &Path, vdi_path: &Path) -> Result<(), String> {
    if vdi_path.exists() {
        fs::remove_file(vdi_path).map_err(|error| format!("cannot replace {}: {error}", vdi_path.display()))?;
    }
    let status = Command::new(VIRTUALBOX_MANAGE)
        .arg("convertfromraw")
        .arg(image_path)
        .arg(vdi_path)
        .args(["--format", "VDI", "--uuid", VIRTUALBOX_DISK_UUID])
        .status()
        .map_err(|error| format!("cannot start VBoxManage: {error}"))?;
    if status.success() { Ok(()) } else { Err("VBoxManage convertfromraw failed".into()) }
}

fn run() -> Result<(), String> {
    let wants_vdi = env::args().skip(1).any(|argument| argument == "vdi");
    let root = workspace_root();

    let efi_path = build_game(&root)?;
    let efi_binary = fs::read(&efi_path).map_err(|error| format!("{}: {error}", efi_path.display()))?;
    println!("efi   {} ({} KiB)", efi_path.display(), efi_binary.len() / 1024);

    let boot_file = fill_esp_folder(&root, &efi_binary)?;
    println!("esp   {}", boot_file.display());

    let image_path = root.join("ff.img");
    fs::write(&image_path, build_disk_image(&efi_binary)?).map_err(|error| error.to_string())?;
    println!("image {}", image_path.display());

    let iso_path = root.join("ff.iso");
    let iso_image = iso::build_uefi_iso(&build_iso_boot_image(&efi_binary)?)?;
    fs::write(&iso_path, iso_image).map_err(|error| error.to_string())?;
    println!("iso   {}", iso_path.display());

    if wants_vdi {
        let vdi_path = root.join("ff.vdi");
        convert_to_vdi(&image_path, &vdi_path)?;
        println!("vdi   {}", vdi_path.display());
    }
    Ok(())
}

fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            eprintln!("xtask: {message}");
            ExitCode::FAILURE
        }
    }
}
