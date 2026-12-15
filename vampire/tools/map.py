import re
from pathlib import Path

import cv2
import numpy as np

from painter import Painter, ellipse, rgb, ribbon, smooth

ROOT = Path(__file__).resolve().parent.parent
WIDTH, HEIGHT = 980, 720
INK = '#3a2415'
COASTS = {
    'black-sea': [(1000, 300), (955, 318), (915, 340), (888, 352), (866, 378), (846, 400), (842, 426), (832, 448), (808, 470),
                  (797, 494), (795, 520), (778, 545), (758, 562), (760, 584), (750, 606), (758, 636), (778, 662), (790, 690),
                  (800, 730), (1000, 740)],
    'adriatic': [(-20, 405), (28, 418), (52, 440), (70, 478), (104, 512), (136, 548), (178, 578), (214, 612), (258, 640),
                 (290, 668), (306, 700), (312, 740), (-20, 740)]
}
RIVERS = [
    ([(60, 178), (110, 190), (158, 208), (212, 220), (262, 236), (294, 252), (300, 300), (296, 350), (306, 396), (336, 430),
      (378, 468), (424, 466), (462, 482), (496, 520), (560, 534), (640, 530), (708, 514), (748, 478), (752, 432), (772, 416),
      (812, 424), (846, 428)], 3, 8),
    ([(520, 196), (470, 196), (424, 226), (396, 276), (368, 340), (352, 392), (350, 436)], 1.5, 4),
    ([(600, 160), (646, 206), (702, 236), (746, 280), (764, 340), (764, 412)], 1.5, 4),
    ([(530, 112), (604, 138), (690, 176), (780, 240), (850, 290), (892, 346)], 1.5, 5),
    ([(110, 362), (170, 396), (236, 420), (306, 452), (372, 466)], 1.5, 4)
]
MOUNTAINS = [
    ([(236, 150), (300, 128), (372, 122), (440, 136), (520, 150), (580, 178), (616, 224), (652, 282), (688, 336), (690, 372)], 46, 24),
    ([(676, 412), (610, 424), (540, 428), (478, 432)], 20, 15),
    ([(474, 318), (470, 352), (486, 384)], 10, 18),
    ([(70, 262), (64, 310), (90, 340)], 12, 18),
    ([(110, 430), (168, 484), (226, 560), (300, 604), (366, 640)], 28, 20),
    ([(470, 590), (548, 586), (620, 588), (700, 594)], 20, 12),
    ([(500, 668), (560, 694), (650, 690)], 14, 14)
]


def read_cities():
    text = (ROOT / 'files' / 'CityMap.js').read_text(encoding='utf-8')
    colors = {key: '#' + color for key, color in re.findall(r"'([\w-]+)': \{ name: '[^']+', color: 0x(\w{6})", text)}
    cities = re.findall(r"region: '([\w-]+)', x: (\d+), y: (\d+)", text)
    return colors, [(region, int(x), int(y)) for region, x, y in cities]


