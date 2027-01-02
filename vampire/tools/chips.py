import sys
from pathlib import Path

import numpy as np

from painter import Painter, ellipse, mirror, ribbon, smooth, transform
from portraits import BAT

MIDDLE = 128
OUTPUT = Path(__file__).resolve().parent.parent / 'resources' / 'chips'
STEEL = ('#f2f6fa', '#66727f')
WOOD = ('#c48a4e', '#5c3517')
GOLD = ('#ffe6a0', '#a06c20')


def rectangle(left, top, right, bottom):
    return [(left, top), (right, top), (right, bottom), (left, bottom)]


def rounded(x, y, width, height, power=4, count=60):
    t = np.linspace(0, 2 * np.pi, count, endpoint=False)
    c, s = np.cos(t), np.sin(t)
    return np.stack([x + np.sign(c) * np.abs(c) ** (2 / power) * width / 2, y + np.sign(s) * np.abs(s) ** (2 / power) * height / 2], 1)


def tilted(points, angle):
    return transform(np.array(points, float) - MIDDLE, MIDDLE, MIDDLE, 1, angle)


class Chip(Painter):
    def __init__(self, seed, field_light, field_dark, rim_light, rim_dark, notch):
        super().__init__(256, 256, 4, seed)
        self.disc = self.mask(ellipse(MIDDLE, MIDDLE, 124, 124, count=200))
        self.field = self.mask(ellipse(MIDDLE, MIDDLE, 101, 101, count=200))
        self.paint(self.disc, '#0a0706')
        rim = (self.mask(ellipse(MIDDLE, MIDDLE, 122, 122, count=200)) - self.field).clip(0, 1)
        self.emboss(rim, self.linear(rim_light, rim_dark, (50, 30), (206, 226)), 0.9, 3, 0, 0)
        groove = self.mask(ellipse(MIDDLE, MIDDLE, 115, 115, count=200)) - self.mask(ellipse(MIDDLE, MIDDLE, 113.4, 113.4, count=200))
        self.paint(groove.clip(0, 1), '#000000', 0.5)
        for angle in range(0, 360, 30):
            mark = transform(ellipse(0, -107, 3.2, 3.2), MIDDLE, MIDDLE, 1, angle + 15)
            self.shape_fill(mark, notch, 0.95, 0.4)
        self.paint(self.field, self.radial(field_light, field_dark, (108, 96), 130))
        inner_edge = (self.field - self.mask(ellipse(MIDDLE + 3, MIDDLE + 4, 97, 97), blur=5)).clip(0, 1)
        self.paint(inner_edge, '#000000', 0.8)

    def metal(self, polygons, colors, start=(70, 60), end=(190, 200), depth=1.0, radius=3.0, clip=None):
        area = self.mask(*polygons)
        if clip is not None:
            area = area * clip
        self.emboss(area, self.linear(*colors, start, end), depth, radius)
        return area

    def flat(self, polygons, color, opacity=1.0, blur=0):
        self.paint(self.mask(*polygons, blur=blur), color, opacity, self.field)

    def glow(self, polygon, color, opacity, blur):
        self.shape_fill(polygon, color, opacity, blur, self.field, 'screen')

    def wood_grain(self, area, start, end, spread):
        start, end = np.array(start, float), np.array(end, float)
        normal = np.array([-(end - start)[1], (end - start)[0]]) / np.linalg.norm(end - start)
        for offset in np.linspace(-spread, spread, 6):
            wobble = self.random.normal(0, 1.5, 2)
            line = [start + normal * offset, (start + end) / 2 + normal * offset + wobble, end + normal * offset]
            self.stroke(line, 0.8, 0.8, '#2c1608', 0.5, 0.5, area, 1.6)

    def target_pips(self, count):
        for index in range(count):
            x = MIDDLE + (index - (count - 1) / 2) * 17
            self.emboss(self.mask(ellipse(x, 213, 5.6, 5.6)), self.radial('#ffd9a0', '#b3341f', (x - 2, 211), 9), 0.8, 1.6, 0.4)

    def finish(self, name):
        self.grain(0.012)
        self.save(OUTPUT / f'{name}.png', 256, self.disc)


def hunter_chip(seed):
    return Chip(seed, '#3d5f7d', '#0f1c2b', '#f0cd84', '#70481a', '#3b230b')


def vampire_chip(seed):
    return Chip(seed, '#8e1822', '#220409', '#8d8f9a', '#24252c', '#c9202c')


def crucifix():
    chip = hunter_chip(1)
    chip.glow(ellipse(128, 100, 54, 54), '#ffe9b0', 0.55, 24)
    upright = [(117, 40), (139, 40), (135, 54), (135, 204), (140, 218), (116, 218), (121, 204), (121, 54)]
    beam = [(66, 81), (80, 86), (176, 86), (190, 81), (190, 107), (176, 102), (80, 102), (66, 107)]
    chip.metal([upright, beam], GOLD, radius=3)
    chip.metal([ellipse(128, 94, 13, 13)], ('#fff4cf', '#b98532'), (118, 84), (138, 106), 1, 2.4)
    chip.metal([ellipse(128, 94, 6.5, 6.5)], ('#ff8d80', '#7d0d16'), (124, 90), (133, 99), 1, 2)
    chip.finish('crucifix')


