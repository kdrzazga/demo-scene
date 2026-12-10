import struct
from datetime import datetime, timezone
from pathlib import Path

BLOCK_SIZE = 2048
PRIMARY_DESCRIPTOR_BLOCK = 16
BOOT_CATALOG_BLOCK = 22
PATH_TABLE_L_BLOCK = 19
PATH_TABLE_M_BLOCK = 20
ROOT_DIRECTORY_BLOCK = 21
FLOPPY_BLOCK = 23
FLOPPY_FILE_NAME = b'APPS.IMG;1'
VOLUME_ID = 'APPS'
BOOTABLE = 0x88
FLOPPY_144_EMULATION = 2
NO_EMULATION = 0
VIRTUAL_SECTOR_SIZE = 512
BIOS_LOADED_VIRTUAL_SECTORS = BLOCK_SIZE // VIRTUAL_SECTOR_SIZE


def both16(value):
    return struct.pack('<H', value) + struct.pack('>H', value)


def both32(value):
    return struct.pack('<I', value) + struct.pack('>I', value)


def padded(text, length, filler=b' '):
    return text.encode('ascii').ljust(length, filler)


def block(data):
    return data.ljust(BLOCK_SIZE, b'\x00')


def recording_date(moment):
    return bytes((moment.year - 1900, moment.month, moment.day, moment.hour, moment.minute, moment.second, 0))


def volume_date(moment):
    return moment.strftime('%Y%m%d%H%M%S00').encode('ascii') + b'\x00'


def directory_record(extent, size, name, is_directory, moment):
    body = (
        b'\x00'
        + both32(extent)
        + both32(size)
        + recording_date(moment)
        + bytes((2 if is_directory else 0, 0, 0))
        + both16(1)
        + bytes((len(name),))
        + name
    )
    record = bytes((len(body) + 1,)) + body
    return record + b'\x00' * (len(record) % 2)


def path_table(extent, byte_order):
    return bytes((1, 0)) + struct.pack(byte_order + 'I', extent) + struct.pack(byte_order + 'H', 1) + b'\x00\x00'


def primary_descriptor(total_blocks, root_record, path_table_size, moment):
    return block(
        b'\x01CD001\x01\x00'
        + padded('', 32)
        + padded(VOLUME_ID, 32)
        + b'\x00' * 8
        + both32(total_blocks)
        + b'\x00' * 32
        + both16(1)
        + both16(1)
        + both16(BLOCK_SIZE)
        + both32(path_table_size)
        + struct.pack('<I', PATH_TABLE_L_BLOCK)
        + b'\x00' * 4
        + struct.pack('>I', PATH_TABLE_M_BLOCK)
        + b'\x00' * 4
        + root_record
        + padded('', 128) * 4
        + padded('', 37) * 3
        + volume_date(moment)
        + volume_date(moment)
        + b'0' * 16 + b'\x00'
        + volume_date(moment)
        + b'\x01'
    )


def boot_record_descriptor():
    return block(
        b'\x00CD001\x01'
        + padded('EL TORITO SPECIFICATION', 32, b'\x00')
        + b'\x00' * 32
        + struct.pack('<I', BOOT_CATALOG_BLOCK)
    )


def terminator_descriptor():
    return block(b'\xFFCD001\x01')


def validation_entry():
    entry = bytearray(b'\x01\x00\x00\x00' + padded('', 24, b'\x00') + b'\x00\x00\x55\xAA')
    word_sum = sum(struct.unpack('<16H', bytes(entry))) & 0xFFFF
    entry[28:30] = struct.pack('<H', -word_sum & 0xFFFF)
    return bytes(entry)


def floppy_boot_entry():
    return struct.pack('<BBHBBHI', BOOTABLE, FLOPPY_144_EMULATION, 0, 0, 0, 1, FLOPPY_BLOCK).ljust(32, b'\x00')


def no_emulation_boot_entry(boot_block):
    return struct.pack('<BBHBBHI', BOOTABLE, NO_EMULATION, 0, 0, 0, BIOS_LOADED_VIRTUAL_SECTORS, boot_block).ljust(32, b'\x00')


def boot_catalog(boot_entry):
    return block(validation_entry() + boot_entry)


def root_directory(floppy_size, floppy_file_name, moment):
    return block(
        directory_record(ROOT_DIRECTORY_BLOCK, BLOCK_SIZE, b'\x00', True, moment)
        + directory_record(ROOT_DIRECTORY_BLOCK, BLOCK_SIZE, b'\x01', True, moment)
        + directory_record(FLOPPY_BLOCK, floppy_size, floppy_file_name, False, moment)
    )


def blocks_needed(data):
    return (len(data) + BLOCK_SIZE - 1) // BLOCK_SIZE


def no_emulation_boot_block(floppy):
    return FLOPPY_BLOCK + blocks_needed(floppy)


def build_iso(floppy, floppy_file_name=FLOPPY_FILE_NAME, no_emulation_boot_image=None):
    moment = datetime.now(timezone.utc)
    floppy_blocks = blocks_needed(floppy)
    boot_block = no_emulation_boot_block(floppy)
    if no_emulation_boot_image is None:
        boot_entry = floppy_boot_entry()
        boot_image = b''
    else:
        boot_entry = no_emulation_boot_entry(boot_block)
        boot_image = no_emulation_boot_image
    total_blocks = boot_block + blocks_needed(boot_image)
    root_record = directory_record(ROOT_DIRECTORY_BLOCK, BLOCK_SIZE, b'\x00', True, moment)
    path_table_l = path_table(ROOT_DIRECTORY_BLOCK, '<')
    path_table_m = path_table(ROOT_DIRECTORY_BLOCK, '>')
    return (
        b'\x00' * BLOCK_SIZE * PRIMARY_DESCRIPTOR_BLOCK
        + primary_descriptor(total_blocks, root_record, len(path_table_l), moment)
        + boot_record_descriptor()
        + terminator_descriptor()
        + block(path_table_l)
        + block(path_table_m)
        + root_directory(len(floppy), floppy_file_name, moment)
        + boot_catalog(boot_entry)
        + floppy.ljust(floppy_blocks * BLOCK_SIZE, b'\x00')
        + boot_image.ljust(blocks_needed(boot_image) * BLOCK_SIZE, b'\x00')
    )


def main():
    folder = Path(__file__).parent
    iso = build_iso((folder / 'apps.img').read_bytes())
    (folder / 'apps.iso').write_bytes(iso)
    print(f'apps.iso: {len(iso)} bytes, {len(iso) // BLOCK_SIZE} blocks')


if __name__ == '__main__':
    main()
