GLYPH_WIDTH = 6
GLYPH_HEIGHT = 8
BYTES_PER_LINE = 16
BITS_PER_BYTE = 8
BOTTOM_ROW = GLYPH_HEIGHT - 1
GLYPHS = {
    ' ': ['......'] * 8,
    '_': ['......'] * 7 + ['######'],
    '|': ['..#...'] * 8,
    '/': ['.....#', '....#.', '....#.', '...#..', '..#...', '.#....', '.#....', '#.....'],
    '\\': ['#.....', '.#....', '.#....', '..#...', '...#..', '....#.', '....#.', '.....#'],
    '(': ['....#.', '...#..', '..#...', '..#...', '..#...', '..#...', '...#..', '....#.'],
    ')': ['.#....', '..#...', '...#..', '...#..', '...#..', '...#..', '..#...', '.#....'],
    '<': ['......', '....#.', '...#..', '..#...', '.#....', '..#...', '...#..', '....#.'],
    '>': ['......', '.#....', '..#...', '...#..', '....#.', '...#..', '..#...', '.#....'],
    "'": ['..#...', '..#...', '..#...', '......', '......', '......', '......', '......'],
    '.': ['......'] * 6 + ['..##..', '..##..'],
}


def glyph_bottom_pixels(character):
    return [x for x, pixel in enumerate(GLYPHS[character][BOTTOM_ROW]) if pixel == '#']


def joined_underscores(lines, columns):
    canvas = [[GLYPHS[character][glyph_row] for character in line.ljust(columns)] for line in lines for glyph_row in range(GLYPH_HEIGHT)]
    canvas = [list(''.join(row)) for row in canvas]
    for line_index, line in enumerate(lines):
        padded = line.ljust(columns)
        below = lines[line_index + 1].ljust(columns) if line_index + 1 < len(lines) else ' ' * columns
        bottom = line_index * GLYPH_HEIGHT + BOTTOM_ROW
        for column, character in enumerate(padded):
            if character != '_':
                continue
            for neighbour_column, toward_left in ((column - 1, True), (column + 1, False)):
                if not 0 <= neighbour_column < columns:
                    continue
                neighbour = padded[neighbour_column]
                if neighbour == ' ':
                    if below[neighbour_column] != '|':
                        continue
                    reach = glyph_bottom_pixels('|')
                else:
                    reach = glyph_bottom_pixels(neighbour)
                if not reach:
                    continue
                start = neighbour_column * GLYPH_WIDTH
                span = range(reach[-1], GLYPH_WIDTH) if toward_left else range(0, reach[0] + 1)
                for x in span:
                    canvas[bottom][start + x] = '#'
    return [''.join(row) for row in canvas]


def art_bitmap(text_path):
    lines = text_path.read_text(encoding='utf-8').rstrip('\n').split('\n')
    columns = max(len(line) for line in lines)
    width = columns * GLYPH_WIDTH
    row_bytes = (width + BITS_PER_BYTE - 1) // BITS_PER_BYTE
    rows = []
    for pixels in joined_underscores(lines, columns):
        pixels = pixels.ljust(row_bytes * BITS_PER_BYTE, '.')
        rows.append(bytes(int(pixels[start:start + BITS_PER_BYTE].replace('.', '0').replace('#', '1'), 2)
                          for start in range(0, len(pixels), BITS_PER_BYTE)))
    return width, len(rows), row_bytes, b''.join(rows)


def write_art_source(text_path, output):
    width, height, row_bytes, data = art_bitmap(text_path)
    lines = [f'.equ INTRO_ART_WIDTH, {width}', f'.equ INTRO_ART_HEIGHT, {height}', f'.equ INTRO_ART_ROW_BYTES, {row_bytes}',
             'intro_art:']
    for start in range(0, len(data), BYTES_PER_LINE):
        lines.append('    .byte ' + ', '.join(str(value) for value in data[start:start + BYTES_PER_LINE]))
    output.write_text('\n'.join(lines) + '\n', encoding='ascii')
