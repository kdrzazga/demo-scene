import os
import subprocess
from pathlib import Path

from make_iso import build_iso

TOOLCHAIN = Path('C:/Dev-Cpp/bin')
FOLDER = Path(__file__).parent
BUILD = FOLDER / 'build'
IMAGE = FOLDER / 'c64.img'
ISO = FOLDER / 'c64.iso'

SECTOR_SIZE = 512
SECTORS_PER_TRACK = 18
FLOPPY_SIZE = 1474560
KERNEL_SEGMENT = 0x1000
DISK_SEGMENT = 0x3000
MAX_DISK_BYTES = 0x40000
MAX_DISK_FILE_BYTES = 0xFFFF
DISK_BINARY_MARKER = 0x01
DISK_FOLDER = FOLDER / 'disk'
DISK_FILES = ['SPRITES', 'INFO', 'BALLS', 'FLAGS', 'SPRITES2', 'PERSINFO', 'ONELINERS', 'ROWBOAT', 'THREEVOICE', 'SLALOM', 'K&A+']
PICTURE_VIEWER_FOLDER = FOLDER.parent.parent / 'commodore64' / 'pics' / 'kdpics'
PICTURE_VIEWER_PROGRAM = 'KdPicsSD.prg'
PICTURE_VIEWER_DISK_NAME = 'KDPICSSD'
PICTURE_PATTERN = '*.kla'
MAX_KERNEL_SECTORS = 127
STACK_TOP = 0xFFF0
STACK_RESERVE = 0x2000
BOOT_SIGNATURE = b'\x55\xAA'

C_SOURCES = ['main.c', 'hardware.c', 'video.c', 'display.c', 'editor.c', 'basic.c', 'disk.c', 'cpu6502.c', 'sid.c']
ASSEMBLY_SOURCES = ['start.s', 'charset.s']
COMPILER_FLAGS = [
    '-std=gnu99', '-Os', '-ffreestanding', '-fno-builtin', '-fomit-frame-pointer',
    '-fno-strict-aliasing', '-fno-optimize-sibling-calls', '-Wall', '-S',
]


def tool(name):
    return str(TOOLCHAIN / f'{name}.exe')


def run(*arguments):
    environment = dict(os.environ, PATH=str(TOOLCHAIN) + os.pathsep + os.environ.get('PATH', ''))
    subprocess.run([str(argument) for argument in arguments], cwd=FOLDER, env=environment, check=True)


def compile_to_16bit_object(source):
    assembly = BUILD / f'{Path(source).stem}.s'
    run(tool('gcc'), *COMPILER_FLAGS, source, '-o', assembly)
    assembly.write_text('.code16gcc\n' + assembly.read_text())
    return assemble(assembly)


def assemble(source, *options):
    obj = BUILD / f'{Path(source).stem}.o'
    run(tool('as'), *options, '-o', obj, source)
    return obj


def symbol_address(executable, name):
    listing = subprocess.run([tool('nm'), str(executable)], capture_output=True, text=True, check=True).stdout
    for line in listing.splitlines():
        parts = line.split()
        if len(parts) == 3 and parts[2] == name:
            return int(parts[0], 16)
    raise ValueError(f'{name} not found in {executable.name}')


def extract_text(executable, output):
    run(tool('objcopy'), '-O', 'binary', '-j', '.text', executable, output)
    return output.read_bytes()


def build_kernel():
    objects = [assemble(source) for source in ASSEMBLY_SOURCES]
    objects += [compile_to_16bit_object(source) for source in C_SOURCES]
    executable = BUILD / 'kernel.pe'
    run(tool('ld'), '-nostdlib', '--section-alignment', '16', '--file-alignment', '16',
        '-T', 'kernel.ld', '-e', 'start', '-o', executable, *objects)
    kernel = extract_text(executable, BUILD / 'kernel.bin')
    bss_end = symbol_address(executable, '__bss_end')
    if bss_end + STACK_RESERVE > STACK_TOP:
        raise ValueError(f'kernel uses {bss_end:#x} bytes, leaving less than {STACK_RESERVE:#x} for the stack')
    return kernel, bss_end