class MapPainting(Painter):
    def __init__(self):
        super().__init__(WIDTH, HEIGHT, 2, 11)
        self.region_colors, self.cities = read_cities()

    def noise(self, size):
        rows, columns = int(HEIGHT / size) + 3, int(WIDTH / size) + 3
        field = cv2.resize(self.random.random((rows, columns)).astype(np.float32), self.shape[::-1], interpolation=cv2.INTER_CUBIC)
        return field.clip(0, 1)

    def paper(self):
        blotches = self.noise(130) * 0.5 + self.noise(45) * 0.3 + self.noise(14) * 0.2
        self.image[:] = self.blend_colors('#cfae74', '#ecd9ab', blotches * 1.5 - 0.25)

    def tint_regions(self):
        bend_x, bend_y = (self.noise(60) - 0.5) * 46, (self.noise(60) - 0.5) * 46
        distances = np.stack([np.hypot(self.xs + bend_x - x, self.ys + bend_y - y) for _, x, y in self.cities])
        nearest = distances.argmin(0)
        owners = np.array([list(self.region_colors).index(region) for region, _, _ in self.cities])[nearest]
        for index, color in enumerate(self.region_colors.values()):
            area = (owners == index).astype(np.float32)
            edge = (area - self.soften(area, 9)).clip(0, 1)
            self.paint(self.soften(area, 1.5), color, 0.17)
            self.paint(edge, color, 0.75)

    def seas(self):
        for coast in COASTS.values():
            shore = self.roughen(smooth(coast, steps=10))
            sea = self.mask(shore)
            self.paint(sea, self.linear('#9fb0a0', '#6f8c8c', (500, 300), (980, 720)))
            for distance, opacity in ((5, 0.5), (11, 0.32), (18, 0.2)):
                size = int(distance * self.scale) * 2 + 1
                inner = cv2.erode(sea, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (size, size)))
                line = (inner - cv2.erode(inner, np.ones((3, 3)))).clip(0, 1)
                self.paint(line, INK, opacity)
            edge = (cv2.dilate(sea, np.ones((5, 5))) - sea).clip(0, 1)
            self.paint(edge, INK, 0.9)

    def roughen(self, points):
        wobble = self.random.normal(0, 1, points.shape)
        wobble = (wobble + np.roll(wobble, 1, 0)) * 1.3
        return points + wobble

    def rivers(self):
        for points, start, end in RIVERS:
            course = self.roughen(smooth(points, steps=12)) * 0.5 + smooth(points, steps=12) * 0.5
            self.shape_fill(ribbon(course, start + 1.6, end + 1.6), INK, 0.6, 0.3)
            self.shape_fill(ribbon(course, start, end), '#86a09a', 1, 0.3)

    def is_free(self, x, y, space):
        return all(np.hypot(city_x - x, city_y - y) > space for _, city_x, city_y in self.cities)

    def mountains(self):
        peaks = []
        for points, count, spread in MOUNTAINS:
            ridge = smooth(points)
            for position in np.linspace(0, 1, count):
                x, y = self.along(ridge, position) + self.random.normal(0, spread * 0.5, 2)
                size = self.random.uniform(9, 16)
                if self.is_free(x, y - size / 2, 25):
                    peaks.append((y, x, size))
        for y, x, size in sorted(peaks):
            self.peak(x, y, size)

    def peak(self, x, y, size):
        lean = self.random.uniform(-0.15, 0.15) * size
        top = (x + lean, y - size * 1.25)
        left, right = (x - size * 0.85, y), (x + size * 0.85, y)
        foot = (x + size * 0.15, y)
        self.paint_small(np.array([left, top, right]), rgb('#dcc594'), 0.95)
        self.paint_small(np.array([top, right, foot]), rgb('#7b5a3a'), 0.62)
        for start, end in ((left, top), (top, right)):
            middle = ((start[0] + end[0]) / 2 + self.random.uniform(-1, 1), (start[1] + end[1]) / 2 + self.random.uniform(-1, 1))
            self.paint_small(ribbon(smooth([start, middle, end]), 0.8, 1.3), rgb(INK), 0.85)
        for share in (0.35, 0.6):
            start = (top[0] + (right[0] - top[0]) * share * 0.5, top[1] + size * share)
            self.paint_small(ribbon([start, (start[0] - size * 0.12, start[1] + size * 0.35)], 0.9, 0.3), rgb(INK), 0.6)

    def forests(self):
        for _ in range(520):
            x, y = self.random.uniform(20, 960), self.random.uniform(20, 700)
            if self.forest_density[int(y * self.scale), int(x * self.scale)] > 0.6 and self.is_free(x, y, 24) and self.is_land(x, y):
                self.tree(x, y, self.random.uniform(4, 6.5))

    def is_land(self, x, y):
        return not any(cv2.pointPolygonTest(np.array(coast, np.float32), (x, y), True) > -12 for coast in COASTS.values())

    def tree(self, x, y, size):
        crown = np.array([(x - size * 0.6, y), (x, y - size * 2), (x + size * 0.6, y)])
        self.paint_small(ribbon([(x, y), (x, y + size * 0.5)], 1, 1), rgb(INK), 0.6)
        self.paint_small(crown, rgb('#5d6b3c'), 0.6)
        self.paint_small(np.array([crown[1], crown[2], (x, y)]), rgb('#2f3a22'), 0.5)

    def compass(self, x, y, radius):
        ring = self.mask(ellipse(x, y, radius, radius)) - self.mask(ellipse(x, y, radius - 1.4, radius - 1.4))
        self.paint(ring.clip(0, 1), INK, 0.8)
        for index in range(8):
            angle = index * np.pi / 4
            length = radius * (1.3 if index % 2 == 0 else 0.8)
            tip = np.array([x + np.sin(angle) * length, y - np.cos(angle) * length])
            for side, color in ((-1, '#ead7a8'), (1, '#6b1a20')):
                waist = np.array([x + np.sin(angle + side * np.pi / 8) * radius * 0.26, y - np.cos(angle + side * np.pi / 8) * radius * 0.26])
                self.paint_small(np.array([(x, y), waist, tip]), rgb(color), 1)
            self.paint_small(ribbon([(x, y), tip], 0.8, 0.8), rgb(INK), 0.9)

    def ship(self, x, y, size):
        hull = [(x - size, y), (x + size * 1.1, y - size * 0.1), (x + size * 0.75, y + size * 0.42), (x - size * 0.7, y + size * 0.42)]
        self.shape_fill(hull, '#5b3a20', 1)
        for offset, height in ((-0.45, 1.3), (0.15, 1.7), (0.7, 1.2)):
            mast = x + offset * size
            self.paint_small(ribbon([(mast, y), (mast, y - height * size)], 1, 0.7), rgb(INK), 1)
            for level in (0.15, 0.55):
                bottom, top = y - height * size * level, y - height * size * (level + 0.36)
                sail = smooth([(mast - size * 0.2, top), (mast + size * 0.28, top), (mast + size * 0.42, (top + bottom) / 2), (mast + size * 0.3, bottom),
                               (mast - size * 0.24, bottom)])
                self.shape_fill(sail, '#efe2bf', 1)
                self.paint_small(ribbon(sail, 0.7, 0.7), rgb(INK), 0.8)
        for row in range(3):
            wave = [(x - size * 1.3 + step * size * 0.34, y + size * (0.55 + row * 0.2) + (step % 2) * 1.6) for step in range(9 - row)]
            self.stroke(wave, 0.8, 0.8, INK, 0.6)

    def castle(self, x, y, size):
        def block(left, right, height, base=0):
            return [(x + left * size, y - base * size), (x + left * size, y - height * size), (x + right * size, y - height * size), (x + right * size, y - base * size)]
        hill = smooth([(x - size * 1.5, y + size * 0.5), (x - size * 0.8, y - size * 0.1), (x + size * 0.8, y - size * 0.1), (x + size * 1.5, y + size * 0.5)])
        self.shape_fill(hill, '#7b5a3a', 0.8, 0.5)
        walls = [block(-0.8, 0.8, 0.6), block(-0.8, -0.45, 1.2), block(-0.2, 0.2, 1.6), block(0.45, 0.8, 1.05)]
        roofs = [[(x + (left - 0.08) * size, y - height * size), (x + (left + right) / 2 * size, y - (height + 0.65) * size), (x + (right + 0.08) * size, y - height * size)]
                 for left, right, height in ((-0.8, -0.45, 1.2), (-0.2, 0.2, 1.6), (0.45, 0.8, 1.05))]
        self.paint(self.mask(*walls), '#2a1c20', 1)
        self.paint(self.mask(*roofs), '#6b1a20', 1)
        self.paint(self.mask(*[ellipse(x + dx * size, y - dy * size, size * 0.06, size * 0.11) for dx, dy in ((-0.62, 0.9), (0, 1.25), (0.62, 0.8), (0, 0.3))]), '#f2c14a', 1)

    def age(self):
        edges = np.minimum.reduce([self.xs, self.ys, WIDTH - self.xs, HEIGHT - self.ys])
        burn = (1 - edges / (36 + 40 * self.noise(50))).clip(0, 1)
        self.paint(burn ** 1.6, '#3b2010', 0.75)
        stains = ((self.noise(90) - 0.72) * 4).clip(0, 1)
        self.paint(stains, '#8a5a2c', 0.22)
        self.grain(0.018)
        for inset, width, opacity in ((9, 2.2, 0.85), (14, 0.8, 0.7)):
            frame = ((edges > inset) & (edges < inset + width)).astype(np.float32)
            self.paint(frame, INK, opacity)

    def run(self):
        self.forest_density = self.noise(80)
        self.paper()
        self.tint_regions()
        self.rivers()
        self.seas()
        self.forests()
        self.mountains()
        self.castle(676, 252, 13)
        self.ship(888, 470, 25)
        self.compass(890, 630, 40)
        self.ship(84, 600, 17)
        self.age()
        self.save(ROOT / 'resources' / 'map.png', WIDTH * 2)


