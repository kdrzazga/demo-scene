import re
from pathlib import Path

HERE = Path(__file__).parent
ALPHABET = HERE.parent / "happynew27"
GLYPHS = ALPHABET / "alphabet_glyphs.asm"
SIZES = ALPHABET / "alphabet_glyph_sizes.asm"
OUTPUT = HERE / "greeting_data.asm"

LINES = [("MERRY", 5), ("CHRISTMAS", 13)]
SCREEN_COLUMNS = 40
GLYPH_ROWS = 6
CELL_BYTES = 8
CHARSET_CHARS = 256
SPACE_CHAR = 32
ROM_CHARS = 64
BLANK = bytes(CELL_BYTES)


def table(source, label):
    body = source.split(label + ":", 1)[1]
    lines = []
    for line in body.splitlines()[1:]:
        if not line.strip().startswith(".byte"):
            break
        lines.append(line.split(".byte", 1)[1])
    return ",".join(lines)


def numbers(text):
    return [int(value[1:], 16) if value.startswith("$") else int(value) for value in re.findall(r"\$[0-9a-f]+|\d+", text)]


def byte_rows(values, per_row=16):
    return "\n".join("    .byte " + ", ".join(f"${value:02x}" for value in values[start:start + per_row])
                     for start in range(0, len(values), per_row))


def main():
    source = GLYPHS.read_text(encoding="utf-8")
    characters = re.search(r'ALPHABET_CHARACTERS = "([^"]+)"', SIZES.read_text(encoding="utf-8")).group(1)
    widths = dict(zip(characters, numbers(table(source, "alphabetGlyphCellWidths"))))
    colors = dict(zip(characters, numbers(table(source, "alphabetGlyphColors"))))

    codes = {BLANK: SPACE_CHAR}
    free_codes = iter(range(ROM_CHARS, CHARSET_CHARS))
    maps = {}
    for letter in dict.fromkeys("".join(text for text, _ in LINES)):
        glyph = bytes(numbers(table(source, "alphabetGlyph" + letter)))
        assert len(glyph) == widths[letter] * GLYPH_ROWS * CELL_BYTES, letter
        cells = [glyph[start:start + CELL_BYTES] for start in range(0, len(glyph), CELL_BYTES)]
        for cell in cells:
            if cell not in codes:
                codes[cell] = next(free_codes)
        maps[letter] = [codes[cell] for cell in cells]

    charset = bytearray(CHARSET_CHARS * CELL_BYTES)
    for cell, code in codes.items():
        charset[code * CELL_BYTES:(code + 1) * CELL_BYTES] = cell
    letter_chars = charset[ROM_CHARS * CELL_BYTES:(max(codes.values()) + 1) * CELL_BYTES]

    letters, columns, rows = [], [], []
    for text, row in LINES:
        column = (SCREEN_COLUMNS - sum(widths[letter] for letter in text)) // 2
        for letter in text:
            letters.append(letter)
            columns.append(column)
            rows.append(row)
            column += widths[letter]

    parts = [
        f".const GREETING_LETTERS = {len(letters)}",
        f".const GREETING_FIRST_WORD_LETTERS = {len(LINES[0][0])}",
        f".const GREETING_LETTER_ROWS = {GLYPH_ROWS}",
        f".const GREETING_ROM_CHARS = {ROM_CHARS}",
        f".const GREETING_CHARSET_SIZE = {len(letter_chars)}",
        "",
        ".macro GreetingLetters() {",
        "greetingRows:", byte_rows(rows),
        "greetingColumns:", byte_rows(columns),
        "greetingWidths:", byte_rows([widths[letter] for letter in letters]),
        "greetingColors:", byte_rows([colors[letter] >> 4 for letter in letters]),
        "greetingMapsLow:", "    .byte " + ", ".join(f"<greetingMap{letter}" for letter in letters),
        "greetingMapsHigh:", "    .byte " + ", ".join(f">greetingMap{letter}" for letter in letters),
    ]
    for letter, cells in maps.items():
        parts += [f"greetingMap{letter}:", byte_rows(cells, widths[letter])]
    parts += ["}", "", ".macro GreetingCharset() {", byte_rows(letter_chars), "}", ""]
    OUTPUT.write_text("\n".join(parts), encoding="utf-8", newline="\r\n")
    print(f"{len(codes)} characters, {len(letter_chars)} charset bytes, {sum(map(len, maps.values()))} map bytes")


main()
