import os
import subprocess
from pathlib import Path

from make_iso import FLOPPY_BLOCK, blocks_needed, build_iso, no_emulation_boot_block
from intro_art import write_art_source
from intro_logo import write_logo_source
from pictures import PICTURE_PALETTE_SECTORS, PICTURE_PIXEL_SECTORS, load_pictures, place_pictures

TOOLCHAIN = Path('C:/Dev-Cpp/bin')
FOLDER = Path(__file__).parent
BUILD = FOLDER / 'build'
C64_IMAGE = FOLDER.parent / 'c64' / 'c64.img'
PHOTOS = FOLDER / 'photos'
INTRO_LOGO_IMAGE = FOLDER / 'intro' / 'kaplus.png'
INTRO_LOGO_SOURCE = FOLDER / 'build' / 'intro_logo.s'
INTRO_ART_TEXT = FOLDER / 'intro' / 'komoda_amiga.txt'
INTRO_ART_SOURCE = FOLDER / 'build' / 'intro_art.s'
CD_SECTORS_PER_TRACK = 0

SECTOR_SIZE = 512
FLOPPY_1440K = (18, 1474560)
FLOPPY_360K = (9, 368640)
GAME_SEGMENT = 0x1000
C64_KERNEL_STAGING_SEGMENT = 0x7000
C64_DISK_SEGMENT = 0x3000
BOOT_DRIVE_ADDRESS = 0x0500
BOOT_SECTORS_PER_TRACK_ADDRESS = 0x0501
BOOT_ALL_LOADED_ADDRESS = 0x0502
STAGE_LABELS = {'STAGE1_SECTORS': 'stage_intro_begin', 'INTRO_STAGE_SECTORS': 'stage_rest_begin'}
LAYOUT_PASSES = 4
MAX_GAME_SECTORS = 127
MAX_SEGMENT_SECTORS = 128
MAX_C64_DISK_SECTORS = (C64_KERNEL_STAGING_SEGMENT - C64_DISK_SEGMENT) * 16 // SECTOR_SIZE
BOOT_SIGNATURE = b'\x55\xAA'
PAINT_CANVAS_BYTES = 320 * 180
PAINT_SLOT_SECTORS = (PAINT_CANVAS_BYTES + SECTOR_SIZE - 1) // SECTOR_SIZE
PAINT_SLOT_LBA = FLOPPY_360K[1] // SECTOR_SIZE - PAINT_SLOT_SECTORS
PICTURE_CATALOG_LBA = PAINT_SLOT_LBA - 1
GAME_SYMBOLS = {
    'PAINT_SLOT_LBA': PAINT_SLOT_LBA,
    'PAINT_SLOT_SECTORS': PAINT_SLOT_SECTORS,
    'PICTURE_CATALOG_LBA': PICTURE_CATALOG_LBA,
    'PICTURE_CD_IMAGE_BLOCK': FLOPPY_BLOCK,
    'PICTURE_PALETTE_SECTORS': PICTURE_PALETTE_SECTORS,
    'PICTURE_PIXEL_SECTORS': PICTURE_PIXEL_SECTORS,
}
GAME_SYMBOL_OPTIONS = tuple(option for name, value in GAME_SYMBOLS.items() for option in ('--defsym', f'{name}={value}'))

C64_BOOT_KERNEL_LOAD = b'\xB8\x00\x10\xBF'
C64_BOOT_DISK_LOAD = b'\xB8\x00\x30\xBF'

VARIANTS = {
    'apps': [],
}


def tool(name):
    return str(TOOLCHAIN / f'{name}.exe')


def run(*arguments):
    environment = dict(os.environ, PATH=str(TOOLCHAIN) + os.pathsep + os.environ.get('PATH', ''))
    subprocess.run([str(argument) for argument in arguments], cwd=FOLDER, env=environment, check=True)


def assemble(source, output_stem=None, options=()):
    obj = BUILD / f'{output_stem or Path(source).stem}.o'
    run(tool('as'), *options, '-o', obj, source)
    return obj


def extract_text(executable, output):
    run(tool('objcopy'), '-O', 'binary', '-j', '.text', executable, output)
    return output.read_bytes()


def symbol_options(symbols):
    return tuple(option for name, value in symbols.items() for option in ('--defsym', f'{name}={value}'))


