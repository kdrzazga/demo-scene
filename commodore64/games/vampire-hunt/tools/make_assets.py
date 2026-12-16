import re
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from koala import PALETTE, read_koala
from map_art import CROP, WATER_COLOR, MapPainter

GAME = Path(__file__).resolve().parent.parent
WEB_GAME = GAME.parent.parent.parent / 'vampire' / 'files'
OUTPUT = GAME / 'generated'
PREVIEWS = Path(sys.argv[1]) if len(sys.argv) > 1 else None

MAP_HEIGHT = 160
MAP_ROWS = MAP_HEIGHT // 8
ROAD_COLOR = 0
RAIL_COLOR = 9
DOT_COLOR = 1
FACE_CELL_COLUMN, FACE_CELL_ROW = 16, 8
FACE_CELL_WIDTH, FACE_CELL_HEIGHT = 8, 9
FACE_FILES = ['vampire', 'vanhelsing', 'zdenek', 'holmewood']
START_CITIES = ['vienna', 'bucharest', 'lwow']
REGION_KEYS = ['transylvania', 'black-sea', 'balkans', 'danube', 'north']
REGION_NAMES = ['TRANSYLVANIA', 'THE BLACK SEA', 'THE BALKANS', 'THE DANUBE', 'THE NORTH']
CITY_SPELLING = {'Bistrița': 'BISTRITA', 'Târgu Mureș': 'TARGU MURES', 'Sighișoara': 'SIGHISOARA', 'Brașov': 'BRASOV',
                 'Timișoara': 'TIMISOARA', 'Ploiești': 'PLOIESTI', 'Galați': 'GALATI', 'Iași': 'IASI',
                 'Constanța': 'CONSTANTA', 'Niš': 'NIS', 'Pécs': 'PECS', 'Kraków': 'KRAKOW', 'Przemyśl': 'PRZEMYSL',
                 'Lwów': 'LWOW', 'Košice': 'KOSICE'}

HUNTER_CHIPS = ['crucifix', 'peg', 'silver-bullet', 'holy-water', 'hunter-dodge', 'hunter-escape', 'knife', 'sword', 'pike', 'axe']
VAMPIRE_CHIPS = ['strength', 'claw', 'teeth', 'wolves', 'rats', 'bats', 'fog', 'scare', 'vampire-dodge', 'vampire-escape']
HUNTER_CHIP_COPIES = [1, 1, 1, 1, 3, 1, 4, 3, 2, 2]
HUNTER_CHIP_OVERRIDES = [
    {'pike': 0, 'axe': 0},
    {'crucifix': 0, 'holy-water': 0, 'silver-bullet': 0, 'hunter-dodge': 1},
    {'crucifix': 0, 'holy-water': 0, 'pike': 0, 'axe': 0, 'silver-bullet': 2},
]
VAMPIRE_CHIP_COPIES = [1, 4, 3, 1, 1, 1, 1, 2, 3, 1]
VAMPIRE_CHIP_TARGETS = [1, 1, 1, 2, 2, 3, 3, 1, 0, 0]
CHIP_NAMES = ['CRUCIFIX', 'PEG', 'SILVER BULLET', 'HOLY WATER', 'DODGE', 'ESCAPE', 'KNIFE', 'SWORD', 'PIKE', 'AXE',
              'STRENGTH', 'CLAW', 'TEETH', 'WOLVES', 'RATS', 'BATS', 'FOG', 'SCARE', 'DODGE', 'ESCAPE']
CHIP_DESCRIPTIONS = [
    'VAN HELSING ONLY. STOPS TEETH. BY DAY IT STOPS HIS ESCAPE.',
    'STRONG ALL ROUND. BY DAY IT MAY KILL HIM IF HE PLAYS STRENGTH.',
    'NOT FOR ZDENEK. BEST AGAINST WOLVES. POOR AGAINST TEETH, RATS.',
    'VAN HELSING ONLY. BEST AGAINST BATS AND RATS. STOPS HIS ESCAPE.',
    'AVOIDS MOST DAMAGE, BUT DEALS NONE.',
    'LEAVES THE FIGHT. WOLVES CAN BLOCK IT, BY NIGHT BATS AND FOG TOO.',
    'HITS A DODGING VAMPIRE. DEALS 1 DAMAGE TO A ZOMBIE.',
    'GOOD AGAINST WOLVES AND RATS. KILLS UP TO TWO ZOMBIES.',
    'ZDENEK ONLY. REACHES PAST A ZOMBIE AND HITS THE VAMPIRE.',
    'ZDENEK ONLY. HEAVY. KILLS A ZOMBIE AND STILL WOUNDS HIM FOR 1.',
    'ONE TARGET. HIS HARDEST BLOW.',
    'ONE TARGET. A RELIABLE WOUND.',
    'ONE TARGET. IF HE DRAWS BLOOD HE HEALS 2, THE HUNTER BLEEDS LATER.',
    'TWO TARGETS. THEY BLOCK AN ESCAPE.',
    'TWO TARGETS. THE BITTEN MISS THEIR NEXT HEALING.',
    'HITS EVERYONE.',
    'HITS EVERYONE, ONLY AT NIGHT. AN ESCAPE RIGHT AFTER IT IS SURE.',
    'DRIVES ONE HUNTER OUT OF THE FIGHT. NEEDS 2 OR MORE HUNTERS.',
    'AVOIDS MOST DAMAGE.',
    'HE LEAVES THE FIGHT UNLESS SOMEONE BLOCKS HIM.',
    'ONE TARGET. HEALS HIM BY 2 IF HE DRAWS BLOOD.',
    'TWO TARGETS. THE BITTEN MISS THEIR NEXT REGENERATION.',
]

