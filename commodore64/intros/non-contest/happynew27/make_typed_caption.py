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
SCREEN_WIDTH = SCREEN_COLUMNS * CELL_SIZE
SCREEN_HEIGHT = SCREEN_ROWS * CELL_SIZE
DIAGONAL_STEP = 1.4
EMPTY_CELL_LEVEL = 0
LEVEL_PIXELS_PER_CELL = [32, 24, 16, 12, 8, 6, 4, 3, 2, 1]
LEVEL_DISTANCE_EDGES = [3, 5, 7, 9, 11, 14, 18, 23, 29]
BORDER_CELL_LEVEL = 11
PIXELS_PER_CELL_BY_STEP = [1, 2, 4, 8, 16, 32, 64]
BORDER_MARGIN = 10
BORDER_CURVE_RADIUS = 16
SMALLEST_DITHER_ISLAND = 400
CANVAS_PADDING = BORDER_MARGIN + BORDER_CURVE_RADIUS + 1
LEVEL_ROW_CHUNKS = [(0, 9), (9, 18), (18, 25)]
DITHER_ORDER = [
    [0, 32, 8, 40, 2, 34, 10, 42],
    [48, 16, 56, 24, 50, 18, 58, 26],
    [12, 44, 4, 36, 14, 46, 6, 38],
    [60, 28, 52, 20, 62, 30, 54, 22],
    [3, 35, 11, 43, 1, 33, 9, 41],
    [51, 19, 59, 27, 49, 17, 57, 25],
    [15, 47, 7, 39, 13, 45, 5, 37],
    [63, 31, 55, 23, 61, 29, 53, 21],
]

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


def caption_ink():
    return {
        (line_column * CELL_SIZE + x, line_row * CELL_SIZE + y)
        for line_row, letters in CAPTION_LINES
        for name, line_column in letters
        for x, y in ink_pixels(name)
    }


def distances_from(pixels):
    distances = [[0 if (x, y) in pixels else SCREEN_WIDTH for x in range(SCREEN_WIDTH)] for y in range(SCREEN_HEIGHT)]
    steps = [(-1, 0, 1), (0, -1, 1), (-1, -1, DIAGONAL_STEP), (1, -1, DIAGONAL_STEP)]
    for direction in (1, -1):
        for y in range(SCREEN_HEIGHT)[::direction]:
            for x in range(SCREEN_WIDTH)[::direction]:
                for step_x, step_y, length in steps:
                    near_x, near_y = x + step_x * direction, y + step_y * direction
                    if 0 <= near_x < SCREEN_WIDTH and 0 <= near_y < SCREEN_HEIGHT:
                        distances[y][x] = min(distances[y][x], distances[near_y][near_x] + length)
    return distances


def canvas_pixels():
    return {
        (x, y)
        for x in range(-CANVAS_PADDING, SCREEN_WIDTH + CANVAS_PADDING)
        for y in range(-CANVAS_PADDING, SCREEN_HEIGHT + CANVAS_PADDING)
    }


def neighbours(x, y):
    return (x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)


def grown(pixels, radius):
    disc = [
        (x, y)
        for x in range(-radius, radius + 1)
        for y in range(-radius, radius + 1)
        if x * x + y * y <= radius * radius
    ]
    edge = [pixel for pixel in pixels if any(near not in pixels for near in neighbours(*pixel))]
    return pixels | {(x + step_x, y + step_y) for x, y in edge for step_x, step_y in disc}


def islands_of(pixels):
    left = set(pixels)
    islands = []
    while left:
        pending = [left.pop()]
        island = set(pending)
        while pending:
            for near in neighbours(*pending.pop()):
                if near in left:
                    left.remove(near)
                    island.add(near)
                    pending.append(near)
        islands.append(island)
    return islands


def dithered_area(ink):
    canvas = canvas_pixels()
    far_from_caption = canvas - grown(ink, BORDER_MARGIN + BORDER_CURVE_RADIUS)
    beyond_canvas = {
        near for pixel in far_from_caption for near in neighbours(*pixel) if near not in canvas
    }
    smooth = grown(far_from_caption | beyond_canvas, BORDER_CURVE_RADIUS)
    on_screen = {(x, y) for x, y in smooth if 0 <= x < SCREEN_WIDTH and 0 <= y < SCREEN_HEIGHT}
    return set().union(*(island for island in islands_of(on_screen) if len(island) >= SMALLEST_DITHER_ISLAND))