def label_addresses(obj):
    environment = dict(os.environ, PATH=str(TOOLCHAIN) + os.pathsep + os.environ.get('PATH', ''))
    listing = subprocess.run([tool('nm'), str(obj)], cwd=FOLDER, env=environment, check=True, capture_output=True, text=True).stdout
    return {parts[2]: int(parts[0], 16) for parts in (line.split() for line in listing.splitlines()) if len(parts) == 3}


def sectors_for(size):
    return (size + SECTOR_SIZE - 1) // SECTOR_SIZE


def build_game(variant, options, kernel_sectors, disk_sectors):
    executable = BUILD / f'{variant}.pe'
    layout = {'STAGE1_SECTORS': 1, 'INTRO_STAGE_SECTORS': 1, 'GAME_SECTORS': 1}
    for _ in range(LAYOUT_PASSES):
        symbols = dict(layout, C64_KERNEL_SECTORS=kernel_sectors, C64_DISK_SECTORS=disk_sectors)
        obj = assemble('main.s', variant, (*options, *GAME_SYMBOL_OPTIONS, *symbol_options(symbols)))
        run(tool('ld'), '-s', '-nostdlib', '--section-alignment', '16', '--file-alignment', '16',
            '-T', 'games.ld', '-e', 'start', '-o', executable, obj)
        game = extract_text(executable, BUILD / f'{variant}.bin')
        addresses = label_addresses(obj)
        measured = {name: sectors_for(addresses[label]) for name, label in STAGE_LABELS.items()}
        measured['GAME_SECTORS'] = sectors_for(len(game))
        if measured == layout:
            return game, layout
        layout = measured
    raise ValueError(f'{variant} stage layout did not settle: {layout}')


def sector_padded(data):
    sectors = (len(data) + SECTOR_SIZE - 1) // SECTOR_SIZE
    return data.ljust(sectors * SECTOR_SIZE, b'\x00'), sectors


def load_end_sector(c64_boot, load_pattern):
    position = c64_boot.find(load_pattern)
    if position < 0:
        raise ValueError(f'{C64_IMAGE.name} boot sector does not have the expected loader')
    start = position + len(load_pattern)
    return int.from_bytes(c64_boot[start:start + 2], 'little')


def load_c64():
    image = C64_IMAGE.read_bytes()
    c64_boot = image[:SECTOR_SIZE]
    kernel_end = load_end_sector(c64_boot, C64_BOOT_KERNEL_LOAD)
    disk_end = load_end_sector(c64_boot, C64_BOOT_DISK_LOAD)
    kernel_sectors = kernel_end - 1
    disk_sectors = disk_end - kernel_end
    if kernel_sectors > MAX_SEGMENT_SECTORS:
        raise ValueError(f'C64 kernel {kernel_sectors} sectors do not fit one segment')
    if disk_sectors > MAX_C64_DISK_SECTORS:
        raise ValueError(f'C64 disk {disk_sectors} sectors do not fit below the kernel staging area')
    print(f'c64: kernel {kernel_sectors} sectors, disk files {disk_sectors} sectors from {C64_IMAGE}')
    return image[SECTOR_SIZE:disk_end * SECTOR_SIZE], kernel_sectors, disk_sectors


def build_boot_sector(source_name, constants):
    source = BUILD / source_name
    header = ''.join(f'.equ {name}, {value}\n' for name, value in constants.items())
    source.write_text(header + (FOLDER / source_name).read_text())
    boot = extract_text(assemble(source), BUILD / f'{source.stem}.bin')
    if len(boot) != SECTOR_SIZE or not boot.endswith(BOOT_SIGNATURE):
        raise ValueError(f'boot sector is {len(boot)} bytes, signature {boot[-2:].hex()}')
    return boot


def loader_constants(layout, kernel_sectors, disk_sectors, sectors_per_track):
    return {
        'STAGE1_SECTORS': layout['STAGE1_SECTORS'],
        'BOOT_ALL_LOADED_ADDRESS': BOOT_ALL_LOADED_ADDRESS,
        'GAME_SECTORS': layout['GAME_SECTORS'],
        'GAME_SEGMENT': GAME_SEGMENT,
        'C64_KERNEL_SECTORS': kernel_sectors,
        'C64_KERNEL_STAGING_SEGMENT': C64_KERNEL_STAGING_SEGMENT,
        'C64_DISK_SECTORS': disk_sectors,
        'C64_DISK_SEGMENT': C64_DISK_SEGMENT,
        'BOOT_DRIVE_ADDRESS': BOOT_DRIVE_ADDRESS,
        'BOOT_SECTORS_PER_TRACK_ADDRESS': BOOT_SECTORS_PER_TRACK_ADDRESS,
        'SECTORS_PER_TRACK': sectors_per_track,
    }


