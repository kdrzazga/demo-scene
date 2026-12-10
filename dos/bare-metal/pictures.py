import struct
import subprocess
from pathlib import Path

PICTURE_WIDTH = 320
PICTURE_HEIGHT = 200
PALETTE_COLORS = 256
SECTOR_SIZE = 512
PICTURE_PALETTE_SECTORS = 2
PICTURE_PIXEL_SECTORS = PICTURE_WIDTH * PICTURE_HEIGHT // SECTOR_SIZE
PICTURE_SECTORS = PICTURE_PALETTE_SECTORS + PICTURE_PIXEL_SECTORS
CATALOG_MAGIC = b'PICS'
DAC_SHIFT = 2
FFMPEG = Path('D:/ffmpeg/bin/ffmpeg.exe')
TILED_SUFFIXES = {'.heic', '.heif'}
PICTURE_SUFFIXES = {'.bmp', '.jpg', '.jpeg', '.png', '.gif'} | TILED_SUFFIXES
SQUARE_PIXEL_HEIGHT = 240
FIT_SCREEN_FILTER = (f'scale={PICTURE_WIDTH}:{SQUARE_PIXEL_HEIGHT}:force_original_aspect_ratio=decrease,'
                     f'pad={PICTURE_WIDTH}:{SQUARE_PIXEL_HEIGHT}:(ow-iw)/2:(oh-ih)/2,'
                     f'scale={PICTURE_WIDTH}:{PICTURE_HEIGHT}')
RGB_BYTES = 3


def row_stride(bits_per_pixel):
    return (PICTURE_WIDTH * bits_per_pixel + 31) // 32 * 4


def read_bmp(path):
    data = path.read_bytes()
    if data[:2] != b'BM':
        raise ValueError(f'{path.name} is not a BMP file')
    pixel_offset = struct.unpack_from('<I', data, 10)[0]
    header_size, width, height, _, bits_per_pixel, compression = struct.unpack_from('<IiiHHI', data, 14)
    colors_used = struct.unpack_from('<I', data, 46)[0]
    if width != PICTURE_WIDTH or abs(height) != PICTURE_HEIGHT:
        raise ValueError(f'{path.name} is {width}x{abs(height)}, not {PICTURE_WIDTH}x{PICTURE_HEIGHT}')
    if bits_per_pixel not in (8, 24, 32) or compression not in (0, 3):
        raise ValueError(f'{path.name} uses {bits_per_pixel} bits per pixel, compression {compression}')
    stride = row_stride(bits_per_pixel)
    rows = [data[pixel_offset + row * stride:pixel_offset + row * stride + stride] for row in range(PICTURE_HEIGHT)]
    if height > 0:
        rows.reverse()
    if bits_per_pixel == 8:
        palette_offset = 14 + header_size
        palette = [tuple(data[palette_offset + index * 4 + 2 - channel] for channel in range(3))
                   for index in range(colors_used or PALETTE_COLORS)]
        palette += [(0, 0, 0)] * (PALETTE_COLORS - len(palette))
        return palette, b''.join(row[:PICTURE_WIDTH] for row in rows)
    pixel_bytes = bits_per_pixel // 8
    colors = [(row[x * pixel_bytes + 2], row[x * pixel_bytes + 1], row[x * pixel_bytes])
              for row in rows for x in range(PICTURE_WIDTH)]
    return quantize(colors)


def read_any_image(path):
    source = '[0:g:0]' if path.suffix.lower() in TILED_SUFFIXES else '[0:v:0]'
    result = subprocess.run([str(FFMPEG), '-v', 'error', '-i', str(path),
                             '-filter_complex', f'{source}{FIT_SCREEN_FILTER}[screen]', '-map', '[screen]', '-frames:v', '1',
                             '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True)
    expected = PICTURE_WIDTH * PICTURE_HEIGHT * RGB_BYTES
    if result.returncode != 0 or len(result.stdout) != expected:
        raise ValueError(f'{path.name} could not be converted: {result.stderr.decode(errors="replace").strip()}')
    pixels = result.stdout
    return quantize([tuple(pixels[offset:offset + RGB_BYTES]) for offset in range(0, expected, RGB_BYTES)])


def read_picture(path):
    if path.suffix.lower() == '.bmp':
        try:
            return read_bmp(path)
        except ValueError:
            pass
    return read_any_image(path)


def box_entry(box):
    channel, spread = widest_channel(box)
    return spread * sum(count for _, count in box), channel, box


def widest_channel(box):
    ranges = [max(color[channel] for color, _ in box) - min(color[channel] for color, _ in box) for channel in range(3)]
    widest = max(range(3), key=lambda channel: ranges[channel])
    return widest, ranges[widest]


def split_box(box, channel):
    box.sort(key=lambda entry: entry[0][channel])
    half = sum(count for _, count in box) / 2
    running = 0
    for position, (_, count) in enumerate(box[:-1]):
        running += count
        if running >= half:
            return box[:position + 1], box[position + 1:]
    return box[:-1], box[-1:]


def average_color(box):
    total = sum(count for _, count in box)
    return tuple(round(sum(color[channel] * count for color, count in box) / total) for channel in range(3))


def quantize(colors):
    colors = [tuple(channel >> DAC_SHIFT << DAC_SHIFT for channel in color) for color in colors]
    counts = {}
    for color in colors:
        counts[color] = counts.get(color, 0) + 1
    entries = [box_entry(list(counts.items()))]
    while len(entries) < PALETTE_COLORS:
        splittable = [position for position, entry in enumerate(entries) if len(entry[2]) > 1]
        if not splittable:
            break
        position = max(splittable, key=lambda candidate: entries[candidate][0])
        _, channel, box = entries.pop(position)
        entries.extend(box_entry(half) for half in split_box(box, channel))
    boxes = [box for _, _, box in entries]
    palette = [average_color(box) for box in boxes]
    palette += [(0, 0, 0)] * (PALETTE_COLORS - len(palette))
    index_of = {color: index for index, box in enumerate(boxes) for color, _ in box}
    return palette, bytes(index_of[color] for color in colors)


def picture_record(path):
    palette, pixels = read_picture(path)
    dac = bytes(channel >> DAC_SHIFT for color in palette for channel in color)
    return dac.ljust(PICTURE_PALETTE_SECTORS * SECTOR_SIZE, b'\x00') + pixels


def load_pictures(folder):
    records = []
    for path in sorted((path for path in folder.iterdir() if path.suffix.lower() in PICTURE_SUFFIXES), key=lambda path: path.name.lower()):
        try:
            records.append((path.name, picture_record(path)))
        except ValueError as problem:
            print(f'skipping picture: {problem}')
    return records


def place_pictures(floppy, records, free_ranges, catalog_lba, image_name):
    placed = []
    ranges = [list(free_range) for free_range in free_ranges]
    for name, record in records:
        free_range = next((candidate for candidate in ranges if candidate[1] - candidate[0] >= PICTURE_SECTORS), None)
        if free_range is None:
            print(f'{image_name}: no room for {name}')
            continue
        start = free_range[0] * SECTOR_SIZE
        floppy[start:start + len(record)] = record
        placed.append(free_range[0])
        free_range[0] += PICTURE_SECTORS
    catalog = CATALOG_MAGIC + struct.pack(f'<H{len(placed)}H', len(placed), *placed)
    catalog_start = catalog_lba * SECTOR_SIZE
    floppy[catalog_start:catalog_start + SECTOR_SIZE] = catalog.ljust(SECTOR_SIZE, b'\x00')
    print(f'{image_name}: {len(placed)} of {len(records)} pictures')
