const ISO_SECTOR_SIZE: usize = 2048;
const VIRTUAL_SECTOR_SIZE: usize = 512;
const PRIMARY_DESCRIPTOR_SECTOR: usize = 16;
const BOOT_RECORD_SECTOR: usize = 17;
const TERMINATOR_SECTOR: usize = 18;
const LITTLE_ENDIAN_PATH_TABLE_SECTOR: usize = 19;
const BIG_ENDIAN_PATH_TABLE_SECTOR: usize = 20;
const ROOT_DIRECTORY_SECTOR: usize = 21;
const BOOT_CATALOG_SECTOR: usize = 22;
const BOOT_IMAGE_SECTOR: usize = 23;
const PATH_TABLE_SIZE: usize = 10;
const UEFI_PLATFORM_ID: u8 = 0xEF;
const EFI_SYSTEM_PARTITION_TYPE: u8 = 0xEF;
const ADDRESSED_BY_SECTOR_NUMBER: [u8; 3] = [0xFE, 0xFF, 0xFF];
const DISK_SIGNATURE: u32 = 0x4646_1992;
const BOOT_IMAGE_FILE_NAME: &[u8] = b"EFIBOOT.IMG;1";
const RECORDING_DATE: [u8; 7] = [126, 12, 11, 0, 0, 0, 0];
const UNSPECIFIED_DATE: &[u8; 17] = b"0000000000000000\0";

pub const MAXIMUM_BOOT_IMAGE_BYTES: usize = u16::MAX as usize * VIRTUAL_SECTOR_SIZE;

fn both_endian_u16(value: u16) -> [u8; 4] {
    let little = value.to_le_bytes();
    let big = value.to_be_bytes();
    [little[0], little[1], big[0], big[1]]
}

fn both_endian_u32(value: u32) -> [u8; 8] {
    let mut bytes = [0u8; 8];
    bytes[0..4].copy_from_slice(&value.to_le_bytes());
    bytes[4..8].copy_from_slice(&value.to_be_bytes());
    bytes
}

fn padded_text<const LENGTH: usize>(text: &str) -> [u8; LENGTH] {
    let mut field = [b' '; LENGTH];
    field[..text.len()].copy_from_slice(text.as_bytes());
    field
}

fn directory_record(name: &[u8], extent_sector: usize, data_length: usize, is_directory: bool) -> Vec<u8> {
    let unpadded_length = 33 + name.len();
    let record_length = unpadded_length + unpadded_length % 2;
    let mut record = vec![0u8; record_length];
    record[0] = record_length as u8;
    record[2..10].copy_from_slice(&both_endian_u32(extent_sector as u32));
    record[10..18].copy_from_slice(&both_endian_u32(data_length as u32));
    record[18..25].copy_from_slice(&RECORDING_DATE);
    record[25] = if is_directory { 0x02 } else { 0x00 };
    record[28..32].copy_from_slice(&both_endian_u16(1));
    record[32] = name.len() as u8;
    record[33..33 + name.len()].copy_from_slice(name);
    record
}

fn primary_volume_descriptor(total_sectors: usize) -> [u8; ISO_SECTOR_SIZE] {
    let mut descriptor = [0u8; ISO_SECTOR_SIZE];
    descriptor[0] = 1;
    descriptor[1..6].copy_from_slice(b"CD001");
    descriptor[6] = 1;
    descriptor[8..40].copy_from_slice(&padded_text::<32>(""));
    descriptor[40..72].copy_from_slice(&padded_text::<32>("FIGHTFINAL"));
    descriptor[80..88].copy_from_slice(&both_endian_u32(total_sectors as u32));
    descriptor[120..124].copy_from_slice(&both_endian_u16(1));
    descriptor[124..128].copy_from_slice(&both_endian_u16(1));
    descriptor[128..132].copy_from_slice(&both_endian_u16(ISO_SECTOR_SIZE as u16));
    descriptor[132..140].copy_from_slice(&both_endian_u32(PATH_TABLE_SIZE as u32));
    descriptor[140..144].copy_from_slice(&(LITTLE_ENDIAN_PATH_TABLE_SECTOR as u32).to_le_bytes());
    descriptor[148..152].copy_from_slice(&(BIG_ENDIAN_PATH_TABLE_SECTOR as u32).to_be_bytes());
    descriptor[156..190].copy_from_slice(&directory_record(&[0], ROOT_DIRECTORY_SECTOR, ISO_SECTOR_SIZE, true));
    descriptor[190..318].copy_from_slice(&padded_text::<128>(""));
    descriptor[318..446].copy_from_slice(&padded_text::<128>(""));
    descriptor[446..574].copy_from_slice(&padded_text::<128>(""));
    descriptor[574..702].copy_from_slice(&padded_text::<128>("BARE-METAL-FF"));
    descriptor[702..813].copy_from_slice(&padded_text::<111>(""));
    for date_offset in [813, 830, 847, 864] {
        descriptor[date_offset..date_offset + 17].copy_from_slice(UNSPECIFIED_DATE);
    }
    descriptor[881] = 1;
    descriptor
}

fn boot_record_descriptor() -> [u8; ISO_SECTOR_SIZE] {
    let mut descriptor = [0u8; ISO_SECTOR_SIZE];
    descriptor[1..6].copy_from_slice(b"CD001");
    descriptor[6] = 1;
    let boot_system = b"EL TORITO SPECIFICATION";
    descriptor[7..7 + boot_system.len()].copy_from_slice(boot_system);
    descriptor[71..75].copy_from_slice(&(BOOT_CATALOG_SECTOR as u32).to_le_bytes());
    descriptor
}