NIGHT_COLUMNS = ['strength', 'claw', 'teeth', 'wolves', 'rats', 'bats', 'fog', 'vampire-dodge', 'vampire-escape']
DAY_COLUMNS = ['strength', 'claw', 'teeth', 'wolves', 'rats', 'bats', 'vampire-dodge', 'vampire-escape']
NIGHT_ROWS = {
    'crucifix': '1/4 2/2 3/0 1/2 1/1 1/1 2/0 0/0 0/0:leaves',
    'peg': '4/4 4/3 3/3 2/2 2/1 1/2 1/1 0/0 0/0:leaves',
    'silver-bullet': '3/4 3/3 1/4 4/1 0/2 1/2 1/1 1/0 1/0:leaves',
    'holy-water': '2/4 2/3 2/3 2/2 3/1 3/0 2/1 1/0 2/0:blocked',
    'hunter-dodge': '0/0 0/1 0/1 0/1 0/1 0/2 0/1 0/0 0/0:leaves',
    'hunter-escape': '0/2:leaves 0/2:leaves 0/2:leaves 0/2:blocked 0/1:leaves 0/1:blocked 0/1:blocked 0/0:leaves 0/0:leaves',
    'knife': '1/4 1/3 2/3 1/2 2/1 0/2 0/1 2/0 0/0:leaves',
    'sword': '2/3 2/2 2/3 3/1 3/1 0/2 1/1 0/0 0/0:leaves',
    'pike': '3/2 2/2 2/3 3/1 0/2 0/2 0/1 0/0 0/0:leaves',
    'axe': '4/4 3/4 3/4 3/2 2/1 0/2 0/1 0/0 0/0:leaves',
}
DAY_ROWS = {
    'crucifix': '2/2 2/1 3/0 1/2 1/1 2/0 1/0 1/0:blocked',
    'peg': '4/3 4/2 3/2 2/1 2/1 2/1 0/0 1/0:leaves',
    'silver-bullet': '3/3 3/2 1/3 4/0 0/1 1/1 1/0 2/0:leaves',
    'holy-water': '2/3 2/2 2/2 2/1 3/1 4/0 1/0 2/0:blocked',
    'hunter-dodge': '0/0 0/1 0/1 0/1 0/1 0/1 0/0 0/0:leaves',
    'hunter-escape': '0/1:leaves 0/1:leaves 0/1:leaves 0/2:blocked 0/1:leaves 0/1:leaves 0/0:leaves 0/0:leaves',
    'knife': '2/3 1/2 2/2 1/1 2/1 1/1 2/0 1/0:leaves',
    'sword': '3/2 3/1 3/2 3/1 3/1 1/1 0/0 1/0:leaves',
    'pike': '3/1 3/1 2/2 4/1 0/2 0/1 0/0 1/0:leaves',
    'axe': '4/3 4/2 4/3 3/1 2/1 1/1 0/0 1/0:leaves',
}
RULESETS = [
    {'hunter_hp': [10, 16, 12], 'vampire_hp': 45, 'fixed_loss': {}, 'multipliers': {}},
    {'hunter_hp': [10, 24, 20], 'vampire_hp': 58, 'fixed_loss': {'crucifix': 6, 'holy-water': 5, 'peg': 7},
     'multipliers': {'silver-bullet': 3}},
]
VALUE_ONE = 1024

