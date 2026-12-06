from pathlib import Path

from edit_champagne_kla import CELL_COLUMNS, CELL_HEIGHT, CELL_WIDTH, HEIGHT, WIDTH, decode
from make_logo_captions import FONT, GLYPH_ROWS, LETTER_GAP, LETTER_BITS, SCALE_X, SCALE_Y

BLUE = 6
CAPTION = "LOADING"
CAPTION_COLOR = BLUE
RIGHT_MARGIN = 4
BOTTOM_MARGIN = 9
LOADING_FONT = {
    **FONT,
    "L": ["#..", "#..", "#..", "#..", "#..", "#..", "###"],
    "G": [".##", "#..", "#..", "#.#", "#.#", "#.#", ".##"],
}

HERE = Path(__file__).parent
PICTURE = HERE / "champagne.kla"
OUTPUT = HERE / "loading_caption.asm"


def caption_columns(text):
    columns = []
    for index, character in enumerate(text):
        glyph = LOADING_FONT[character]
        columns.extend([[glyph[row][x] == "#" for row in range(GLYPH_ROWS)] for x in range(len(glyph[0]))])
        if index < len(text) - 1:
            columns.extend([[False] * GLYPH_ROWS] * LETTER_GAP)
    return columns


def caption_pixels(text):
    columns = caption_columns(text)
    left = WIDTH - RIGHT_MARGIN - len(columns) * SCALE_X
    top = HEIGHT - BOTTOM_MARGIN - GLYPH_ROWS * SCALE_Y
    pixels = set()
    for column_index, column in enumerate(columns):
        for row, lit in enumerate(column):
            if lit:
                for dx in range(SCALE_X):
                    for dy in range(SCALE_Y):
                        pixels.add((left + column_index * SCALE_X + dx, top + row * SCALE_Y + dy))
    return pixels


def caption_rows(pixels, background_pixels):
    rows = []
    first_cell = min(x for x, _ in pixels) // CELL_WIDTH
    last_cell = max(x for x, _ in pixels) // CELL_WIDTH
    for cell_row in sorted({y // CELL_HEIGHT for _, y in pixels}):
        bitmap = []
        for cell_column in range(first_cell, last_cell + 1):
            for line in range(CELL_HEIGHT):
                y = cell_row * CELL_HEIGHT + line
                value = 0
                for pair in range(CELL_WIDTH):
                    x = cell_column * CELL_WIDTH + pair
                    assert background_pixels[y][x], f"caption overlaps the picture at {x},{y}"
                    if (x, y) in pixels:
                        value |= LETTER_BITS << (6 - pair * 2)
                bitmap.append(value)
        rows.append((cell_row * CELL_COLUMNS + first_cell, last_cell - first_cell + 1, bitmap))
    return rows


def asm_lines(rows):
    lines = [".macro DrawLoadingCaption(bitmap, screen) {"]
    for index, (cell, cell_count, bitmap) in enumerate(rows):
        lines += [
            f"    ldx #{len(bitmap)}",
            "!copyBitmap:",
            f"    lda loadingCaptionRow{index} - 1,x",
            f"    sta bitmap + {cell * CELL_HEIGHT} - 1,x",
            "    dex",
            "    bne !copyBitmap-",
            f"    ldx #{cell_count}",
            f"    lda #${CAPTION_COLOR << 4 | CAPTION_COLOR:02x}",
            "!paintScreen:",
            f"    sta screen + {cell} - 1,x",
            "    dex",
            "    bne !paintScreen-",
        ]
    lines.append("}")
    for index, (_, _, bitmap) in enumerate(rows):
        lines.append(f"loadingCaptionRow{index}:")
        for start in range(0, len(bitmap), 16):
            lines.append("    .byte " + ", ".join(f"${value:02x}" for value in bitmap[start:start + 16]))
    return lines


def main():
    pixels, background = decode(PICTURE.read_bytes())
    background_pixels = [[value == background for value in row] for row in pixels]
    rows = caption_rows(caption_pixels(CAPTION), background_pixels)
    OUTPUT.write_text("\n".join(asm_lines(rows)) + "\n")
    print(f"wrote {OUTPUT.name}: {len(rows)} cell rows of {rows[0][1]} cells")


if __name__ == "__main__":
    main()