fn terminator_descriptor() -> [u8; ISO_SECTOR_SIZE] {
    let mut descriptor = [0u8; ISO_SECTOR_SIZE];
    descriptor[0] = 255;
    descriptor[1..6].copy_from_slice(b"CD001");
    descriptor[6] = 1;
    descriptor
}

fn path_table(big_endian: bool) -> [u8; PATH_TABLE_SIZE] {
    let mut table = [0u8; PATH_TABLE_SIZE];
    table[0] = 1;
    let extent = ROOT_DIRECTORY_SECTOR as u32;
    let parent = 1u16;
    if big_endian {
        table[2..6].copy_from_slice(&extent.to_be_bytes());
        table[6..8].copy_from_slice(&parent.to_be_bytes());
    } else {
        table[2..6].copy_from_slice(&extent.to_le_bytes());
        table[6..8].copy_from_slice(&parent.to_le_bytes());
    }
    table
}

fn root_directory(boot_image_bytes: usize) -> Vec<u8> {
    let mut directory = Vec::with_capacity(ISO_SECTOR_SIZE);
    directory.extend(directory_record(&[0], ROOT_DIRECTORY_SECTOR, ISO_SECTOR_SIZE, true));
    directory.extend(directory_record(&[1], ROOT_DIRECTORY_SECTOR, ISO_SECTOR_SIZE, true));
    directory.extend(directory_record(BOOT_IMAGE_FILE_NAME, BOOT_IMAGE_SECTOR, boot_image_bytes, false));
    directory
}

fn boot_catalog(boot_image_bytes: usize) -> [u8; ISO_SECTOR_SIZE] {
    let mut catalog = [0u8; ISO_SECTOR_SIZE];
    let validation_entry = &mut catalog[0..32];
    validation_entry[0] = 1;
    validation_entry[1] = UEFI_PLATFORM_ID;
    validation_entry[30] = 0x55;
    validation_entry[31] = 0xAA;
    let word_sum = validation_entry
        .chunks_exact(2)
        .fold(0u16, |sum, word| sum.wrapping_add(u16::from_le_bytes([word[0], word[1]])));
    validation_entry[28..30].copy_from_slice(&0u16.wrapping_sub(word_sum).to_le_bytes());

    let default_entry = &mut catalog[32..64];
    default_entry[0] = 0x88;
    let virtual_sector_count = boot_image_bytes.div_ceil(VIRTUAL_SECTOR_SIZE) as u16;
    default_entry[6..8].copy_from_slice(&virtual_sector_count.to_le_bytes());
    default_entry[8..12].copy_from_slice(&(BOOT_IMAGE_SECTOR as u32).to_le_bytes());
    catalog
}

fn usb_partition_table(boot_image_bytes: usize) -> [u8; VIRTUAL_SECTOR_SIZE] {
    let mut table = [0u8; VIRTUAL_SECTOR_SIZE];
    let first_sector = BOOT_IMAGE_SECTOR * ISO_SECTOR_SIZE / VIRTUAL_SECTOR_SIZE;
    let sector_count = boot_image_bytes.div_ceil(VIRTUAL_SECTOR_SIZE);
    table[440..444].copy_from_slice(&DISK_SIGNATURE.to_le_bytes());
    let partition = &mut table[446..462];
    partition[1..4].copy_from_slice(&ADDRESSED_BY_SECTOR_NUMBER);
    partition[4] = EFI_SYSTEM_PARTITION_TYPE;
    partition[5..8].copy_from_slice(&ADDRESSED_BY_SECTOR_NUMBER);
    partition[8..12].copy_from_slice(&(first_sector as u32).to_le_bytes());
    partition[12..16].copy_from_slice(&(sector_count as u32).to_le_bytes());
    table[510..512].copy_from_slice(&[0x55, 0xAA]);
    table
}

pub fn build_uefi_iso(boot_image: &[u8]) -> Result<Vec<u8>, String> {
    if boot_image.len() > MAXIMUM_BOOT_IMAGE_BYTES {
        return Err(format!(
            "boot image is {} bytes; El Torito allows at most {MAXIMUM_BOOT_IMAGE_BYTES}",
            boot_image.len()
        ));
    }
    let boot_image_sectors = boot_image.len().div_ceil(ISO_SECTOR_SIZE);
    let total_sectors = BOOT_IMAGE_SECTOR + boot_image_sectors;
    let mut iso = vec![0u8; total_sectors * ISO_SECTOR_SIZE];
    let mut place = |sector: usize, bytes: &[u8]| {
        iso[sector * ISO_SECTOR_SIZE..sector * ISO_SECTOR_SIZE + bytes.len()].copy_from_slice(bytes);
    };
    place(0, &usb_partition_table(boot_image.len()));
    place(PRIMARY_DESCRIPTOR_SECTOR, &primary_volume_descriptor(total_sectors));
    place(BOOT_RECORD_SECTOR, &boot_record_descriptor());
    place(TERMINATOR_SECTOR, &terminator_descriptor());
    place(LITTLE_ENDIAN_PATH_TABLE_SECTOR, &path_table(false));
    place(BIG_ENDIAN_PATH_TABLE_SECTOR, &path_table(true));
    place(ROOT_DIRECTORY_SECTOR, &root_directory(boot_image.len()));
    place(BOOT_CATALOG_SECTOR, &boot_catalog(boot_image.len()));
    place(BOOT_IMAGE_SECTOR, boot_image);
    Ok(iso)
}
