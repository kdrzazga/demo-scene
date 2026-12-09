from pathlib import Path

LOAD_ADDRESS = 0x7C00
SECTOR_SIZE = 512
DRIVE_SLOT = 0x0500
BIOS_TICK_COUNTER = 0x046C
DAC_PALETTE_OFFSET = 0
EGA_PALETTE_OFFSET = 48
PLANES_OFFSET = 80
PIT_FREQUENCY = 1193182
TICKS_PER_SIXTEENTH = 3

FLOPPY_FORMATS = {
    'ega0d.img': (18, 1474560),
    'ega0d_360k.img': (9, 368640),
}

NOTE_FREQUENCIES = {
    'C4': 261.63,
    'E4': 329.63,
    'G#4': 415.30,
    'A4': 440.00,
    'B4': 493.88,
    'C5': 523.25,
    'D5': 587.33,
    'D#5': 622.25,
    'E5': 659.26,
}

REST = None

FUR_ELISE = [
    ('E5', 1), ('D#5', 1),
    ('E5', 1), ('D#5', 1), ('E5', 1), ('B4', 1), ('D5', 1), ('C5', 1),
    ('A4', 2), (REST, 1), ('C4', 1), ('E4', 1), ('A4', 1),
    ('B4', 2), (REST, 1), ('E4', 1), ('G#4', 1), ('B4', 1),
    ('C5', 2), (REST, 1), ('E4', 1), ('E5', 1), ('D#5', 1),
    ('E5', 1), ('D#5', 1), ('E5', 1), ('B4', 1), ('D5', 1), ('C5', 1),
    ('A4', 2), (REST, 1), ('C4', 1), ('E4', 1), ('A4', 1),
    ('B4', 2), (REST, 1), ('E4', 1), ('C5', 1), ('B4', 1),
    ('A4', 2), (REST, 1),
    ('E5', 1), ('D#5', 1),
    ('E5', 1), ('D#5', 1), ('E5', 1), ('B4', 1), ('D5', 1), ('C5', 1),
    ('A4', 2), (REST, 1), ('C4', 1), ('E4', 1), ('A4', 1),
    ('B4', 2), (REST, 1), ('E4', 1), ('G#4', 1), ('B4', 1),
    ('C5', 2), (REST, 1), ('E4', 1), ('E5', 1), ('D#5', 1),
    ('E5', 1), ('D#5', 1), ('E5', 1), ('B4', 1), ('D5', 1), ('C5', 1),
    ('A4', 2), (REST, 1), ('C4', 1), ('E4', 1), ('A4', 1),
    ('B4', 2), (REST, 1), ('E4', 1), ('C5', 1), ('B4', 1),
    ('A4', 3), (REST, 12),
]


def le16(value):
    return bytes((value & 0xFF, value >> 8 & 0xFF))


class Label:
    def __init__(self, name):
        self.name = name


class Rel8:
    def __init__(self, opcode, target):
        self.opcode = opcode
        self.target = target


class Abs16:
    def __init__(self, prefix, target):
        self.prefix = prefix
        self.target = target


def sector_count(payload_size):
    return (payload_size + SECTOR_SIZE - 1) // SECTOR_SIZE


def tune_table(melody):
    table = bytearray()
    for note, sixteenths in melody:
        divisor = 0 if note is REST else round(PIT_FREQUENCY / NOTE_FREQUENCIES[note])
        table += le16(divisor) + bytes((sixteenths * TICKS_PER_SIXTEENTH,))
    return bytes(table) + b'\x00\x00\x00'