def peg():
    chip = hunter_chip(2)
    shaft = tilted([(114, 34), (142, 34), (141, 168), (128, 222), (115, 168)], 38)
    area = chip.metal([shaft], WOOD, radius=5)
    chip.wood_grain(area, *tilted([(128, 36), (128, 214)], 38), 10)
    point = chip.mask(tilted([(114, 166), (142, 166), (128, 224)], 38))
    chip.paint(area * point, '#f2cf98', 0.55)
    chip.metal([tilted(rounded(128, 35, 32, 11), 38)], ('#e0ac6c', '#7c4a20'), radius=2)
    for offset in (0, 7, 14):
        chip.metal([tilted(rounded(128, 92 + offset, 32, 7), 38)], ('#e9dcb9', '#8a7646'), radius=1.6)
    chip.finish('peg')


def silver_bullet():
    chip = hunter_chip(3)
    chip.glow(ellipse(128, 86, 40, 50), '#dff2ff', 0.4, 20)
    head = smooth([(102, 118), (104, 86), (114, 56), (128, 40), (142, 56), (152, 86), (154, 118)])
    chip.metal([head], ('#ffffff', '#7d8b9a'), (104, 60), (156, 100), 1.2, 6)
    chip.metal([rectangle(100, 116, 156, 196)], GOLD, (100, 150), (158, 160), 1, 6)
    chip.metal([rounded(128, 204, 66, 15)], GOLD, (96, 200), (160, 210), 1, 2.5)
    for y in (124, 131, 186):
        chip.flat([rectangle(100, y, 156, y + 2)], '#4b2e0c', 0.7, 0.3)
    chip.stroke([(112, 64), (107, 90), (106, 192)], 2, 4, '#ffffff', 0.55, 2.2, middle_width=6)
    cross = [rectangle(125.5, 72, 130.5, 104), rectangle(118, 80, 138, 85)]
    chip.flat(cross, '#2d3a47', 0.75, 0.5)
    chip.finish('silver-bullet')


def holy_water():
    chip = hunter_chip(4)
    chip.glow(ellipse(128, 150, 56, 56), '#7fdcff', 0.5, 22)
    flask = smooth([(114, 72), (142, 72), (142, 100), (160, 122), (178, 156), (168, 198), (128, 212), (88, 198), (78, 156), (96, 122), (114, 100)], True)
    glass = chip.metal([flask], ('#cfeefa', '#4a7f9c'), (84, 100), (180, 206), 0.7, 6)
    water = chip.mask(rectangle(60, 138, 200, 220))
    chip.paint(glass * water, chip.linear('#5cc8ff', '#0c4a91', (90, 140), (170, 210)), 0.88)
    chip.paint(glass * chip.mask(ellipse(128, 138, 45, 5)), '#c9f3ff', 0.85)
    for x, y, radius in ((104, 180, 4), (150, 186, 5), (146, 158, 3), (112, 160, 2.5), (128, 196, 3)):
        chip.shape_fill(ellipse(x, y, radius, radius), '#d8f7ff', 0.5, 0.6, glass)
    chip.metal([rectangle(123.5, 152, 132.5, 196), rectangle(111, 163, 145, 171)], ('#ffffff', '#cfdbe6'), radius=1.6, depth=0.6)
    chip.stroke([(106, 114), (90, 140), (90, 172)], 2, 2, '#ffffff', 0.75, 1.4, middle_width=7)
    chip.metal([rounded(128, 74, 40, 10)], ('#e4f6fd', '#6f9bb2'), radius=2)
    chip.metal([[(116, 44), (140, 44), (138, 70), (118, 70)]], ('#d2a36a', '#70441d'), radius=3)
    chip.finish('holy-water')


def knife():
    chip = hunter_chip(5)
    blade = tilted(np.vstack([[(116, 142), (116, 70)], smooth([(116, 70), (124, 50), (142, 32)])[1:], smooth([(142, 32), (146, 70), (144, 142)])[1:]]), 42)
    chip.metal([blade], STEEL, (110, 60), (190, 120), 1.1, 4)
    chip.stroke(tilted([(122, 138), (122, 100), (124, 72)], 42), 2, 1, '#34404b', 0.7, 0.6, middle_width=3.4)
    chip.metal([tilted(rounded(130, 146, 54, 11), 42)], GOLD, radius=2.5)
    handle = smooth([(120, 151), (118, 176), (121, 200), (118, 212), (142, 212), (139, 200), (142, 176), (140, 151)])
    chip.metal([tilted(handle, 42)], ('#8d5b34', '#2b1609'), radius=4)
    for y in (166, 182, 198):
        chip.metal([tilted(ellipse(130, y, 2.8, 2.8), 42)], GOLD, radius=1)
    chip.finish('knife')


