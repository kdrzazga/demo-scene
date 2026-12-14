import re
from math import ceil, floor
from pathlib import Path

FOLDER = Path(__file__).parent
CELL = 8
SCREEN_COLUMNS = 40
GLYPH_ROWS = 6
LETTER_GAP = 2
WHITE = 1
NAME_ROWS = 13
LINES = [("FRUIT", 0, 1.55), ("MONSTER", 56, 1.3)]


def byte_list(text):
    return [int(value, 16) for value in re.findall(r"\$([0-9a-f]{2})", text)]


def load_alphabet():
    sizes = (FOLDER / "alphabet_glyph_sizes.asm").read_text(encoding="utf-8")
    characters = re.search(r'ALPHABET_CHARACTERS = "(\w+)"', sizes)[1]
    widths = [int(value) for value in re.search(r"List\(\)\.add\(([\d, ]+)\)", sizes)[1].split(",")]
    source = (FOLDER / "alphabet_glyphs.asm").read_text(encoding="utf-8")
    colors = byte_list(re.search(r"alphabetGlyphColors:\s+\.byte (.+)", source)[1])
    alphabet = {}
    for character, width, color in zip(characters, widths, colors):
        block = re.search(rf"alphabetGlyph{character}:\s+((?:\.byte .+\s*)+)", source)[1]
        alphabet[character] = width, color >> 4, byte_list(block)
    return alphabet


def glyph_pixels(width, data):
    return [
        [data[(y // CELL * width + x // CELL) * CELL + y % CELL] >> (7 - x % CELL) & 1 for x in range(width * CELL)]
        for y in range(GLYPH_ROWS * CELL)
    ]


def enlarged(pixels, scale):
    height, width = len(pixels), len(pixels[0])

    def pixel(x, y):
        return pixels[y][x] if 0 <= x < width and 0 <= y < height else 0

    def sample(x, y):
        source_x, source_y = (x + 0.5) / scale - 0.5, (y + 0.5) / scale - 0.5
        left, top = floor(source_x), floor(source_y)
        right_share, lower_share = source_x - left, source_y - top
        upper = pixel(left, top) * (1 - right_share) + pixel(left + 1, top) * right_share
        lower = pixel(left, top + 1) * (1 - right_share) + pixel(left + 1, top + 1) * right_share
        return int(upper * (1 - lower_share) + lower * lower_share >= 0.5)

    return [[sample(x, y) for x in range(ceil(width * scale))] for y in range(ceil(height * scale))]


def inked_width(pixels):
    return 1 + max(x for row in pixels for x, is_inked in enumerate(row) if is_inked)


def main():
    alphabet = load_alphabet()
    bitmap = bytearray(NAME_ROWS * SCREEN_COLUMNS * CELL)
    colors = bytearray([WHITE] * (NAME_ROWS * SCREEN_COLUMNS))
    for text, top, scale in LINES:
        letters = [(color, enlarged(glyph_pixels(width, data), scale)) for width, color, data in map(alphabet.get, text)]
        cell_widths = [ceil((inked_width(pixels) + LETTER_GAP) / CELL) for _, pixels in letters]
        if sum(cell_widths) > SCREEN_COLUMNS:
            raise SystemExit(f"{text} is too wide")
        first_inked_row = min(y for _, pixels in letters for y, row in enumerate(pixels) if any(row))
        column = (SCREEN_COLUMNS - sum(cell_widths)) // 2
        for (ink, pixels), cell_width in zip(letters, cell_widths):
            for y, row in enumerate(pixels[first_inked_row:], top):
                for x, is_inked in enumerate(row, column * CELL):
                    if is_inked:
                        cell = y // CELL * SCREEN_COLUMNS + x // CELL
                        bitmap[cell * CELL + y % CELL] |= 128 >> x % CELL
                        colors[cell] = ink << 4 | WHITE
            column += cell_width
    if any(bitmap[-SCREEN_COLUMNS * CELL + CELL - 1::CELL]):
        raise SystemExit("the last pixel line must stay empty for the screen mode switch")
    (FOLDER / "intro_name_bitmap.bin").write_bytes(bitmap)
    (FOLDER / "intro_name_colors.bin").write_bytes(colors)


main()