ICON_SYMBOLS = {
    'crucifix': ['..##..', '..##..', '######', '..##..', '..##..', '..##..', '..##..', '..##..'],
    'peg': ['....#.', '...##.', '...#..', '..##..', '..#...', '.##...', '.#....', '#.....'],
    'silver-bullet': ['..##..', '.####.', '.####.', '.####.', '.####.', '.####.', '######', '######'],
    'holy-water': ['..##..', '..##..', '.####.', '######', '##.###', '######', '######', '.####.'],
    'dodge': ['#..#..', '.#..#.', '..#..#', '.#..#.', '#..#..'],
    'escape': ['#####.', '#...#.', '#..#..', '#.####', '#..#..', '#...#.', '#####.'],
    'knife': ['.....#', '....##', '...##.', '..##..', '.##...', '#.#...', '#.....'],
    'sword': ['.....#', '....#.', '...#..', '..#...', '##....', '.#....', '#.#...'],
    'pike': ['..#...', '.###..', '..#...', '..#...', '..#...', '..#...', '..#...', '..#...', '..#...', '..#...'],
    'axe': ['.###..', '######', '####..', '.##...', '..#...', '..#...', '..#...', '..#...'],
    'strength': ['.####.', '######', '######', '######', '.#####', '.####.', '..##..'],
    'claw': ['#..#..', '.#..#.', '#..#.#', '.#..#.', '#.#..#', '..#..#', '...#..'],
    'teeth': ['######', '######', '#.##.#', '#....#', '#....#'],
    'wolves': ['#....#', '##..##', '######', '#.##.#', '######', '.####.', '..##..'],
    'rats': ['..##..', '.####.', '######', '#####.', '#...#.', '.#...#'],
    'bats': ['#....#', '##..##', '######', '#.##.#'],
    'fog': ['.#.#.#', '#.#.#.', '......', '.#.#.#', '#.#.#.', '......', '.#.#.#', '#.#.#.'],
    'scare': ['.####.', '######', '#.##.#', '######', '.####.', '.#.#..'],
    'star': ['..##..', '..##..', '######', '.####.', '.#..#.', '#....#'],
    'zombie': ['.####.', '#.##.#', '######', '#....#', '.####.'],
}
ICONS = [
    ('crucifix', 7), ('peg', 7), ('silver-bullet', 1), ('holy-water', 3), ('dodge', 1), ('escape', 5),
    ('knife', 1), ('sword', 1), ('pike', 1), ('axe', 1),
    ('strength', 2), ('claw', 2), ('teeth', 1), ('wolves', 1), ('rats', 1), ('bats', 2), ('fog', 3), ('scare', 7),
    ('dodge', 2), ('escape', 2),
    ('star', 7), ('bats', 2), ('zombie', 5), (None, 1),
]
FIRST_HP_CHAR = 64
SEPARATOR_CHAR = 73
ARROW_CHAR = 74
PIP_CHAR = 75
FIRST_ICON_CHAR = 80

TOKEN_LETTERS = {
    'H': ['#.#', '#.#', '###', '#.#', '#.#'],
    'Z': ['###', '..#', '.#.', '#..', '###'],
    'L': ['#..', '#..', '#..', '#..', '###'],
    'V': ['#.#', '#.#', '#.#', '#.#', '.#.'],
}


class CityMap:
    def __init__(self, source):
        text = source.read_text(encoding='utf-8')
        pattern = r"\{ key: '([^']+)', name: '([^']+)', region: '([^']+)', x: (\d+), y: (\d+)"
        self.cities = [{'key': key, 'name': name, 'region': region, 'x': int(x), 'y': int(y)}
                       for key, name, region, x, y in re.findall(pattern, text)]
        self.index = {city['key']: number for number, city in enumerate(self.cities)}
        self.roads = self.links(text, 'this.roads')
        self.railways = self.links(text, 'this.railways')
        bends = re.search(r'this\.railwayBends = \{(.*?)\};', text, re.S).group(1)
        self.bends = {key: int(value) for key, value in re.findall(r"'([a-z-]+-[a-z-]+)': (-?\d+)", bends)}
        self.road_neighbours = self.neighbours(self.roads)
        self.rail_neighbours = self.neighbours(self.railways)

    def links(self, text, name):
        block = re.search(re.escape(name) + r' = this\.parseLinks\(\[(.*?)\]\);', text, re.S).group(1)
        pairs = []
        for line in re.findall(r"'([^']+)'", block):
            origin, destinations = line.split(': ')
            pairs += [(self.index[origin], self.index[destination]) for destination in destinations.split(' ')]
        return pairs

    def neighbours(self, pairs):
        result = [[] for _ in self.cities]
        for first, second in pairs:
            result[first].append(second)
            result[second].append(first)
        return result

    def distances_by(self, neighbours):
        table = []
        for origin in range(len(self.cities)):
            distance = {origin: 0}
            queue = deque([origin])
            while queue:
                current = queue.popleft()
                for following in neighbours(current):
                    if following not in distance:
                        distance[following] = distance[current] + 1
                        queue.append(following)
            table.append([distance.get(target, 99) for target in range(len(self.cities))])
        return table