def sword():
    chip = hunter_chip(6)
    blade = tilted([(119, 160), (119, 48), (128, 26), (137, 48), (137, 160)], 45)
    chip.metal([blade], STEEL, (120, 70), (180, 120), 1, 3.5)
    chip.stroke(tilted([(128, 158), (128, 58)], 45), 3, 1, '#4b5864', 0.75, 0.5)
    guard = smooth([(88, 158), (108, 160), (128, 163), (148, 160), (168, 158), (166, 170), (146, 172), (128, 174), (110, 172), (90, 170)], True)
    chip.metal([tilted(guard, 45)], GOLD, radius=2.6)
    chip.metal([tilted(rectangle(122, 172, 134, 208), 45)], ('#7a2a2a', '#2a0b0b'), radius=2.5)
    for y in range(177, 206, 6):
        chip.stroke(tilted([(122, y), (134, y + 3)], 45), 1.4, 1.4, '#d9ad55', 0.9, 0.3)
    chip.metal([tilted(ellipse(128, 215, 10, 10), 45)], GOLD, radius=3)
    chip.finish('sword')


def pike():
    chip = hunter_chip(7)
    shaft = chip.metal([tilted(rectangle(123, 96, 133, 224), 45)], WOOD, radius=2.5)
    chip.wood_grain(shaft, *tilted([(128, 98), (128, 222)], 45), 3)
    chip.metal([tilted([(120, 100), (76, 86), (90, 110), (120, 114)], 45), tilted([(136, 100), (180, 86), (166, 110), (136, 114)], 45)], STEEL, radius=3)
    head = tilted([(128, 20), (145, 66), (137, 98), (119, 98), (111, 66)], 45)
    chip.metal([head], STEEL, (150, 50), (200, 90), 1.1, 4)
    chip.stroke(tilted([(128, 94), (128, 30)], 45), 2.6, 0.8, '#43505c', 0.75, 0.5)
    chip.metal([tilted(rounded(128, 105, 24, 20), 45)], GOLD, radius=2.4)
    chip.finish('pike')


def axe():
    chip = hunter_chip(8)
    handle = chip.metal([tilted(smooth([(121, 44), (122, 120), (119, 222), (135, 222), (133, 120), (134, 44)]), 24)], WOOD, radius=3)
    chip.wood_grain(handle, *tilted([(128, 46), (127, 220)], 24), 4)
    edge = smooth([(62, 46), (48, 84), (60, 128)])
    head = np.vstack([smooth([(146, 62), (112, 62), (84, 56), (62, 46)])[:-1], edge, smooth([(60, 128), (84, 104), (112, 94), (146, 92)])[1:]])
    chip.metal([tilted(head, 24)], STEEL, (80, 40), (150, 120), 1.1, 5)
    inner = [(x + 9, y) for x, y in edge]
    chip.shape_fill(tilted(np.vstack([edge, inner[::-1]]), 24), '#ffffff', 0.6, 1)
    chip.metal([tilted(rounded(128, 77, 22, 36), 24)], ('#aab4be', '#3f4852'), radius=2.5)
    chip.finish('axe')


def sneak_attack():
    chip = hunter_chip(10)
    hood = smooth([(70, 226), (62, 160), (80, 92), (128, 48), (176, 92), (194, 160), (186, 226)], True)
    chip.flat([hood], '#000000', 0.6, 7)
    chip.metal([hood], ('#4c5a70', '#0b0f17'), radius=5, clip=chip.field)
    opening = smooth([(128, 84), (160, 108), (166, 146), (150, 182), (128, 194), (106, 182), (90, 146), (96, 108)], True)
    chip.flat([opening], '#04060a', 1, 1.4)
    for side in (-1, 1):
        eye = smooth([(128 + side * 9, 134), (128 + side * 20, 124), (128 + side * 31, 125), (128 + side * 21, 136)], True)
        chip.glow(ellipse(128 + side * 20, 130, 15, 9), '#6ff0dc', 0.5, 5)
        chip.flat([eye], '#d8fff6', 1, 0.5)
    blade = tilted([(118, 142), (116, 66), (128, 30), (140, 66), (138, 142)], 52)
    blade = np.array(blade) + (4, 46)
    chip.metal([blade], STEEL, (120, 110), (190, 170), 1.1, 3.5)
    chip.metal([np.array(tilted(rounded(128, 147, 48, 11), 52)) + (4, 46)], GOLD, radius=2.4)
    chip.metal([np.array(tilted(rectangle(121, 152, 135, 196), 52)) + (4, 46)], ('#7a2a2a', '#2a0b0b'), radius=3, clip=chip.field)
    chip.finish('sneak-attack')


