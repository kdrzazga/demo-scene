import subprocess
from pathlib import Path

FFMPEG = Path('D:/ffmpeg/bin/ffmpeg.exe')
LOGO_WIDTH = 304
LOGO_HEIGHT = 74
PIXELS_PER_BYTE = 4
BITS_PER_PIXEL = 2
RGB_BYTES = 3
BYTES_PER_LINE = 16
CGA_BLACK = 0
CGA_CYAN = 1
CGA_MAGENTA = 2
CGA_WHITE = 3
BAND_COLORS = (CGA_CYAN, CGA_MAGENTA)
SMALLEST_BAND_PATCH = 25
LONGEST_GAP_TO_GLYPH = 6
WIDEST_ENCLOSED_GAP = 18
SOURCE_COLORS = {
    (0, 0, 0): CGA_BLACK,
    (192, 181, 57): CGA_BLACK,
    (255, 255, 255): CGA_WHITE,
    (0, 0, 255): CGA_CYAN,
    (0, 0, 128): CGA_CYAN,
    (255, 0, 0): CGA_MAGENTA,
    (128, 0, 0): CGA_MAGENTA,
}
EDGE_NEIGHBOURS = [(1, 0), (-1, 0), (0, 1), (0, -1)]
ALL_NEIGHBOURS = [(dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy]


def nearest_cga_index(color):
    anchor = min(SOURCE_COLORS, key=lambda source: sum((a - b) ** 2 for a, b in zip(source, color)))
    return SOURCE_COLORS[anchor]


def converted_logo(image):
    result = subprocess.run([str(FFMPEG), '-v', 'error', '-i', str(image), '-vf', f'scale={LOGO_WIDTH}:{LOGO_HEIGHT}:flags=area',
                             '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True, check=True)
    rgb = result.stdout
    flat = [nearest_cga_index(tuple(rgb[offset:offset + RGB_BYTES])) for offset in range(0, len(rgb), RGB_BYTES)]
    return [flat[y * LOGO_WIDTH:(y + 1) * LOGO_WIDTH] for y in range(LOGO_HEIGHT)]


def neighbours(x, y, offsets):
    for dx, dy in offsets:
        if 0 <= x + dx < LOGO_WIDTH and 0 <= y + dy < LOGO_HEIGHT:
            yield x + dx, y + dy


def patch_at(pixels, x, y, seen):
    color = pixels[y][x]
    patch = [(x, y)]
    seen.add((x, y))
    for px, py in patch:
        for nx, ny in neighbours(px, py, EDGE_NEIGHBOURS):
            if (nx, ny) not in seen and pixels[ny][nx] == color:
                seen.add((nx, ny))
                patch.append((nx, ny))
    return patch


def is_thick_band_pixel(pixels, x, y):
    color = pixels[y][x]
    same = lambda nx, ny: 0 <= nx < LOGO_WIDTH and 0 <= ny < LOGO_HEIGHT and pixels[ny][nx] == color
    return (same(x - 1, y) or same(x + 1, y)) and (same(x, y - 1) or same(x, y + 1))


def remove_band_lines(pixels):
    thin = [(x, y) for y in range(LOGO_HEIGHT) for x in range(LOGO_WIDTH)
            if pixels[y][x] in BAND_COLORS and not is_thick_band_pixel(pixels, x, y)]
    for x, y in thin:
        pixels[y][x] = CGA_BLACK


def remove_band_specks(pixels):
    seen = set()
    for y in range(LOGO_HEIGHT):
        for x in range(LOGO_WIDTH):
            if (x, y) in seen or pixels[y][x] not in BAND_COLORS:
                continue
            patch = patch_at(pixels, x, y, seen)
            if len(patch) < SMALLEST_BAND_PATCH:
                for px, py in patch:
                    pixels[py][px] = CGA_BLACK


def fill_right_notch(pixels):
    right_edge = max(x for row in pixels for x, pixel in enumerate(row) if pixel in BAND_COLORS)
    for row in pixels:
        band = [x for x, pixel in enumerate(row) if pixel in BAND_COLORS]
        if band:
            for x in range(band[-1] + 1, right_edge + 1):
                row[x] = row[band[-1]]


def row_band(row):
    band = [x for x, pixel in enumerate(row) if pixel in BAND_COLORS]
    if not band:
        return None
    cyan = sum(row[x] == CGA_CYAN for x in band)
    color = CGA_CYAN if cyan * 2 >= len(band) else CGA_MAGENTA
    left = band[0]
    for gap in range(1, LONGEST_GAP_TO_GLYPH + 1):
        if left - gap < 0:
            break
        if row[left - gap] == CGA_WHITE:
            left = left - gap + 1
            break
    return color, left, band[-1]


def is_enclosed_by_glyph(row, x):
    left = next((x - gap for gap in range(1, WIDEST_ENCLOSED_GAP + 1) if x - gap >= 0 and row[x - gap] == CGA_WHITE), None)
    right = next((x + gap for gap in range(1, WIDEST_ENCLOSED_GAP + 1) if x + gap < len(row) and row[x + gap] == CGA_WHITE), None)
    return left is not None and right is not None and right - left <= WIDEST_ENCLOSED_GAP


def outline_glyphs(pixels):
    bands = [row_band(row) for row in pixels]
    reworked = []
    for y, row in enumerate(pixels):
        new_row = []
        for x, pixel in enumerate(row):
            if pixel == CGA_WHITE:
                new_row.append(CGA_WHITE)
            elif any(pixels[ny][nx] == CGA_WHITE for nx, ny in neighbours(x, y, ALL_NEIGHBOURS)):
                new_row.append(CGA_BLACK)
            elif bands[y] and bands[y][1] <= x <= bands[y][2]:
                new_row.append(bands[y][0])
            elif not bands[y] and y > 0 and reworked[y - 1][x] in BAND_COLORS and is_enclosed_by_glyph(row, x):
                new_row.append(reworked[y - 1][x])
            else:
                new_row.append(CGA_BLACK)
        reworked.append(new_row)
    return reworked


def logo_pixels(image):
    pixels = converted_logo(image)
    remove_band_lines(pixels)
    remove_band_specks(pixels)
    pixels = outline_glyphs(pixels)
    return [pixel for row in pixels for pixel in row]


def packed(pixels):
    data = bytearray()
    for start in range(0, len(pixels), PIXELS_PER_BYTE):
        value = 0
        for pixel in pixels[start:start + PIXELS_PER_BYTE]:
            value = value << BITS_PER_PIXEL | pixel
        data.append(value)
    return data


def write_logo_source(image, output):
    data = packed(logo_pixels(image))
    lines = [f'.equ INTRO_LOGO_WIDTH, {LOGO_WIDTH}', f'.equ INTRO_LOGO_HEIGHT, {LOGO_HEIGHT}', 'intro_logo:']
    for start in range(0, len(data), BYTES_PER_LINE):
        lines.append('    .byte ' + ', '.join(str(value) for value in data[start:start + BYTES_PER_LINE]))
    output.write_text('\n'.join(lines) + '\n', encoding='ascii')