def paint_token(name, center_x, center_y, radius, rim):
    portrait = cv2.imread(str(ROOT / 'resources' / 'portraits' / f'{name}.png'))
    size = 160
    matrix = np.float32([[70 / radius, 0, size / 2 - center_x * 70 / radius], [0, 70 / radius, size / 2 - center_y * 70 / radius]])
    token = Painter(size, size, 1)
    shrunk = cv2.GaussianBlur(portrait, (0, 0), max(0.1, radius / 70 * 0.45))
    token.image = cv2.warpAffine(shrunk, matrix, (size, size), flags=cv2.INTER_LINEAR)[..., ::-1].astype(np.float32) / 255
    distance = np.hypot(token.xs - 79.5, token.ys - 79.5)
    ring = ((distance - 66).clip(0, 1) * (78 - distance).clip(0, 1)).astype(np.float32)
    token.paint(ring, token.linear(*rim, (30, 20), (130, 140)))
    for radius_of_line in (67, 77):
        token.paint((1.4 - np.abs(distance - radius_of_line)).clip(0, 1), '#0b0706')
    token.save(ROOT / 'resources' / 'tokens' / f'{name}.png', size, (79 - distance).clip(0, 1).astype(np.float32))


if __name__ == '__main__':
    MapPainting().run()
    gold = ('#ffe6a0', '#8a5a1c')
    paint_token('van-helsing', 360, 375, 215, gold)
    paint_token('zdenek', 360, 375, 235, gold)
    paint_token('holmwood', 360, 375, 215, gold)
    paint_token('vampire', 360, 375, 215, ('#ff8078', '#5a0a10'))