def gentleman():
    hat = mirror([(0, -78), (21, -77), (19, -42), (33, -43), (31, -35), (0, -32)], 0)
    head = smooth(mirror([(0, -44), (17, -40), (19, -22), (13, -2), (0, 5)], 0), True)
    coat = smooth(mirror([(0, 6), (12, 8), (40, 18), (52, 40), (54, 66), (0, 66)], 0), True)
    shirt = [(-11, 8), (11, 8), (0, 46)]
    moustache = smooth(mirror([(0, -13), (8, -13), (16, -8), (7, -7), (0, -9)], 0), True)
    tie = [(0, 13), (-11, 7), (-11, 20), (0, 15), (11, 20), (11, 7)]
    silhouette = (hat, head, coat)
    parts = ((coat, ('#7b5a3a', '#2c1b0e')), (shirt, ('#ffffff', '#b9b2a4')), (head, ('#f0c8a4', '#9a6246')),
             (moustache, ('#6b4529', '#2c1a10')), (tie, ('#b23a42', '#4d1016')), (hat, ('#4f505c', '#101016')))
    return silhouette, parts, '#1c0e08'


def nobleman():
    collar = mirror([(0, 12), (14, 8), (30, -26), (45, -58), (50, -12), (58, 30), (62, 66), (0, 66)], 0)
    lining = mirror([(0, 14), (14, 10), (30, -18), (41, -42), (43, -6), (30, 34), (0, 60)], 0)
    head = smooth(mirror([(0, -56), (18, -50), (21, -26), (13, 0), (0, 11)], 0), True)
    ears = [(-19, -22), (-30, -46), (-16, -38), (16, -38), (30, -46), (19, -22)]
    hair = mirror([(0, -28), (9, -41), (18, -38), (21, -24), (22, -46), (12, -60), (0, -64)], 0)
    shirt = [(-11, 14), (11, 14), (0, 50)]
    silhouette = (collar, head, hair, ears)
    parts = ((collar, ('#4a4153', '#0b080e')), (lining, ('#e0303a', '#5c0510')), (shirt, ('#ffffff', '#a9a7b0')),
             (ears, ('#dfe4e2', '#71808d')), (head, ('#eef1ec', '#71808d')), (hair, ('#3b3544', '#08060a')))
    return silhouette, parts, '#e01818'


def dodge(chip, figure, ghost_color, name):
    silhouette, parts, eye_color = figure()
    for x, opacity in ((84, 0.16), (104, 0.32)):
        chip.flat([transform(part, x, 134, 1.02, (x - 144) * 0.14) for part in silhouette], ghost_color, opacity, 1)
    for part, colors in parts:
        chip.metal([transform(part, 146, 136, 1.06, 9)], colors, radius=3, clip=chip.field)
    for side in (-1, 1):
        eye = transform([(side * 8, -22)], 146, 136, 1.06, 9)[0]
        chip.flat([ellipse(*eye, 2.6, 2.1)], eye_color, 1, 0.3)
    for y, left in ((84, 48), (112, 36), (140, 36)):
        chip.stroke([(left, y), (left + 30, y)], 1, 4, ghost_color, 0.85, 0.6)
    chip.finish(name)


def doorway(chip, light, frame):
    arch = np.vstack([ellipse(128, 104, 46, 46, count=60)[30:], [(174, 200), (82, 200)]])
    frame_shape = np.vstack([ellipse(128, 104, 57, 57, count=60)[30:], [(185, 204), (71, 204)]])
    chip.metal([frame_shape], frame, radius=3)
    chip.flat([arch], '#050304')
    chip.paint(chip.mask(arch), chip.radial(light[0], light[1], (128, 130), 76))
    return chip.mask(arch)


def hunter_escape():
    chip = hunter_chip(10)
    arch = doorway(chip, ('#fff6cf', '#d08a35'), ('#b9aa92', '#4a4034'))
    chip.paint(arch * chip.mask(smooth([(70, 182), (110, 168), (150, 176), (190, 166), (190, 210), (70, 210)], True)), '#4a5a2c', 0.9)
    chip.shape_fill([(122, 172), (134, 172), (150, 204), (100, 204)], '#e9cf98', 0.9, 0.8, arch)
    chip.metal([[(82, 104), (82, 200), (50, 214), (50, 92)]], WOOD, (50, 100), (84, 200), radius=3)
    chip.metal([ellipse(58, 158, 3.4, 3.4)], GOLD, radius=1.4)
    chip.metal([[(104, 128), (148, 128), (148, 108), (196, 140), (148, 172), (148, 152), (104, 152)]], ('#fff0c0', '#c27c22'), (110, 110), (190, 170), 1, 4)
    chip.finish('hunter-escape')


def bat(x, y, scale, angle=0):
    return transform(mirror(BAT, 0), x, y, scale, angle)


def vampire_escape():
    chip = vampire_chip(20)
    arch = doorway(chip, ('#cfdcff', '#1d2a5a'), ('#6d6a78', '#211f28'))
    chip.shape_fill(ellipse(140, 96, 23, 23), '#fdfbe6', 1, 0.8, arch)
    chip.shape_fill(ellipse(140, 96, 34, 34), '#dfe6ff', 0.5, 9, arch, 'screen')
    for x in (104, 128, 152):
        chip.stroke([(x, 172), (x, 200)], 3, 3, '#0a0a14', 0.95, 0.3, arch)
    chip.metal([bat(128, 142, 1.25, -10)], ('#4b4356', '#0b080e'), radius=3)
    for x in (124, 131):
        chip.shape_fill(ellipse(x, 141, 1.9, 1.5), '#ff3b2c', 1, 0.3)
    chip.finish('vampire-escape')


