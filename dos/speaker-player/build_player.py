import os
import subprocess
from pathlib import Path

TOOLCHAIN = Path('C:/Dev-Cpp/bin')
FOLDER = Path(__file__).parent
BUILD = FOLDER / 'build'
PROGRAM = FOLDER / 'NOCTURNE.COM'
LARGEST_COM_BYTES = 65280


def tool(name):
    return str(TOOLCHAIN / f'{name}.exe')


def run(*arguments):
    environment = dict(os.environ, PATH=str(TOOLCHAIN) + os.pathsep + os.environ.get('PATH', ''))
    subprocess.run([str(argument) for argument in arguments], cwd=FOLDER, env=environment, check=True)


def main():
    BUILD.mkdir(exist_ok=True)
    obj = BUILD / 'player.o'
    executable = BUILD / 'player.pe'
    run(tool('as'), '-o', obj, 'player.s')
    run(tool('ld'), '-s', '-nostdlib', '--section-alignment', '16', '--file-alignment', '16',
        '-T', 'com.ld', '-e', 'start', '-o', executable, obj)
    run(tool('objcopy'), '-O', 'binary', '-j', '.text', executable, PROGRAM)
    size = PROGRAM.stat().st_size
    if size > LARGEST_COM_BYTES:
        raise ValueError(f'{PROGRAM.name} is {size} bytes, a .COM file holds at most {LARGEST_COM_BYTES}')
    print(f'{PROGRAM.name}: {size} bytes')


if __name__ == '__main__':
    main()