class MapImage:
    def __init__(self, city_map):
        self.city_map = city_map
        self.painter = MapPainter(GAME / 'map.png', MAP_HEIGHT)
        self.colors = self.painter.paint()
        self.positions = [self.position(city) for city in city_map.cities]

    def position(self, city):
        column, row = self.painter.to_map(city['x'] * 2, city['y'] * 2)
        return int(round(column)), int(round(row))

    def plot(self, column, row, color):
        if 0 <= column < 160 and 0 <= row < MAP_HEIGHT:
            self.colors[row, column] = color

    def line(self, start, end, color, dashed=False):
        (x0, y0), (x1, y1) = start, end
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for step in range(steps + 1):
            if dashed and step % 3 == 2:
                continue
            self.plot(round(x0 + (x1 - x0) * step / steps), round(y0 + (y1 - y0) * step / steps), color)

    def draw_roads(self):
        for first, second in self.city_map.roads:
            self.line(self.positions[first], self.positions[second], ROAD_COLOR)

    def draw_railways(self):
        cities = self.city_map.cities
        for first, second in self.city_map.railways:
            bend = self.city_map.bends.get(f"{cities[first]['key']}-{cities[second]['key']}", 0)
            start = np.array([cities[first]['x'], cities[first]['y']], float)
            end = np.array([cities[second]['x'], cities[second]['y']], float)
            direction = (end - start) / np.linalg.norm(end - start)
            middle = (start + end) / 2 + np.array([-direction[1] * bend, direction[0] * bend])
            points = []
            for step in range(41):
                t = step / 40
                point = (1 - t) ** 2 * start + 2 * (1 - t) * t * middle + t ** 2 * end
                column, row = self.painter.to_map(point[0] * 2, point[1] * 2)
                points.append((int(round(column)), int(round(row))))
            for index in range(len(points) - 1):
                if index % 4 != 3:
                    self.line(points[index], points[index + 1], RAIL_COLOR)

    def dot_cells(self):
        cells = []
        for column, row in self.positions:
            cell = (row // 8, column // 4)
            if cell in cells:
                raise ValueError(f'two cities share map cell {cell}')
            cells.append(cell)
        return cells

    def dot_pixels(self, number):
        column, row = self.positions[number]
        cell_row, cell_column = row // 8, column // 4
        left = min(max(column, cell_column * 4), cell_column * 4 + 2)
        top = min(max(row - 1, cell_row * 8 + 1), cell_row * 8 + 4)
        return left, top

    def draw_dots(self):
        for number in range(len(self.positions)):
            left, top = self.dot_pixels(number)
            for row in range(top - 1, top + 4):
                for column in range(left - 1, left + 3):
                    self.plot(column, row, ROAD_COLOR)
            self.colors[top:top + 3, left:left + 2] = -1

    def fit(self):
        cells = set(self.dot_cells())
        for cell_row in range(MAP_ROWS):
            for cell_column in range(40):
                cell = self.colors[cell_row * 8:cell_row * 8 + 8, cell_column * 4:cell_column * 4 + 4]
                limit = 2 if (cell_row, cell_column) in cells else 3
                values, counts = np.unique(cell[(cell != WATER_COLOR) & (cell >= 0)], return_counts=True)
                if len(values) <= limit:
                    continue
                ranked = [int(value) for value in values[np.argsort(-counts)]]
                priority = (ROAD_COLOR,) if (cell_row, cell_column) in cells else (ROAD_COLOR, RAIL_COLOR)
                kept = [color for color in priority if color in ranked]
                kept += [color for color in ranked if color not in kept]
                kept = kept[:limit]
                for dropped in ranked:
                    if dropped not in kept:
                        replacement = min(kept, key=lambda color: sum((a - b) ** 2 for a, b in zip(PALETTE[color], PALETTE[dropped])))
                        cell[cell == dropped] = replacement

    def encode(self):
        cells = set(self.dot_cells())
        bitmap, screen, color_ram = bytearray(MAP_ROWS * 320), bytearray(MAP_ROWS * 40), bytearray(MAP_ROWS * 40)
        for cell_row in range(MAP_ROWS):
            for cell_column in range(40):
                index = cell_row * 40 + cell_column
                cell = self.colors[cell_row * 8:cell_row * 8 + 8, cell_column * 4:cell_column * 4 + 4]
                values, counts = np.unique(cell[(cell != WATER_COLOR) & (cell >= 0)], return_counts=True)
                ordered = [int(value) for value in values[np.argsort(-counts)]] + [0, 0, 0]
                if (cell_row, cell_column) in cells:
                    upper, lower, ram = ordered[0], ordered[1], DOT_COLOR
                    codes = {WATER_COLOR: 0, upper: 1, lower: 2, -1: 3}
                else:
                    upper, lower, ram = ordered[:3]
                    codes = {WATER_COLOR: 0, upper: 1, lower: 2, ram: 3}
                screen[index] = (upper << 4) | lower
                color_ram[index] = ram
                for line in range(8):
                    byte = 0
                    for pixel in range(4):
                        byte = (byte << 2) | codes[int(cell[line, pixel])]
                    bitmap[index * 8 + line] = byte
        return bytes(bitmap), bytes(screen), bytes(color_ram)

    def preview(self, path):
        shown = self.colors.copy()
        shown[shown < 0] = DOT_COLOR
        rgb = np.array(PALETTE, np.uint8)[shown]
        Image.fromarray(rgb).resize((640, MAP_HEIGHT * 2), Image.NEAREST).save(path)


def encode_cells(colors, background):
    rows, columns = colors.shape[0] // 8, colors.shape[1] // 4
    bitmap, screen, color_ram = bytearray(), bytearray(), bytearray()
    for cell_row in range(rows):
        for cell_column in range(columns):
            cell = colors[cell_row * 8:cell_row * 8 + 8, cell_column * 4:cell_column * 4 + 4]
            values, counts = np.unique(cell[cell != background], return_counts=True)
            if len(values) > 3:
                raise ValueError(f'cell {cell_column},{cell_row} has too many colours')
            ordered = [int(value) for value in values[np.argsort(-counts)]] + [0, 0, 0]
            upper, lower, ram = ordered[:3]
            codes = {background: 0, upper: 1, lower: 2, ram: 3}
            screen.append((upper << 4) | lower)
            color_ram.append(ram)
            for line in range(8):
                byte = 0
                for pixel in range(4):
                    byte = (byte << 2) | codes[int(cell[line, pixel])]
                bitmap.append(byte)
    return bytes(bitmap), bytes(screen), bytes(color_ram)


def face_colors(name):
    colors, background = read_koala(GAME / f'{name}_face.kla')
    top, left = FACE_CELL_ROW * 8, FACE_CELL_COLUMN * 4
    return colors[top:top + FACE_CELL_HEIGHT * 8, left:left + FACE_CELL_WIDTH * 4]


def zombie_face():
    canvas = Image.new('L', (32, 72), 6)
    pen = ImageDraw.Draw(canvas)
    pen.rectangle((0, 52, 31, 71), fill=9)
    pen.polygon([(4, 56), (28, 56), (31, 71), (0, 71)], fill=11)
    pen.rectangle((12, 46, 19, 58), fill=5)
    pen.ellipse((6, 10, 25, 50), fill=13)
    pen.rectangle((6, 8, 25, 18), fill=11)
    pen.ellipse((9, 26, 13, 31), fill=0)
    pen.ellipse((18, 26, 22, 31), fill=0)
    pen.point([(11, 28), (20, 28)], fill=2)
    pen.rectangle((14, 33, 16, 38), fill=5)
    pen.rectangle((10, 41, 21, 43), fill=0)
    pen.point([(12, 42), (15, 42), (18, 42)], fill=1)
    pen.line([(7, 20), (11, 24)], fill=5)
    colors = np.asarray(canvas).astype(int)
    for cell_row in range(9):
        for cell_column in range(8):
            cell = colors[cell_row * 8:cell_row * 8 + 8, cell_column * 4:cell_column * 4 + 4]
            values, counts = np.unique(cell[cell != 0], return_counts=True)
            ranked = [int(value) for value in values[np.argsort(-counts)]]
            for dropped in ranked[3:]:
                cell[cell == dropped] = ranked[0]
    return colors


def faces():
    data = bytearray()
    all_faces = [face_colors(name) for name in FACE_FILES] + [zombie_face()]
    for colors in all_faces:
        bitmap, screen, color_ram = encode_cells(colors, 0)
        data += bitmap + screen + color_ram
    return bytes(data), all_faces


def icon_bytes(symbol, has_fill=True):
    pixels = np.zeros((16, 8), int)
    for y in range(16):
        for x in range(8):
            distance = ((x - 3.5) / 4) ** 2 + ((y - 7.5) / 8) ** 2
            if distance <= 1.0:
                pixels[y, x] = 2 if distance <= 0.62 and has_fill else 1
                if distance <= 0.62 and not has_fill:
                    pixels[y, x] = 0
    if symbol:
        rows = ICON_SYMBOLS[symbol]
        top = 8 - (len(rows) + 1) // 2
        for y, line in enumerate(rows):
            for x, mark in enumerate(line):
                if mark == '#':
                    pixels[top + y, 1 + x] = 3
    chars = []
    for char_row in range(2):
        for char_column in range(2):
            block = pixels[char_row * 8:char_row * 8 + 8, char_column * 4:char_column * 4 + 4]
            chars.append(bytes(int(''.join(f'{value:02b}' for value in line), 2) for line in block))
    return chars


def charset():
    chars = {}
    for filled in range(9):
        rows = []
        for line in range(8):
            if 1 <= line <= 6:
                full = (0xff << (8 - filled)) & 0xff
                rows.append(full | (0x01 if line in (1, 6) and filled < 8 else 0))
            else:
                rows.append(0)
        chars[FIRST_HP_CHAR + filled] = bytes(rows)
    chars[SEPARATOR_CHAR] = bytes([0, 0, 0, 0xff, 0xff, 0, 0, 0])
    chars[ARROW_CHAR] = bytes([0x18, 0x3c, 0x7e, 0xff, 0x18, 0x18, 0x18, 0])
    chars[PIP_CHAR] = bytes([0, 0x3c, 0x7e, 0x7e, 0x7e, 0x7e, 0x3c, 0])
    for number, (symbol, _) in enumerate(ICONS):
        for offset, char in enumerate(icon_bytes(symbol, symbol is not None)):
            chars[FIRST_ICON_CHAR + number * 4 + offset] = char
    data = bytearray(192 * 8)
    for code, rows in chars.items():
        data[(code - 64) * 8:(code - 64) * 8 + 8] = rows
    return bytes(data)


def hires_sprite(rows):
    data = bytearray(64)
    for y, line in enumerate(rows):
        bits = int(line.ljust(24, '.').replace('#', '1').replace('.', '0'), 2)
        data[y * 3:y * 3 + 3] = bits.to_bytes(3, 'big')
    return bytes(data)


def multicolor_sprite(pixels):
    data = bytearray(64)
    for y in range(21):
        bits = ''.join(f'{pixels[y][x]:02b}' for x in range(12))
        data[y * 3:y * 3 + 3] = int(bits, 2).to_bytes(3, 'big')
    return bytes(data)


def cursor_sprite():
    rows = []
    for y in range(21):
        line = ''
        for x in range(24):
            distance = ((x - 11.5) ** 2 + ((y - 10) * 1.0) ** 2) ** 0.5
            line += '#' if 7.0 <= distance <= 9.0 else '.'
        rows.append(line)
    return hires_sprite(rows)


def token_sprite(letter):
    pixels = [[0] * 12 for _ in range(21)]
    for y in range(3, 12):
        for x in range(4, 9):
            pixels[y][x] = 1
    for y in range(4, 11):
        for x in range(5, 8):
            pixels[y][x] = 2
    pixels[12][6] = 1
    for y, line in enumerate(TOKEN_LETTERS[letter]):
        for x, mark in enumerate(line):
            if mark == '#':
                pixels[5 + y][5 + x] = 3
    return multicolor_sprite(pixels)


def sprites():
    return cursor_sprite() + b''.join(token_sprite(letter) for letter in 'HZLV')


def fight_tables(ruleset):
    vampire_loss, hunter_loss, blocked = bytearray(400), bytearray(400), bytearray(400)
    for night, (columns, rows) in enumerate(((DAY_COLUMNS, DAY_ROWS), (NIGHT_COLUMNS, NIGHT_ROWS))):
        for hunter_chip, row in rows.items():
            hunter_index = HUNTER_CHIPS.index(hunter_chip)
            for column, cell in zip(columns, row.split(' ')):
                losses, _, escape = cell.partition(':')
                listed, loss = (int(value) for value in losses.split('/'))
                multiplied = listed * ruleset['multipliers'].get(hunter_chip, 1)
                lost = ruleset['fixed_loss'][hunter_chip] if listed > 0 and hunter_chip in ruleset['fixed_loss'] else multiplied
                index = night * 200 + hunter_index * 10 + VAMPIRE_CHIPS.index(column)
                vampire_loss[index], hunter_loss[index], blocked[index] = lost, loss, int(escape == 'blocked')
            claw = night * 200 + hunter_index * 10 + VAMPIRE_CHIPS.index('claw')
            scare = night * 200 + hunter_index * 10 + VAMPIRE_CHIPS.index('scare')
            vampire_loss[scare], hunter_loss[scare], blocked[scare] = vampire_loss[claw], 0, 0
    return vampire_loss, hunter_loss, blocked


def screen_codes(text):
    codes = []
    for char in text:
        if 'A' <= char <= 'Z':
            codes.append(ord(char) - 64)
        elif char in ' !"#$%&\'()*+,-./0123456789:;<=>?':
            codes.append(ord(char))
        else:
            raise ValueError(f'cannot encode {char!r} in {text!r}')
    return codes


class TableWriter:
    def __init__(self):
        self.lines = ['// generated by tools/make_assets.py']
        self.constants = ['// generated by tools/make_assets.py']
        self.sections = {'tables': self.lines}

    def section(self, name):
        self.lines = self.sections.setdefault(name, ['// generated by tools/make_assets.py'])

    def bytes(self, label, values):
        self.lines.append(f'{label}:')
        values = list(values)
        for start in range(0, len(values), 20):
            self.lines.append('    .byte ' + ', '.join(str(value) for value in values[start:start + 20]))

    def words(self, label, values):
        self.lines.append(f'{label}:')
        values = list(values)
        for start in range(0, len(values), 12):
            self.lines.append('    .word ' + ', '.join(str(value) for value in values[start:start + 12]))

    def strings(self, label, texts):
        self.lines.append(f'{label}Lo:')
        self.lines.append('    .byte ' + ', '.join(f'<{label}{number}' for number in range(len(texts))))
        self.lines.append(f'{label}Hi:')
        self.lines.append('    .byte ' + ', '.join(f'>{label}{number}' for number in range(len(texts))))
        for number, text in enumerate(texts):
            self.lines.append(f'{label}{number}:')
            self.lines.append('    .byte ' + ', '.join(str(code) for code in screen_codes(text) + [255]))

    def constant(self, name, value):
        self.constants.append(f'.const {name} = {value}')

    def write(self, folder):
        for name, lines in self.sections.items():
            (folder / f'{name}.asm').write_text('\n'.join(lines) + '\n', encoding='utf-8')
        (folder / 'constants.asm').write_text('\n'.join(self.constants) + '\n', encoding='utf-8')


def city_set(members):
    data = bytearray(5)
    for member in members:
        data[member // 8] |= 1 << (member % 8)
    return data


def tables(city_map, map_image):
    count = len(city_map.cities)
    road = city_map.distances_by(lambda city: city_map.road_neighbours[city])

    def day_moves(city):
        nearby = [target for target in range(count) if road[city][target] <= 2]
        return sorted(set(nearby) | set(city_map.rail_neighbours[city]))

    day = city_map.distances_by(day_moves)
    writer = TableWriter()
    writer.constant('CITY_COUNT', count)
    writer.constant('REGION_COUNT', len(REGION_KEYS))
    for start in START_CITIES:
        writer.constant(f'CITY_{start.upper()}', city_map.index[start])
    writer.section('strings')
    writer.strings('cityName', [CITY_SPELLING.get(city['name'], city['name']).upper() for city in city_map.cities])
    writer.strings('regionName', REGION_NAMES)
    writer.strings('chipName', CHIP_NAMES)
    writer.strings('chipDescription', CHIP_DESCRIPTIONS)
    writer.section('tables')
    writer.bytes('cityRegion', [REGION_KEYS.index(city['region']) for city in city_map.cities])
    writer.bytes('cityMapX', [column for column, _ in map_image.positions])
    writer.bytes('cityMapY', [row for _, row in map_image.positions])
    cells = map_image.dot_cells()
    writer.bytes('cityColorLo', [(0xd800 + row * 40 + column) & 0xff for row, column in cells])
    writer.bytes('cityColorHi', [(0xd800 + row * 40 + column) >> 8 for row, column in cells])
    sprite_x = [24 + column * 2 + 1 - 12 for column, _ in map_image.positions]
    writer.bytes('citySpriteXLo', [value & 0xff for value in sprite_x])
    writer.bytes('citySpriteXHi', [value >> 8 for value in sprite_x])
    writer.bytes('citySpriteY', [50 + row - 10 for _, row in map_image.positions])
    writer.bytes('roadDistance', [value for row in road for value in row])
    writer.bytes('dayDistance', [value for row in day for value in row])
    writer.bytes('within1Count', [sum(1 for t in range(count) if road[c][t] <= 1) for c in range(count)])
    writer.bytes('within2Count', [sum(1 for t in range(count) if road[c][t] <= 2) for c in range(count)])
    writer.bytes('setWithin1', b''.join(city_set([t for t in range(count) if road[c][t] <= 1]) for c in range(count)))
    writer.bytes('setWithin2', b''.join(city_set([t for t in range(count) if road[c][t] <= 2]) for c in range(count)))
    writer.bytes('setDayMoves', b''.join(city_set(day_moves(c)) for c in range(count)))
    writer.bytes('setRail', b''.join(city_set(city_map.rail_neighbours[c]) for c in range(count)))
    writer.bytes('setLure', b''.join(city_set([t for t in range(count) if 4 <= road[c][t] <= 6]) for c in range(count)))
    writer.bytes('setRoadNeighbours', b''.join(city_set(city_map.road_neighbours[c]) for c in range(count)))
    writer.bytes('setRegion', b''.join(city_set([c for c in range(count) if city_map.cities[c]['region'] == key])
                                        for key in REGION_KEYS))
    starts = [city_map.index[key] for key in START_CITIES]
    writer.bytes('setLairs', city_set([c for c in range(count) if min(road[c][s] for s in starts) >= 3]))
    for number, ruleset in enumerate(RULESETS):
        vampire_loss, hunter_loss, blocked = fight_tables(ruleset)
        writer.section('matrices')
        writer.bytes(f'matrixVampireLoss{number}', vampire_loss)
        writer.bytes(f'matrixHunterLoss{number}', hunter_loss)
        writer.bytes(f'matrixEscapeBlocked{number}', blocked)
        writer.section('tables')
        writer.bytes(f'unitHunterLoss{number}', [round(VALUE_ONE / sum(ruleset['hunter_hp']))])
        writer.bytes(f'unitVampireLoss{number}', [round(VALUE_ONE / ruleset['vampire_hp'])])
    writer.bytes('hunterMaxHpByRuleset', RULESETS[0]['hunter_hp'] + RULESETS[1]['hunter_hp'])
    writer.bytes('vampireMaxHpByRuleset', [RULESETS[0]['vampire_hp'], RULESETS[1]['vampire_hp']])
    copies = []
    for overrides in HUNTER_CHIP_OVERRIDES:
        copies += [overrides.get(key, base) for key, base in zip(HUNTER_CHIPS, HUNTER_CHIP_COPIES)]
    writer.bytes('hunterChipCopies', copies)
    writer.bytes('vampireChipCopies', VAMPIRE_CHIP_COPIES)
    writer.bytes('vampireChipTargets', VAMPIRE_CHIP_TARGETS)
    writer.bytes('iconSymbolColor', [8 + color for _, color in ICONS])
    writer.constant('FIRST_HP_CHAR', FIRST_HP_CHAR)
    writer.constant('SEPARATOR_CHAR', SEPARATOR_CHAR)
    writer.constant('ARROW_CHAR', ARROW_CHAR)
    writer.constant('PIP_CHAR', PIP_CHAR)
    writer.constant('FIRST_ICON_CHAR', FIRST_ICON_CHAR)
    writer.constant('MAP_ROWS', MAP_ROWS)
    writer.constant('FACE_BYTES', FACE_CELL_WIDTH * FACE_CELL_HEIGHT * 10)
    writer.write(OUTPUT)


def main():
    OUTPUT.mkdir(exist_ok=True)
    city_map = CityMap(WEB_GAME / 'CityMap.js')
    map_image = MapImage(city_map)
    map_image.draw_railways()
    map_image.draw_roads()
    map_image.draw_dots()
    map_image.fit()
    bitmap, screen, color_ram = map_image.encode()
    (OUTPUT / 'map_bitmap.bin').write_bytes(bitmap)
    (OUTPUT / 'map_screen.bin').write_bytes(screen)
    (OUTPUT / 'map_color.bin').write_bytes(color_ram)
    face_data, face_pictures = faces()
    (OUTPUT / 'faces.bin').write_bytes(face_data)
    (OUTPUT / 'charset.bin').write_bytes(charset())
    (OUTPUT / 'sprites.bin').write_bytes(sprites())
    tables(city_map, map_image)
    if PREVIEWS:
        PREVIEWS.mkdir(parents=True, exist_ok=True)
        map_image.preview(PREVIEWS / 'map_game.png')
        rgb = np.array(PALETTE, np.uint8)[np.hstack(face_pictures)]
        Image.fromarray(rgb).resize((640, 144), Image.NEAREST).save(PREVIEWS / 'faces.png')
    print('cities:', len(city_map.cities), 'roads:', len(city_map.roads), 'railways:', len(city_map.railways))


main()
