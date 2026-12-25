import struct
import zlib
from pathlib import Path

HERE = Path(__file__).parent
GLYPH_FOLDER = HERE / "alph-gr"
OUTPUT = HERE / "typed_caption.asm"

PNG_SIGNATURE_SIZE = 8
RGB_BYTES = 3
INK_THRESHOLD = 170
CELL_SIZE = 8
GLYPH_CELLS = 8
SCREEN_COLUMNS = 40
SCREEN_ROWS = 25

GLYPH_OFFSETS = {
    "k": (0, 1),
    "o": (0, 5),
    "m": (4, 10),
    "d": (6, 2),
    "a": (0, 4),
    "and": (2, 1),
    "i": (0, 2),
    "g": (2, 10),
    "plus": (2, 17),
}
CAPTION_LINES = [
    (0, [("k", 0), ("o", 6), ("m", 13), ("o", 20), ("d", 26), ("a", 32)]),
    (8, [("and", 17)]),
    (15, [("a", 0), ("m", 6), ("i", 13), ("g", 20), ("a", 28), ("plus", 34)]),
]


def paeth(left, up, corner):
    estimate = left + up - corner
    return min((left, up, corner), key=lambda value: abs(estimate - value))


def png_rows(path):
    data = path.read_bytes()
    position = PNG_SIGNATURE_SIZE
    compressed = b""
    while position < len(data):
        size, kind = struct.unpack(">I4s", data[position:position + 8])
        body = data[position + 8:position + 8 + size]
        position += size + 12
        if kind == b"IHDR":
            width, height, depth, color_type, _, _, interlace = struct.unpack(">IIBBBBB", body)
            assert (depth, color_type, interlace) == (8, 2, 0), f"{path.name} must be a plain 24-bit RGB PNG"
        if kind == b"IDAT":
            compressed += body
    raw = zlib.decompress(compressed)
    stride = width * RGB_BYTES
    previous = bytearray(stride)
    rows = []
    for y in range(height):
        start = y * (stride + 1)
        row_filter = raw[start]
        row = bytearray(raw[start + 1:start + 1 + stride])
        for index in range(stride):
            left = row[index - RGB_BYTES] if index >= RGB_BYTES else 0
            corner = previous[index - RGB_BYTES] if index >= RGB_BYTES else 0
            up = previous[index]
            predictions = (0, left, up, (left + up) // 2, paeth(left, up, corner))
            row[index] = (row[index] + predictions[row_filter]) & 0xFF
        rows.append([sum(row[x:x + RGB_BYTES]) // RGB_BYTES for x in range(0, stride, RGB_BYTES)])
        previous = row
    return rows


def ink_pixels(name):
    rows = png_rows(GLYPH_FOLDER / f"{name}.png")
    ink = [(x, y) for y, row in enumerate(rows) for x, value in enumerate(row) if value < INK_THRESHOLD]
    left = min(x for x, _ in ink)
    top = min(y for _, y in ink)
    offset_x, offset_y = GLYPH_OFFSETS[name]
    return [(x - left + offset_x, y - top + offset_y) for x, y in ink]


def glyph_cells(name):
    cells = {}
    for x, y in ink_pixels(name):
        cell = cells.setdefault((y // CELL_SIZE, x // CELL_SIZE), [0] * CELL_SIZE)
        cell[y % CELL_SIZE] |= 0x80 >> (x % CELL_SIZE)
    assert all(row < GLYPH_CELLS and column < GLYPH_CELLS for row, column in cells), f"{name} is too big"
    return cells


def assert_letters_do_not_share_cells(glyphs):
    taken = set()
    for line_row, letters in CAPTION_LINES:
        for name, line_column in letters:
            cells = {(line_row + row, line_column + column) for row, column in glyphs[name]}
            assert not cells & taken, f"{name} at column {line_column} overlaps another letter"
            assert all(row < SCREEN_ROWS and column < SCREEN_COLUMNS for row, column in cells), f"{name} is off screen"
            taken |= cells


def plus_screen_offsets(glyphs):
    (row, column), = [(row, column) for row, line in CAPTION_LINES for name, column in line if name == "plus"]
    return sorted((row + cell_row) * SCREEN_COLUMNS + column + cell_column for cell_row, cell_column in glyphs["plus"])


def and_bounds():
    (row, column), = [(row, column) for row, line in CAPTION_LINES for name, column in line if name == "and"]
    ink = [(column * CELL_SIZE + x, row * CELL_SIZE + y) for x, y in ink_pixels("and")]
    xs, ys = zip(*ink)
    return min(xs), max(xs) + 1, min(ys), max(ys) + 1


def byte_line(values):
    return "    .byte " + ", ".join(f"${value:02x}" for value in values)


def glyph_lines(name, cells):
    masks = [sum(0x80 >> column for column in range(GLYPH_CELLS) if (row, column) in cells) for row in range(GLYPH_CELLS)]
    lines = [f".macro TypedGlyphData_{name}() {{", byte_line(masks)]
    lines += [byte_line(cells[position]) for position in sorted(cells)]
    return lines + ["}"]


def main():
    glyphs = {name: glyph_cells(name) for name in GLYPH_OFFSETS}
    assert_letters_do_not_share_cells(glyphs)
    names = list(GLYPH_OFFSETS)
    letters = [(name, row, column) for row, line in CAPTION_LINES for name, column in line]
    plus_offsets = plus_screen_offsets(glyphs)
    and_left, and_right, and_top, and_bottom = and_bounds()
    lines = [
        f".const TYPED_LETTER_COUNT = {len(letters)}",
        ".const TYPED_LETTER_GLYPHS = List().add(" + ", ".join(str(names.index(name)) for name, _, _ in letters) + ").lock()",
        ".const TYPED_LETTER_ROWS = List().add(" + ", ".join(str(row) for _, row, _ in letters) + ").lock()",
        ".const TYPED_LETTER_COLUMNS = List().add(" + ", ".join(str(column) for _, _, column in letters) + ").lock()",
        ".const TYPED_LINE_ROWS = List().add(" + ", ".join(str(row) for row, _ in CAPTION_LINES) + ").lock()",
        f".const TYPED_AND_LEFT = {and_left}",
        f".const TYPED_AND_RIGHT = {and_right}",
        f".const TYPED_AND_TOP = {and_top}",
        f".const TYPED_AND_BOTTOM = {and_bottom}",
        f".const TYPED_PLUS_FIRST_CELL = {plus_offsets[0]}",
        f".const TYPED_PLUS_CELL_COUNT = {len(plus_offsets)}",
        "typedPlusCells:",
        byte_line([offset - plus_offsets[0] for offset in plus_offsets]),
        "typedGlyphsLow:",
        "    .byte " + ", ".join(f"<typedGlyph_{name}" for name in names),
        "typedGlyphsHigh:",
        "    .byte " + ", ".join(f">typedGlyph_{name}" for name in names),
    ]
    for name in names:
        lines += glyph_lines(name, glyphs[name])
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\r\n")
    for name in names:
        print(name, GLYPH_CELLS + len(glyphs[name]) * CELL_SIZE, "bytes")


if __name__ == "__main__":
    main()