def load_picture(sectors_to_read, sectors_per_track):
    last_lba_exclusive = 1 + sectors_to_read
    return [
        ('cli', b'\xFA'),
        ('xor ax,ax', b'\x31\xC0'),
        ('mov ds,ax', b'\x8E\xD8'),
        ('mov ss,ax', b'\x8E\xD0'),
        ('mov sp,7C00h', b'\xBC' + le16(0x7C00)),
        ('sti', b'\xFB'),
        ('cld', b'\xFC'),
        ('mov [0500h],dl', b'\x88\x16' + le16(DRIVE_SLOT)),
        ('mov ax,1000h', b'\xB8' + le16(0x1000)),
        ('mov es,ax', b'\x8E\xC0'),
        ('xor bx,bx', b'\x31\xDB'),
        ('mov si,1', b'\xBE' + le16(1)),
        Label('read_sector'),
        ('mov ax,si', b'\x89\xF0'),
        ('xor dx,dx', b'\x31\xD2'),
        (f'mov cx,{sectors_per_track}', b'\xB9' + le16(sectors_per_track)),
        ('div cx', b'\xF7\xF1'),
        ('mov cl,dl', b'\x88\xD1'),
        ('inc cl', b'\xFE\xC1'),
        ('mov dh,al', b'\x88\xC6'),
        ('and dh,1', b'\x80\xE6\x01'),
        ('shr ax,1', b'\xD1\xE8'),
        ('mov ch,al', b'\x88\xC5'),
        ('mov dl,[0500h]', b'\x8A\x16' + le16(DRIVE_SLOT)),
        ('mov ax,0201h', b'\xB8' + le16(0x0201)),
        ('int 13h', b'\xCD\x13'),
        Rel8(b'\x73', 'sector_ok'),
        ('xor ah,ah', b'\x30\xE4'),
        ('int 13h', b'\xCD\x13'),
        Rel8(b'\xEB', 'read_sector'),
        Label('sector_ok'),
        ('add bx,512', b'\x81\xC3' + le16(SECTOR_SIZE)),
        ('inc si', b'\x46'),
        (f'cmp si,{last_lba_exclusive}', b'\x83\xFE' + bytes((last_lba_exclusive,))),
        Rel8(b'\x72', 'read_sector'),
    ]


def set_mode_and_palette():
    return [
        ('mov ax,000Dh', b'\xB8' + le16(0x000D)),
        ('int 10h', b'\xCD\x10'),
        ('mov ax,1A00h', b'\xB8' + le16(0x1A00)),
        ('int 10h', b'\xCD\x10'),
        ('cmp al,1Ah', b'\x3C\x1A'),
        Rel8(b'\x75', 'ega_palette'),
        ('xor ax,ax', b'\x31\xC0'),
        ('mov es,ax', b'\x8E\xC0'),
        Abs16(b'\xBA', 'identity_attribute_palette'),
        ('xor bh,bh', b'\x30\xFF'),
        ('mov ax,1002h', b'\xB8' + le16(0x1002)),
        ('int 10h', b'\xCD\x10'),
        ('mov ax,1000h', b'\xB8' + le16(0x1000)),
        ('mov es,ax', b'\x8E\xC0'),
        (f'mov dx,{DAC_PALETTE_OFFSET}', b'\xBA' + le16(DAC_PALETTE_OFFSET)),
        ('xor bx,bx', b'\x31\xDB'),
        ('mov cx,16', b'\xB9' + le16(16)),
        ('mov ax,1012h', b'\xB8' + le16(0x1012)),
        ('int 10h', b'\xCD\x10'),
        Rel8(b'\xEB', 'palette_done'),
        Label('ega_palette'),
        ('mov ax,1000h', b'\xB8' + le16(0x1000)),
        ('mov es,ax', b'\x8E\xC0'),
        (f'mov dx,{EGA_PALETTE_OFFSET}', b'\xBA' + le16(EGA_PALETTE_OFFSET)),
        ('xor bh,bh', b'\x30\xFF'),
        ('mov ax,1002h', b'\xB8' + le16(0x1002)),
        ('int 10h', b'\xCD\x10'),
        Label('palette_done'),
    ]


def copy_planes():
    return [
        ('mov ax,1000h', b'\xB8' + le16(0x1000)),
        ('mov ds,ax', b'\x8E\xD8'),
        ('mov ax,0A000h', b'\xB8' + le16(0xA000)),
        ('mov es,ax', b'\x8E\xC0'),
        (f'mov si,{PLANES_OFFSET}', b'\xBE' + le16(PLANES_OFFSET)),
        ('mov ah,1', b'\xB4\x01'),
        Label('copy_plane'),
        ('mov dx,3C4h', b'\xBA' + le16(0x3C4)),
        ('mov al,2', b'\xB0\x02'),
        ('out dx,ax', b'\xEF'),
        ('xor di,di', b'\x31\xFF'),
        ('mov cx,4000', b'\xB9' + le16(4000)),
        ('rep movsw', b'\xF3\xA5'),
        ('shl ah,1', b'\xD0\xE4'),
        ('cmp ah,16', b'\x80\xFC\x10'),
        Rel8(b'\x72', 'copy_plane'),
    ]


