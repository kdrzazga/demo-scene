import os
import subprocess
from pathlib import Path

TOOLCHAIN = Path('C:/Dev-Cpp/bin')
FOLDER = Path(__file__).parent
BUILD = FOLDER / 'build'
SECTOR_SIZE = 512
FLOPPY_SIZE = 1474560
BOOT_SIGNATURE = b'\x55\xAA'


def tool(name):
    return str(TOOLCHAIN / f'{name}.exe')


def run(*arguments):
    environment = dict(os.environ, PATH=str(TOOLCHAIN) + os.pathsep + os.environ.get('PATH', ''))
    subprocess.run([str(argument) for argument in arguments], cwd=FOLDER, env=environment, check=True)


def build_boot():
    obj = BUILD / 'boot.o'
    binary = BUILD / 'boot.bin'
    run(tool('as'), '-o', obj, 'boot.s')
    run(tool('objcopy'), '-O', 'binary', '-j', '.text', obj, binary)
    boot = binary.read_bytes()
    if len(boot) != SECTOR_SIZE or not boot.endswith(BOOT_SIGNATURE):
        raise ValueError(f'boot sector is {len(boot)} bytes, signature {boot[-2:].hex()}')
    return boot


def main():
    BUILD.mkdir(exist_ok=True)
    boot = build_boot()
    image = FOLDER / 'spring-christmas.img'
    image.write_bytes(boot.ljust(FLOPPY_SIZE, b'\x00'))
    print(f'{image.name}: single boot sector, {FLOPPY_SIZE} bytes')


if __name__ == '__main__':
    main()