def strength():
    chip = vampire_chip(11)
    for angle in range(0, 360, 24):
        ray = transform([(-3, -62), (3, -62), (0, -94)], MIDDLE, 118, 1, angle)
        chip.flat([ray], '#ff9a5c', 0.75, 0.8)
    skin = ('#dfe4e2', '#62707d')
    chip.metal([[(102, 158), (156, 158), (162, 206), (96, 206)]], ('#3a3142', '#0c090f'), radius=4)
    chip.metal([rounded(129, 172, 66, 15)], ('#f7f4ea', '#a39f97'), radius=2.5)
    chip.metal([rounded(128, 122, 88, 78, 5)], skin, (84, 90), (170, 160), 1, 6)
    for index, (top, height) in enumerate(((80, 58), (75, 63), (78, 60), (85, 52))):
        chip.metal([rounded(95 + index * 22, top + height / 2, 22, height, 4)], skin, (84, 84), (172, 140), 1, 4)
        chip.stroke([(88 + index * 22, top + 22), (95 + index * 22, top + 25), (102 + index * 22, top + 22)], 0.8, 0.8, '#27313b', 0.7, 0.6, middle_width=2)
    chip.metal([transform(rounded(0, 0, 66, 24, 3), 112, 142, 1, 10)], skin, (84, 130), (150, 160), 1, 4.5)
    chip.metal([transform(rounded(0, 0, 15, 14, 3), 136, 146, 1, 10)], ('#fff7ef', '#b59c98'), (130, 140), (146, 152), 0.8, 2)
    chip.target_pips(1)
    chip.finish('strength')


def claw():
    chip = vampire_chip(12)
    for index, (x, top, bottom) in enumerate(((84, 62, 160), (112, 46, 178), (140, 44, 176), (168, 56, 158))):
        path = smooth([(x + 18, top), (x + 8, (top + bottom) / 2), (x - 12, bottom)])
        chip.flat([ribbon(path, 1, 1, 24)], '#ff5a36', 0.35, 4)
        chip.flat([ribbon(path, 1, 1, 19)], '#f0b7a2', 0.9, 0.6)
        chip.flat([ribbon(path, 1, 1, 14)], '#190206', 1, 0.5)
        chip.stroke([(x + 13, top + 24), (x + 5, (top + bottom) / 2), (x - 7, bottom - 24)], 1, 1, '#c8141f', 0.9, 1, middle_width=5)
        nail = smooth([(x - 20, bottom - 24), (x - 2, bottom - 20), (x - 6, bottom), (x - 20, bottom + 18), (x - 19, bottom - 2)], True)
        chip.metal([nail], ('#fff3d6', '#8b7450'), (x - 20, bottom - 20), (x, bottom + 14), 1, 2.6)
    chip.target_pips(1)
    chip.finish('claw')


def teeth():
    chip = vampire_chip(13)
    lips = smooth([(46, 108), (84, 78), (112, 72), (128, 80), (144, 72), (172, 78), (210, 108), (180, 158), (128, 180), (76, 158)], True)
    chip.metal([lips], ('#f0343c', '#5c0510'), (60, 70), (190, 180), 1, 7)
    mouth_shape = smooth([(62, 109), (94, 94), (128, 97), (162, 94), (194, 109), (168, 144), (128, 160), (88, 144)], True)
    mouth = chip.mask(mouth_shape)
    chip.paint(mouth, '#120104')
    chip.shape_fill(ellipse(128, 154, 34, 16), '#a5303a', 0.9, 2, mouth)
    for index in range(-5, 6):
        if abs(index) == 3:
            continue
        x, width = 128 + index * 12.4, 12.4 if abs(index) < 3 else 11
        chip.shape_fill(rounded(x, 98, width, 34 - abs(index) * 2.4, 4), '#1c0408', 1, 0.4, mouth)
        chip.shape_fill(rounded(x, 97, width - 1.6, 32 - abs(index) * 2.4, 4), chip.linear('#fffdf2', '#b9ab90', (80, 84), (170, 118)), 1, 0.4, mouth)
    for side in (-1, 1):
        x = 128 + side * 37.5
        fang = np.vstack([smooth([(x - 8.5, 93), (x - 7, 120), (x - side * 1, 160)]), smooth([(x - side * 1, 160), (x + 7, 120), (x + 8.5, 93)])[1:]])
        chip.metal([fang], ('#fffdf2', '#b3a483'), (x - 8, 94), (x + 10, 150), 1, 3)
    for x, y, size in ((91, 172, 6), (164.5, 178, 7.5), (164.5, 198, 4.5)):
        drop = smooth([(x, y - size * 2), (x + size, y + size * 0.3), (x, y + size * 1.2), (x - size, y + size * 0.3)], True)
        chip.metal([drop], ('#ff5c5c', '#7d0610'), (x - 5, y - 6), (x + 6, y + 6), 1, 2)
    chip.target_pips(1)
    chip.finish('teeth')


