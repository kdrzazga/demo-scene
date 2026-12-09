from pathlib import Path

DISK = Path(__file__).with_name("ka plus #6 - meet the team(1).d64")
PROGRAM_NAME = b"MEET THE TEAM"
DIRECTORY_TRACK = 18
SECTORS_PER_TRACK = [21] * 17 + [19] * 7 + [18] * 6 + [17] * 10
KOALA_BITMAP = 0x6000
KOALA_SCREEN = KOALA_BITMAP + 8000
KOALA_COLORS = KOALA_SCREEN + 1000
KOALA_BACKGROUND = KOALA_COLORS + 1000
LOGO_ROWS = 10
SCREEN_COLUMNS = 40
FONT_ADDRESS = 0x3000
FONT_CHARACTERS = 128


def sector(disk, track, number):
    start = (sum(SECTORS_PER_TRACK[:track - 1]) + number) * 256
    return disk[start:start + 256]


def directory_entries(disk):
    track, number = DIRECTORY_TRACK, 1
    while track:
        block = sector(disk, track, number)
        for slot in range(8):
            yield block[slot * 32:slot * 32 + 32]
        track, number = block[0], block[1]


def read_file(disk, track, number):
    content = bytearray()
    while track:
        block = sector(disk, track, number)
        content += block[2:] if block[0] else block[2:block[1] + 1]
        track, number = block[0], block[1]
    return bytes(content)


def load_program(disk):
    for entry in directory_entries(disk):
        if entry[2] and entry[5:21].split(b"\xa0")[0] == PROGRAM_NAME:
            return read_file(disk, entry[3], entry[4])
    raise SystemExit(f"{PROGRAM_NAME!r} not found on {DISK.name}")


def main():
    program = load_program(DISK.read_bytes())
    load_address = program[0] | program[1] << 8
    memory = program[2:]

    def block(address, length):
        return memory[address - load_address:address - load_address + length]

    logo_cells = LOGO_ROWS * SCREEN_COLUMNS
    outputs = {
        "kaplus_logo_bitmap.bin": block(KOALA_BITMAP, logo_cells * 8),
        "kaplus_logo_screen.bin": block(KOALA_SCREEN, logo_cells),
        "kaplus_logo_colors.bin": bytes(value & 0x0F for value in block(KOALA_COLORS, logo_cells)),
        "kaplus_font.bin": block(FONT_ADDRESS, FONT_CHARACTERS * 8),
    }
    for name, data in outputs.items():
        Path(__file__).with_name(name).write_bytes(data)
        print(f"{name}: {len(data)} bytes")
    print(f"logo background colour: {block(KOALA_BACKGROUND, 1)[0] & 0x0F}")


main()
