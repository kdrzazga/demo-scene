from collections import Counter
from pathlib import Path

from PIL import Image

SCREEN_WIDTH = 320
SCREEN_HEIGHT = 200
PLANES_OFFSET = 80

PALETTE = [
    (0, 0, 0),
    (255, 255, 255),
    (175, 60, 88),
    (115, 133, 255),
    (255, 255, 70),
    (148, 148, 148),
    (119, 83, 0),
    (98, 98, 98),
    (183, 99, 30),
    (44, 61, 236),
]


def nearest_palette_index(color):
    return min(range(len(PALETTE)), key=lambda i: sum((a - b) ** 2 for a, b in zip(color, PALETTE[i])))


def dominant_color(pixels, left, top, right, bottom):
    exact = Counter()
    for y in range(top, bottom):
        for x in range(left, right):
            color = pixels[x, y]
            if color in PALETTE:
                exact[color] += 1
    if exact:
        return PALETTE.index(exact.most_common(1)[0][0])
    center = pixels[(left + right) // 2, (top + bottom) // 2]
    return nearest_palette_index(center)


def downsample(source):
    pixels = source.load()
    scale_x = source.width / SCREEN_WIDTH
    scale_y = source.height / SCREEN_HEIGHT
    indices = []
    for row in range(SCREEN_HEIGHT):
        top = int(row * scale_y + 0.5)
        bottom = max(top + 1, int((row + 1) * scale_y - 0.5))
        for column in range(SCREEN_WIDTH):
            left = int(column * scale_x + 0.5)
            right = max(left + 1, int((column + 1) * scale_x - 0.5))
            indices.append(dominant_color(pixels, left, top, right, bottom))
    return indices


def to_planes(indices):
    planes = []
    for plane in range(4):
        data = bytearray()
        for offset in range(0, len(indices), 8):
            byte = 0
            for bit, index in enumerate(indices[offset:offset + 8]):
                if index >> plane & 1:
                    byte |= 0x80 >> bit
            data.append(byte)
        planes.append(bytes(data))
    return planes


def dac_palette():
    data = bytearray()
    for index in range(16):
        red, green, blue = PALETTE[index] if index < len(PALETTE) else (0, 0, 0)
        data += bytes((red >> 2, green >> 2, blue >> 2))
    return bytes(data)


def ega_200_line_color(attribute):
    intensity = 0x55 if attribute & 0x10 else 0
    red = (0xAA if attribute & 4 else 0) + intensity
    green = (0xAA if attribute & 2 else 0) + intensity
    blue = (0xAA if attribute & 1 else 0) + intensity
    if attribute == 0x06:
        green = 0x55
    return red, green, blue


EGA_200_LINE_ATTRIBUTES = [base | intensity for intensity in (0, 0x10) for base in range(8)]


def nearest_ega_attribute(color):
    return min(
        EGA_200_LINE_ATTRIBUTES,
        key=lambda attribute: sum((a - b) ** 2 for a, b in zip(color, ega_200_line_color(attribute))),
    )


def ega_attribute_palette():
    attributes = [nearest_ega_attribute(PALETTE[index]) if index < len(PALETTE) else 0 for index in range(16)]
    return bytes(attributes) + b'\x00'


def picture_header():
    return (dac_palette() + ega_attribute_palette()).ljust(PLANES_OFFSET, b'\x00')


def save_preview(indices, colors, path):
    preview = Image.new('RGB', (SCREEN_WIDTH, SCREEN_HEIGHT))
    preview.putdata([colors[index] for index in indices])
    preview.save(path)


def main():
    folder = Path(__file__).parent
    source = Image.open(folder / 'source.png').convert('RGB')
    indices = downsample(source)
    save_preview(indices, PALETTE, folder / 'preview_320x200.png')
    ega_colors = [ega_200_line_color(attribute) for attribute in ega_attribute_palette()]
    save_preview(indices, ega_colors, folder / 'preview_real_ega.png')
    (folder / 'picture.bin').write_bytes(picture_header() + b''.join(to_planes(indices)))


if __name__ == '__main__':
    main()