def dither_level(distance):
    return 1 + sum(distance >= edge for edge in LEVEL_DISTANCE_EDGES)


def dither_cells():
    ink = caption_ink()
    area = dithered_area(ink)
    screen = {(x, y) for x in range(SCREEN_WIDTH) for y in range(SCREEN_HEIGHT)}
    line = {pixel for pixel in area if any(near in screen and near not in area for near in neighbours(*pixel))}
    letter_cells = {(x // CELL_SIZE, y // CELL_SIZE) for x, y in ink}
    assert not letter_cells & {(x // CELL_SIZE, y // CELL_SIZE) for x, y in area}, "Dither shares a cell with a letter"
    distances = distances_from(screen - area)

    def is_lit(x, y):
        level = dither_level(distances[y][x])
        return (x, y) in line or DITHER_ORDER[y % CELL_SIZE][x % CELL_SIZE] < LEVEL_PIXELS_PER_CELL[level - 1]

    levels = [[EMPTY_CELL_LEVEL] * SCREEN_COLUMNS for _ in range(SCREEN_ROWS)]
    border = {}
    for row in range(SCREEN_ROWS):
        for column in range(SCREEN_COLUMNS):
            cell = {(column * CELL_SIZE + x, row * CELL_SIZE + y) for x in range(CELL_SIZE) for y in range(CELL_SIZE)}
            if cell & line or (cell & area and cell - area):
                levels[row][column] = BORDER_CELL_LEVEL
                border[row, column] = [
                    sum(
                        0x80 >> x
                        for x in range(CELL_SIZE)
                        if (column * CELL_SIZE + x, y) in area and is_lit(column * CELL_SIZE + x, y)
                    )
                    for y in range(row * CELL_SIZE, (row + 1) * CELL_SIZE)
                ]
            elif cell & area:
                levels[row][column] = dither_level(sum(distances[y][x] for x, y in cell) / len(cell))
    return levels, border


def lit_below(pixels):
    return byte_line([sum(0x80 >> x for x in range(CELL_SIZE) if order[x] < pixels) for order in DITHER_ORDER])


def steps_to_fill(pixels):
    return 1 + next(step for step, shown in enumerate(PIXELS_PER_CELL_BY_STEP) if shown >= pixels)


def dither_step_lines():
    levels = range(1, len(LEVEL_PIXELS_PER_CELL) + 1)
    first_steps = [0, *levels, 0]
    step_counts = [0, *(steps_to_fill(pixels) for pixels in LEVEL_PIXELS_PER_CELL), len(PIXELS_PER_CELL_BY_STEP)]
    total = max(first + count for first, count in zip(first_steps, step_counts))
    return [
        f".const FILL_STEP_COUNT = {total}",
        ".macro DitherMasks() {",
        *(lit_below(pixels) for pixels in PIXELS_PER_CELL_BY_STEP),
        "}",
        ".macro LevelFirstSteps() {",
        byte_line(first_steps),
        "}",
        ".macro LevelStepCounts() {",
        byte_line(step_counts),
        "}",
    ]


def dither_level_lines():
    levels, border = dither_cells()
    lines = [f".const BORDER_CELL_LEVEL = {BORDER_CELL_LEVEL}", ".macro BorderCells() {"]
    lines += [byte_line(border[position]) for position in sorted(border, reverse=True)] + ["}"]
    for index, (first_row, end_row) in enumerate(LEVEL_ROW_CHUNKS):
        lines.append(f".macro DitherLevels{index}() {{")
        for row in levels[first_row:end_row]:
            lines.append(byte_line([left << 4 | right for left, right in zip(row[::2], row[1::2])]))
        lines.append("}")
    lines.append(".macro DitherPatterns() {")
    for pixels in LEVEL_PIXELS_PER_CELL:
        lines.append(lit_below(pixels))
    return lines + ["}"] + dither_step_lines()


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
    lines += dither_level_lines()
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\r\n")
    for name in names:
        print(name, GLYPH_CELLS + len(glyphs[name]) * CELL_SIZE, "bytes")


if __name__ == "__main__":
    main()
