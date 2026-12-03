from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
PICTURE = HERE / "alfabet(1).art"
OUTPUT = HERE / "alphabet_glyphs.asm"
SIZES_OUTPUT = HERE / "alphabet_glyph_sizes.asm"

LOAD_ADDRESS_SIZE = 2
BITMAP_SIZE = 8000
SCREEN_SIZE = 1000
WIDTH, HEIGHT = 320, 200
CELL_SIZE = 8
CELL_COLUMNS = 40
PAPER = 1
LINES = ["ABCDEFGHIJKL", "MNOPQRSTU", "VWXYZ", "123456789", "0"]
CHARACTERS = "".join(LINES)
LETTER_GAP_PIXELS = 2
PURPLE = 4
INK_OVERRIDES = {"C": PURPLE, "R": PURPLE, "Z": PURPLE, "L": PURPLE}
LETTERS_WITHOUT_STRAY_PIXELS = "NFK4"


def pixel_colors(data):
    body = data[LOAD_ADDRESS_SIZE:]
    bitmap, screen = body[:BITMAP_SIZE], body[BITMAP_SIZE:BITMAP_SIZE + SCREEN_SIZE]

    def color_at(x, y):
        cell = (y // CELL_SIZE) * CELL_COLUMNS + x // CELL_SIZE
        ink = (bitmap[cell * CELL_SIZE + y % CELL_SIZE] >> (7 - x % CELL_SIZE)) & 1
        return screen[cell] >> 4 if ink else screen[cell] & 15

    return [[color_at(x, y) for x in range(WIDTH)] for y in range(HEIGHT)]


def ink_shapes(colors):
    visited = set()
    shapes = []
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if (x, y) in visited or colors[y][x] == PAPER:
                continue
            visited.add((x, y))
            pending, shape = [(x, y)], []
            while pending:
                px, py = pending.pop()
                shape.append((px, py))
                for nx in (px - 1, px, px + 1):
                    for ny in (py - 1, py, py + 1):
                        inside = 0 <= nx < WIDTH and 0 <= ny < HEIGHT
                        if inside and (nx, ny) not in visited and colors[ny][nx] != PAPER:
                            visited.add((nx, ny))
                            pending.append((nx, ny))
            shapes.append(shape)
    return shapes


def letters_by_line(shapes):
    assert len(shapes) == len(CHARACTERS), f"found {len(shapes)} shapes, expected {len(CHARACTERS)}"
    by_center = sorted(shapes, key=lambda shape: sum(y for _, y in shape) / len(shape))
    lines = []
    start = 0
    for line in LINES:
        line_shapes = sorted(by_center[start:start + len(line)], key=lambda shape: min(x for x, _ in shape))
        line_top = min(y for shape in line_shapes for _, y in shape)
        line_bottom = max(y for shape in line_shapes for _, y in shape)
        lines.append((line, line_shapes, line_top, line_bottom - line_top + 1))
        start += len(line)
    glyph_cell_rows = -(-max(height for _, _, _, height in lines) // CELL_SIZE)
    letters = {}
    for line, line_shapes, line_top, height in lines:
        block_top = line_top - (glyph_cell_rows * CELL_SIZE - height) // 2
        for character, shape in zip(line, line_shapes):
            letters[character] = (shape, block_top)
    return letters, glyph_cell_rows


def glyph(character, shape, block_top, glyph_cell_rows, colors):
    ink = Counter(colors[y][x] for x, y in shape).most_common(1)[0][0]
    if character in LETTERS_WITHOUT_STRAY_PIXELS:
        shape = [(x, y) for x, y in shape if colors[y][x] == ink]
    ink = INK_OVERRIDES.get(character, ink)
    left = min(x for x, _ in shape)
    width = max(x for x, _ in shape) - left + 1
    cell_width = -(-(width + LETTER_GAP_PIXELS) // CELL_SIZE)
    lit = {(x - left, y - block_top) for x, y in shape}
    bitmap = []
    for cell_row in range(glyph_cell_rows):
        for cell_column in range(cell_width):
            for line in range(CELL_SIZE):
                y = cell_row * CELL_SIZE + line
                value = 0
                for bit in range(CELL_SIZE):
                    if (cell_column * CELL_SIZE + bit, y) in lit:
                        value |= 0x80 >> bit
                bitmap.append(value)
    return cell_width, ink, bitmap


def size_lines(glyphs, glyph_cell_rows):
    widths = [glyphs[character][0] for character in CHARACTERS]
    return [
        f'.const ALPHABET_CHARACTERS = "{CHARACTERS}"',
        f".const ALPHABET_GLYPH_CELL_ROWS = {glyph_cell_rows}",
        f".const ALPHABET_PAPER = {PAPER}",
        ".const ALPHABET_GLYPH_CELL_WIDTHS = List().add(" + ", ".join(str(width) for width in widths) + ").lock()",
    ]


def asm_lines(glyphs):
    widths = [glyphs[character][0] for character in CHARACTERS]
    lines = [
        "alphabetGlyphCellWidths:",
        "    .byte " + ", ".join(str(width) for width in widths),
        "alphabetGlyphColors:",
        "    .byte " + ", ".join(f"${glyphs[character][1] << 4 | PAPER:02x}" for character in CHARACTERS),
        "alphabetGlyphsLow:",
        "    .byte " + ", ".join(f"<alphabetGlyph{character}" for character in CHARACTERS),
        "alphabetGlyphsHigh:",
        "    .byte " + ", ".join(f">alphabetGlyph{character}" for character in CHARACTERS),
    ]
    for character in CHARACTERS:
        bitmap = glyphs[character][2]
        lines.append(f"alphabetGlyph{character}:")
        for start in range(0, len(bitmap), 16):
            lines.append("    .byte " + ", ".join(f"${value:02x}" for value in bitmap[start:start + 16]))
    return lines


def main():
    colors = pixel_colors(PICTURE.read_bytes())
    letters, glyph_cell_rows = letters_by_line(ink_shapes(colors))
    glyphs = {
        character: glyph(character, shape, block_top, glyph_cell_rows, colors)
        for character, (shape, block_top) in letters.items()
    }
    SIZES_OUTPUT.write_text("\n".join(size_lines(glyphs, glyph_cell_rows)) + "\n")
    OUTPUT.write_text("\n".join(asm_lines(glyphs)) + "\n")
    total = sum(len(bitmap) for _, _, bitmap in glyphs.values())
    print(f"wrote {OUTPUT.name}: {len(glyphs)} glyphs, {glyph_cell_rows} cell rows, {total} bitmap bytes")
    for character in CHARACTERS:
        print(character, glyphs[character][0], glyphs[character][1])


if __name__ == "__main__":
    main()
