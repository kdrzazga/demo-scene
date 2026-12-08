from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FONT_PATH = Path(__file__).parents[2] / 'common' / 'fonts' / 'C64_Pro_Mono-STYLE.ttf'
UPPERCASE_BANK = 0xE000
CELL_PIXELS = 8
RENDER_SCALE = 8
SCREEN_CODES = 128


def screen_code_to_petscii(screen_code):
    if screen_code < 32:
        return screen_code + 64
    if screen_code < 64:
        return screen_code
    if screen_code < 96:
        return screen_code + 32
    return screen_code + 64


def glyph_rows(font, petscii):
    size = CELL_PIXELS * RENDER_SCALE
    image = Image.new('L', (size, size), 0)
    ImageDraw.Draw(image).text((0, 0), chr(UPPERCASE_BANK + petscii), font=font, fill=255)
    rows = bytearray()
    half_pixel = RENDER_SCALE // 2
    for row in range(CELL_PIXELS):
        bits = 0
        for column in range(CELL_PIXELS):
            sample = image.getpixel((column * RENDER_SCALE + half_pixel, row * RENDER_SCALE + half_pixel))
            if sample > 127:
                bits |= 0x80 >> column
        rows.append(bits)
    return bytes(rows)


def main():
    font = ImageFont.truetype(str(FONT_PATH), CELL_PIXELS * RENDER_SCALE)
    charset = b''.join(glyph_rows(font, screen_code_to_petscii(code)) for code in range(SCREEN_CODES))
    output = Path(__file__).parent / 'charset.bin'
    output.write_bytes(charset)
    print(f'{output.name}: {len(charset)} bytes, {SCREEN_CODES} screen codes')


if __name__ == '__main__':
    main()