def wolf_head(chip, x, y, scale, colors):
    def placed(points):
        return transform([(px - MIDDLE, py - MIDDLE) for px, py in points], x, y, scale)

    ear = [(84, 96), (76, 38), (116, 76)]
    chip.metal([placed(ear), placed(mirror(ear, MIDDLE)[3:])], colors, radius=4 * scale)
    chip.flat([placed([(88, 84), (83, 54), (104, 76)]), placed([(168, 84), (173, 54), (152, 76)])], '#3a1a20', 0.85, 1)
    head = mirror([(128, 66), (104, 72), (82, 92), (62, 122), (74, 124), (64, 146), (82, 146), (80, 164), (98, 160), (108, 192), (128, 202)], MIDDLE)
    chip.metal([placed(head)], colors, (x - 60 * scale, y - 50 * scale), (x + 50 * scale, y + 60 * scale), 1, 5 * scale)
    muzzle = mirror([(128, 118), (116, 126), (106, 158), (110, 186), (128, 198)], MIDDLE)
    chip.flat([placed(muzzle)], '#dcdfe4', 0.5, 2.5 * scale)
    for side in (-1, 1):
        chip.flat([placed([(128 + side * 12, 126), (128 + side * 40, 108), (128 + side * 36, 124), (128 + side * 18, 130)])], '#0a0608', 0.95, 0.8)
        chip.flat([placed(ellipse(128 + side * 27, 120, 8, 4.4, -24 * side))], '#ffc22e', 1, 0.5)
        chip.flat([placed(ellipse(128 + side * 26, 120, 1.9, 4))], '#0a0303', 1, 0.3)
        chip.flat([placed([(128 + side * 8, 176), (128 + side * 15, 174), (128 + side * 11, 192)])], '#ffffff', 1, 0.3)
        chip.stroke(placed([(128, 170), (128 + side * 10, 176), (128 + side * 19, 168)]), 2 * scale, 1, '#0a0608', 0.95, 0.5)
    chip.metal([placed(smooth([(116, 154), (128, 150), (140, 154), (134, 166), (128, 169), (122, 166)], True))], ('#4a434b', '#070507'), radius=2 * scale)


def wolves():
    chip = vampire_chip(14)
    chip.glow(ellipse(128, 70, 50, 40), '#ff9c62', 0.35, 20)
    wolf_head(chip, 160, 104, 0.74, ('#6d7079', '#1d1e25'))
    wolf_head(chip, 102, 132, 0.86, ('#b9bec8', '#444a56'))
    chip.target_pips(2)
    chip.finish('wolves')


def rat(chip, x, y, scale, flip, colors):
    def placed(points):
        return transform(points, x, y, scale, 0, flip)

    tail = placed(smooth([(44, 12), (70, 18), (84, 2), (70, -14), (84, -30)]))
    chip.metal([ribbon(tail, 6 * scale, 1.6 * scale)], ('#e9a79b', '#8a4a48'), radius=1.5)
    for foot_x in (-32, -18, 26, 40):
        chip.metal([placed(rounded(foot_x, 27, 15, 7))], ('#e9a79b', '#8a4a48'), radius=1.4)
    body = smooth([(-76, 12), (-58, -6), (-42, -14), (-22, -18), (4, -32), (34, -26), (52, 0), (48, 24), (10, 28), (-30, 24), (-58, 22)], True)
    chip.metal([placed(body)], colors, placed([(-30, -30)])[0], placed([(40, 34)])[0], 1, 6 * scale)
    chip.metal([placed(ellipse(-38, -18, 11, 12))], ('#d79a92', '#6a3a3a'), radius=3 * scale)
    chip.flat([placed(ellipse(-58, 0, 3.4, 3.4))], '#ff2b20', 1, 0.5)
    chip.flat([placed(ellipse(-59, -1, 1.1, 1.1))], '#ffffff', 1, 0.2)
    chip.metal([placed(ellipse(-76, 11, 4, 3.6))], ('#f3b0a6', '#8a4a48'), radius=1)
    chip.flat([placed([(-70, 19), (-65, 19), (-67.5, 27)])], '#fff6dc', 1, 0.2)
    for end_y in (2, 12, 22):
        line = placed([(-68, 11), (-82, (11 + end_y) / 2 + 2), (-94, end_y)])
        chip.stroke(line, 0.9, 0.5, '#e8ddd6', 0.75, 0.3)


def rats():
    chip = vampire_chip(15)
    rat(chip, 136, 92, 0.84, True, ('#6b5c58', '#241b1b'))
    rat(chip, 120, 158, 0.92, False, ('#a08d84', '#3e312e'))
    chip.target_pips(2)
    chip.finish('rats')