def play_tune_forever():
    return [
        ('xor ax,ax', b'\x31\xC0'),
        ('mov ds,ax', b'\x8E\xD8'),
        ('mov al,0B6h', b'\xB0\xB6'),
        ('out 43h,al', b'\xE6\x43'),
        Label('play_tune'),
        Abs16(b'\xBE', 'tune'),
        Label('next_note'),
        ('lodsw', b'\xAD'),
        ('mov bx,ax', b'\x89\xC3'),
        ('lodsb', b'\xAC'),
        ('test al,al', b'\x84\xC0'),
        Rel8(b'\x74', 'play_tune'),
        ('mov cl,al', b'\x88\xC1'),
        ('in al,61h', b'\xE4\x61'),
        ('and al,0FCh', b'\x24\xFC'),
        ('test bx,bx', b'\x85\xDB'),
        Rel8(b'\x74', 'set_speaker'),
        ('mov al,bl', b'\x88\xD8'),
        ('out 42h,al', b'\xE6\x42'),
        ('mov al,bh', b'\x88\xF8'),
        ('out 42h,al', b'\xE6\x42'),
        ('in al,61h', b'\xE4\x61'),
        ('or al,3', b'\x0C\x03'),
        Label('set_speaker'),
        ('out 61h,al', b'\xE6\x61'),
        ('mov dx,[046Ch]', b'\x8B\x16' + le16(BIOS_TICK_COUNTER)),
        Label('wait_tick'),
        ('hlt', b'\xF4'),
        ('mov ax,[046Ch]', b'\xA1' + le16(BIOS_TICK_COUNTER)),
        ('sub ax,dx', b'\x29\xD0'),
        ('cmp al,cl', b'\x38\xC8'),
        Rel8(b'\x72', 'wait_tick'),
        Rel8(b'\xEB', 'next_note'),
    ]


def data():
    return [
        Label('identity_attribute_palette'),
        ('db 0..15, 0', bytes(range(16)) + b'\x00'),
        Label('tune'),
        ('fur elise', tune_table(FUR_ELISE)),
    ]


def program(sectors_to_read, sectors_per_track):
    return (
        load_picture(sectors_to_read, sectors_per_track)
        + set_mode_and_palette()
        + copy_planes()
        + play_tune_forever()
        + data()
    )


def item_size(item):
    if isinstance(item, Label):
        return 0
    if isinstance(item, Rel8):
        return 2
    if isinstance(item, Abs16):
        return len(item.prefix) + 2
    return len(item[1])


def assemble(items):
    labels = {}
    offset = 0
    for item in items:
        if isinstance(item, Label):
            labels[item.name] = offset
        offset += item_size(item)
    code = bytearray()
    for item in items:
        if isinstance(item, Label):
            continue
        if isinstance(item, Rel8):
            displacement = labels[item.target] - (len(code) + 2)
            if not -128 <= displacement <= 127:
                raise ValueError(f'jump to {item.target} out of range')
            code += item.opcode + bytes((displacement & 0xFF,))
        elif isinstance(item, Abs16):
            code += item.prefix + le16(LOAD_ADDRESS + labels[item.target])
        else:
            code += item[1]
    return bytes(code)


def boot_sector(sectors_to_read, sectors_per_track):
    code = assemble(program(sectors_to_read, sectors_per_track))
    if len(code) > SECTOR_SIZE - 2:
        raise ValueError(f'boot code is {len(code)} bytes')
    return code.ljust(SECTOR_SIZE - 2, b'\x00') + b'\x55\xAA'


def main():
    folder = Path(__file__).parent
    payload = (folder / 'picture.bin').read_bytes()
    sectors = sector_count(len(payload))
    for file_name, (sectors_per_track, floppy_size) in FLOPPY_FORMATS.items():
        image = boot_sector(sectors, sectors_per_track) + payload
        (folder / file_name).write_bytes(image.ljust(floppy_size, b'\x00'))
        code_size = len(assemble(program(sectors, sectors_per_track)))
        print(f'{file_name}: {code_size}/510 boot bytes, {sectors} sectors of picture data')


if __name__ == '__main__':
    main()