def preserve_paint_slot(image, floppy):
    if not image.exists() or image.stat().st_size != len(floppy):
        return
    start = PAINT_SLOT_LBA * SECTOR_SIZE
    end = start + PAINT_SLOT_SECTORS * SECTOR_SIZE
    floppy[start:end] = image.read_bytes()[start:end]


def write_floppy(image, payload, constants, floppy_format, pictures):
    sectors_per_track, floppy_size = floppy_format
    boot = build_boot_sector('boot.s', dict(constants, SECTORS_PER_TRACK=sectors_per_track))
    used_sectors = len(boot + payload) // SECTOR_SIZE
    if used_sectors > PICTURE_CATALOG_LBA:
        raise ValueError(f'{image.name} needs {used_sectors} sectors, the picture catalog is at {PICTURE_CATALOG_LBA}')
    floppy = bytearray((boot + payload).ljust(floppy_size, b'\x00'))
    free_ranges = ((used_sectors, PICTURE_CATALOG_LBA), (PAINT_SLOT_LBA + PAINT_SLOT_SECTORS, floppy_size // SECTOR_SIZE))
    place_pictures(floppy, pictures, free_ranges, PICTURE_CATALOG_LBA, image.name)
    preserve_paint_slot(image, floppy)
    floppy = bytes(floppy)
    image.write_bytes(floppy)
    print(f'{image.name}: {floppy_size} bytes, {len(boot + payload) // SECTOR_SIZE} sectors used')
    return floppy


def build_variant(variant, options, c64_payload, kernel_sectors, disk_sectors, pictures):
    game, layout = build_game(variant, options, kernel_sectors, disk_sectors)
    game_image, game_sectors = sector_padded(game)
    if game_sectors > MAX_GAME_SECTORS:
        raise ValueError(f'{variant} needs {game_sectors} sectors, the loader reads at most {MAX_GAME_SECTORS}')
    print(f'{variant}: {len(game)} bytes in {game_sectors} sectors; boot loads {layout["STAGE1_SECTORS"]}, '
          f'intro ends at {layout["INTRO_STAGE_SECTORS"]}')
    payload = game_image + c64_payload
    constants = loader_constants(layout, kernel_sectors, disk_sectors, CD_SECTORS_PER_TRACK)
    floppy = write_floppy(FOLDER / f'{variant}.img', payload, constants, FLOPPY_1440K, pictures)
    floppy_360k = write_floppy(FOLDER / f'{variant}_360k.img', payload, constants, FLOPPY_360K, pictures)
    iso = build_iso(floppy)
    (FOLDER / f'{variant}.iso').write_bytes(iso)
    print(f'{variant}.iso: {len(iso)} bytes, El Torito 1.44MB floppy emulation')
    cd_constants = dict(constants,
                        BOOT_IMAGE_BLOCK=no_emulation_boot_block(floppy_360k),
                        IMAGE_BLOCKS=blocks_needed(bytes(SECTOR_SIZE) + payload))
    cd_boot = build_boot_sector('cd_boot.s', cd_constants)
    iso_360k = build_iso(floppy_360k, b'APPS360.IMG;1', cd_boot + payload)
    (FOLDER / f'{variant}_360k.iso').write_bytes(iso_360k)
    print(f'{variant}_360k.iso: {len(iso_360k)} bytes, El Torito no-emulation boot')


def main():
    BUILD.mkdir(exist_ok=True)
    write_logo_source(INTRO_LOGO_IMAGE, INTRO_LOGO_SOURCE)
    write_art_source(INTRO_ART_TEXT, INTRO_ART_SOURCE)
    c64_payload, kernel_sectors, disk_sectors = load_c64()
    pictures = load_pictures(PHOTOS)
    for variant, options in VARIANTS.items():
        build_variant(variant, options, c64_payload, kernel_sectors, disk_sectors, pictures)


if __name__ == '__main__':
    main()