def bats():
    chip = vampire_chip(16)
    chip.glow(ellipse(128, 116, 62, 62), '#ff8a48', 0.6, 16)
    chip.flat([ellipse(128, 116, 56, 56)], chip.radial('#ffe0a0', '#d0602a', (108, 96), 90), 1, 0.8)
    for x, y, radius in ((104, 98, 9), (150, 136, 12), (146, 88, 6)):
        chip.flat([ellipse(x, y, radius, radius)], '#a8421c', 0.35, 2)
    flock = ((128, 120, 1.25, -5), (74, 84, 0.58, -16), (184, 86, 0.6, 14), (72, 156, 0.52, 8), (186, 158, 0.55, -10), (128, 62, 0.48, 4), (124, 180, 0.5, -4))
    for x, y, scale, angle in flock:
        chip.metal([bat(x, y, scale, angle)], ('#4c4152', '#0a070c'), radius=3 * scale)
        for side in (-1, 1):
            eye = transform([(side * 3, -3)], x, y, scale, angle)[0]
            chip.flat([ellipse(*eye, 1.6 * scale, 1.3 * scale)], '#ff3b2c', 1, 0.2)
    chip.target_pips(3)
    chip.finish('bats')


def fog():
    chip = vampire_chip(17)
    chip.paint(chip.field, chip.radial('#37524a', '#0b1614', (120, 110), 120), 0.85)
    for _ in range(46):
        x, y = chip.random.uniform(40, 216), chip.random.uniform(70, 206)
        chip.flat([ellipse(x, y, chip.random.uniform(20, 48), chip.random.uniform(6, 14))], '#a9cdb9', 0.09, 6)
    skull = smooth(mirror([(128, 54), (98, 60), (80, 88), (82, 118), (98, 132), (102, 156), (128, 162)], MIDDLE), True)
    chip.flat([skull], '#d5efdf', 0.55, 3)
    chip.flat([skull], '#e6faee', 0.4, 8)
    for side in (-1, 1):
        chip.flat([ellipse(128 + side * 20, 104, 13, 15, side * 14)], '#07110e', 0.92, 1.6)
        chip.flat([ellipse(128 + side * 19, 106, 3.4, 3.4)], '#8dff9a', 1, 1)
        chip.glow(ellipse(128 + side * 19, 106, 9, 9), '#5dff7a', 0.6, 5)
    chip.flat([[(128, 118), (120, 134), (136, 134)]], '#07110e', 0.85, 1.2)
    for x in (110, 119, 128, 137, 146):
        chip.stroke([(x, 144), (x, 160)], 2, 2, '#07110e', 0.75, 0.9)
    wisps = (
        [(34, 150), (66, 134), (94, 150), (124, 164), (156, 148), (178, 130), (196, 146), (184, 162), (172, 152)],
        [(222, 178), (190, 190), (160, 176), (126, 182), (92, 196), (64, 182), (70, 164), (86, 170)],
        [(42, 84), (64, 68), (84, 78), (78, 92), (66, 86)],
        [(216, 104), (194, 92), (184, 74), (198, 62), (206, 74)],
    )
    for wisp in wisps:
        chip.stroke(wisp, 2, 2, '#cfeadb', 0.45, 5, chip.field, 26)
        chip.stroke(wisp, 1, 1.5, '#f0fff6', 0.8, 1.1, chip.field, 9)
    chip.target_pips(3)
    chip.finish('fog')


def scare():
    chip = vampire_chip(18)
    chip.paint(chip.field, chip.radial('#3a0a10', '#050102', (128, 112), 110), 0.9)
    for radius, opacity in ((92, 0.25), (74, 0.35), (56, 0.5)):
        ring = chip.mask(ellipse(128, 112, radius, radius * 0.8, count=120)) - chip.mask(ellipse(128, 112, radius - 4, radius * 0.8 - 4, count=120))
        chip.paint(ring.clip(0, 1), '#ff4a3a', opacity, chip.field)
    for side in (-1, 1):
        x = 128 + side * 28
        brow = [(x - side * 26, 88), (x + side * 22, 98), (x + side * 20, 104), (x - side * 24, 96)]
        chip.flat([brow], '#120205', 1, 0.8)
        chip.glow(ellipse(x, 112, 26, 14), '#ff2a1a', 0.8, 10)
        eye = [(x - side * 22, 108), (x, 104), (x + side * 18, 114), (x, 120)]
        chip.flat([smooth(eye, True)], '#ffd2a0', 1, 0.6)
        chip.flat([ellipse(x, 112, 5, 7)], '#b00010', 1, 0.4)
        chip.flat([ellipse(x, 112, 2, 4)], '#0a0000', 1, 0.2)
    for angle in (-30, -10, 10, 30):
        for side in (-1, 1):
            spike = transform([(-3, 0), (3, 0), (0, -18)], 128 + side * 86, 112, 1, side * 90 + angle)
            chip.flat([spike], '#ff7a4a', 0.55, 1)
    figure = smooth([(184, 150), (194, 146), (198, 156), (192, 176), (200, 196), (194, 198), (186, 180), (178, 196), (172, 194), (180, 172), (174, 160)], True)
    chip.flat([figure], '#e8d8c8', 0.85, 0.8)
    chip.flat([ellipse(190, 140, 6, 6)], '#e8d8c8', 0.85, 0.6)
    chip.target_pips(1)
    chip.finish('scare')