def binary_disk_entry(name, data):
    if len(data) > MAX_DISK_FILE_BYTES:
        raise ValueError(f'{name} has {len(data)} bytes, more than {MAX_DISK_FILE_BYTES}')
    return name.encode('ascii') + b'\x00' + bytes([DISK_BINARY_MARKER]) + len(data).to_bytes(2, 'little') + data


def picture_viewer_files():
    pictures = sorted(PICTURE_VIEWER_FOLDER.glob(PICTURE_PATTERN))
    files = [(PICTURE_VIEWER_DISK_NAME, PICTURE_VIEWER_FOLDER / PICTURE_VIEWER_PROGRAM)]
    return files + [(picture.stem.upper(), picture) for picture in pictures]


def build_disk_files():
    contents = bytearray()
    for name in DISK_FILES:
        binary = DISK_FOLDER / f'{name}.PRG'
        if binary.exists():
            contents += binary_disk_entry(name, binary.read_bytes())
            continue
        contents += name.encode('ascii') + b'\x00'
        lines = [line.rstrip() for line in (DISK_FOLDER / f'{name}.BAS').read_text(encoding='ascii').splitlines()]
        contents += b''.join(line.encode('ascii') + b'\x00' for line in lines if line)
        contents += b'\x00'
    for name, path in picture_viewer_files():
        contents += binary_disk_entry(name, path.read_bytes())
    contents += b'\x00'
    if len(contents) > MAX_DISK_BYTES:
        raise ValueError(f'disk files take {len(contents)} bytes, more than {MAX_DISK_BYTES}')
    return bytes(contents)


def sector_padded(data):
    sectors = (len(data) + SECTOR_SIZE - 1) // SECTOR_SIZE
    return data.ljust(sectors * SECTOR_SIZE, b'\x00'), sectors


def build_boot_sector(kernel_sectors, disk_sectors):
    constants = {
        'KERNEL_SECTORS': kernel_sectors,
        'DISK_SECTORS': disk_sectors,
        'DISK_SEGMENT': DISK_SEGMENT,
        'SECTORS_PER_TRACK': SECTORS_PER_TRACK,
        'KERNEL_SEGMENT': KERNEL_SEGMENT,
    }
    source = BUILD / 'boot.s'
    header = ''.join(f'.equ {name}, {value}\n' for name, value in constants.items())
    source.write_text(header + (FOLDER / 'boot.s').read_text())
    boot = extract_text(assemble(source), BUILD / 'boot.bin')
    if len(boot) != SECTOR_SIZE or not boot.endswith(BOOT_SIGNATURE):
        raise ValueError(f'boot sector is {len(boot)} bytes, signature {boot[-2:].hex()}')
    return boot


def main():
    BUILD.mkdir(exist_ok=True)
    kernel, bss_end = build_kernel()
    kernel_image, kernel_sectors = sector_padded(kernel)
    if kernel_sectors > MAX_KERNEL_SECTORS:
        raise ValueError(f'kernel needs {kernel_sectors} sectors, the loader reads at most {MAX_KERNEL_SECTORS}')
    disk_files = build_disk_files()
    disk_image, disk_sectors = sector_padded(disk_files)
    boot = build_boot_sector(kernel_sectors, disk_sectors)
    image = boot + kernel_image + disk_image
    floppy = image.ljust(FLOPPY_SIZE, b'\x00')
    IMAGE.write_bytes(floppy)
    iso = build_iso(floppy)
    ISO.write_bytes(iso)
    print(f'kernel: {len(kernel)} bytes in {kernel_sectors} sectors, memory used up to {bss_end:#06x}')
    print(f'disk files: {len(disk_files)} bytes in {disk_sectors} sectors')
    print(f'{IMAGE.name}: {FLOPPY_SIZE} bytes, {len(image)} used ({len(image) * 100 / FLOPPY_SIZE:.1f}% of 1.44MB)')
    print(f'{ISO.name}: {len(iso)} bytes, El Torito 1.44MB floppy emulation')


if __name__ == '__main__':
    main()