def hunter_back():
    chip = hunter_chip(30)
    for angle in range(0, 360, 45):
        length = 80 if angle % 90 == 0 else 52
        chip.metal([transform([(0, -length), (11, -14), (0, 0), (-11, -14)], MIDDLE, MIDDLE, 1, angle)], GOLD, radius=2.6)
    chip.metal([ellipse(128, 128, 25, 25)], ('#4b6f8f', '#13222f'), (110, 110), (146, 146), 1, 4)
    chip.metal([rectangle(124, 110, 132, 147), rectangle(115, 118, 141, 126)], GOLD, (115, 110), (141, 147), 0.8, 1.8)
    chip.finish('hunter-back')


def vampire_back():
    chip = vampire_chip(31)
    for angle in range(0, 360, 30):
        chip.flat([transform([(0, -90), (5, -70), (0, -56), (-5, -70)], MIDDLE, MIDDLE, 1, angle)], '#d9353c', 0.45, 0.6)
    chip.metal([bat(128, 116, 1.28)], ('#8f93a2', '#1d1e26'), radius=4)
    for side in (-1, 1):
        chip.flat([ellipse(128 + side * 4, 112, 2.3, 1.9)], '#ff2a20', 1, 0.3)
    drop = smooth([(128, 142), (141, 166), (128, 181), (115, 166)], True)
    chip.metal([drop], ('#ff5c5c', '#7d0610'), (116, 148), (140, 180), 1, 4)
    chip.finish('vampire-back')


def zombie():
    chip = Chip(40, '#4a5a3c', '#12180d', '#8a9478', '#2c3322', '#1a2012')
    coat = smooth(mirror([(128, 178), (154, 180), (194, 196), (214, 240), (128, 240)], MIDDLE), True)
    chip.metal([coat], ('#5a5348', '#1d1a15'), radius=4, clip=chip.field)
    skin = ('#b4c48c', '#4c5f3a')
    for side in (-1, 1):
        chip.metal([ellipse(128 + side * 47, 122, 10, 16)], skin, radius=3)
    head = smooth(mirror([(128, 54), (160, 60), (176, 92), (172, 130), (160, 166), (144, 188), (128, 190)], MIDDLE), True)
    face = chip.metal([head], skin, (88, 70), (168, 180), 1, 6)
    for side, size in ((-1, 14), (1, 11)):
        chip.shape_fill(ellipse(128 + side * 21, 114, size + 6, size + 5), '#1c2413', 0.6, 4, face)
        chip.metal([ellipse(128 + side * 21, 114, size, size * 0.9)], ('#f4f1c8', '#a59d62'), radius=3)
        chip.shape_fill(ellipse(128 + side * 21 + 3, 116, 3.6, 3.6), '#141008')
    chip.shape_fill([(124, 126), (132, 126), (135, 144), (121, 144)], '#1c2413', 0.75, 1.2, face)
    mouth = smooth([(100, 158), (118, 153), (142, 156), (158, 150), (152, 172), (130, 176), (108, 172)], True)
    chip.shape_fill(mouth, '#180a08', 1, 0.6, face)
    for x, top, height in ((110, 156, 8), (124, 154, 10), (146, 153, 9), (117, 168, -8), (138, 170, -9)):
        chip.shape_fill(rectangle(x - 4, min(top, top + height), x + 4, max(top, top + height)), '#d8cf9a', 1, 0.4, face)
    chip.stroke([(104, 70), (116, 84), (112, 98)], 2, 1.5, '#5a1715', 1, 0.5, face, 4)
    for x, y in ((107, 76), (114, 85), (113, 94)):
        chip.stroke([(x - 6, y + 2), (x + 6, y - 2)], 1.5, 1.5, '#1a120c', 1, 0.3, face)
    chip.strands([(96, 78), (112, 58), (144, 56), (162, 78)], [(88, 62), (108, 40), (150, 42), (172, 64)], 90, ['#2a2618', '#4a4430'], 2, 5, 5, 0.9)
    chip.finish('zombie')


if __name__ == '__main__':
    chips = {draw_chip.__name__.replace('_', '-'): draw_chip for draw_chip in (
        crucifix, peg, silver_bullet, holy_water, knife, sword, pike, axe, sneak_attack, hunter_escape, hunter_back,
        strength, claw, teeth, wolves, rats, bats, fog, scare, vampire_escape, vampire_back, zombie)}
    chips['hunter-dodge'] = lambda: dodge(hunter_chip(9), gentleman, '#bcd8ee', 'hunter-dodge')
    chips['vampire-dodge'] = lambda: dodge(vampire_chip(19), nobleman, '#ff9a9a', 'vampire-dodge')
    for wanted in sys.argv[1:] or chips:
        chips[wanted]()
