from pathlib import Path

import numpy as np

from painter import Painter, ellipse, mirror, ribbon, smooth, transform

CENTER = 240
OUTPUT = Path(__file__).resolve().parent.parent / 'resources' / 'portraits'
BAT = [(0, -6), (5, -14), (8, -5), (22, -16), (44, -14), (62, 4), (48, 0), (40, 12), (28, 4), (18, 14), (8, 8), (0, 18)]


def bat_shape(x, y, scale, angle=0):
    return transform(mirror(BAT, 0), x, y, scale, angle)


def both_sides(points):
    return [(side, [(CENTER + side * dx, y) for dx, y in points]) for side in (-1, 1)]


class Portrait:
    def __init__(self, seed, skin_light, skin_dark, jaw=60, chin=396, cheek=73, hollow=0.32, shadow='#3a1710'):
        self.painter = Painter(480, 600, 3, seed)
        self.skin_light, self.skin_dark, self.shadow = skin_light, skin_dark, shadow
        self.jaw, self.chin, self.cheek, self.hollow = jaw, chin, cheek, hollow
        self.face = None

    def backdrop(self, inner, outer, center, radius):
        self.painter.image[:] = self.painter.radial(inner, outer, center, radius)

    def torso(self, coat_light, coat_dark):
        p = self.painter
        half = [(CENTER, 425), (285, 432), (330, 456), (395, 482), (438, 520), (458, 620), (CENTER, 620)]
        outline = smooth(mirror(half, CENTER), True)
        p.shape_fill(outline, '#000000', 0.6, 14)
        area = p.mask(outline)
        p.paint(area, p.linear(coat_light, coat_dark, (70, 450), (420, 560)))
        p.strands([(60, 500), (240, 440), (430, 500)], [(30, 610), (240, 610), (450, 610)], 500,
                  [coat_light, coat_dark, '#000000'], 1.0, 5, 8, 0.16, area)
        p.shape_fill([(300, 430), (480, 430), (480, 620), (330, 620)], '#000000', 0.45, 26, area)

    def neck(self):
        p = self.painter
        area = p.mask(smooth([(198, 350), (194, 420), (186, 470), (294, 470), (286, 420), (282, 350)]))
        p.paint(area, p.linear(self.skin_light, self.skin_dark, (190, 400), (285, 410)))
        p.shape_fill(ellipse(252, 392, 66, 42), self.shadow, 0.85, 10, area)

    def shirt_and_lapels(self, coat_light, coat_dark, waistcoat):
        p = self.painter
        p.shape_fill([(196, 440), (284, 440), (262, 620), (218, 620)], waistcoat)
        p.shape_fill([(200, 436), (280, 436), (240, 560)], p.linear('#e9e2d3', '#8c8478', (205, 440), (285, 460)))
        for _, lapel in both_sides([(42, 424), (92, 462), (74, 508), (84, 516), (14, 622), (2, 622), (30, 500)]):
            p.shape_fill(lapel, '#000000', 0.6, 6)
            p.shape_fill(lapel, p.linear(coat_light, coat_dark, (150, 430), (330, 560)))
            for start, end in zip(lapel[1:4], lapel[2:5]):
                p.stroke([start, end], 1.4, 1.4, '#000000', 0.6, 0.4)
            p.stroke([(x + 1.6, y + 1) for x, y in lapel[1:3]], 0.8, 0.8, '#ffffff', 0.25, 0.4)

    def wing_collar(self, light='#f3ecdd', dark='#8f877b'):
        p = self.painter
        for _, collar in both_sides([(47, 398), (50, 438), (8, 452), (30, 430), (30, 414)]):
            p.shape_fill(collar, '#000000', 0.5, 4)
            p.shape_fill(collar, p.linear(light, dark, (190, 420), (290, 430)))

    def ears(self, pointed=False):
        p = self.painter
        for side in (-1, 1):
            base = CENTER + side * (self.cheek - 2)
            if pointed:
                ear = smooth([(base + side * dx, y) for dx, y in ((0, 238), (14, 218), (27, 176), (22, 240), (13, 282), (0, 296))], True)
            else:
                ear = ellipse(base + side * 5, 266, 12, 27, side * 8)
            p.shape_fill(ear, p.linear(self.skin_light, self.skin_dark, (160, 250), (320, 260)))
            p.shape_fill(ellipse(base + side * 6, 264, 5, 16, side * 8), self.shadow, 0.55, 2)

    def head(self):
        p = self.painter
        half = [(0, 128), (40, 134), (66, 163), (self.cheek, 208), (self.cheek, 250), (self.cheek - 4, 288),
                (self.jaw, 332), (self.jaw * 0.68, self.chin - 27), (self.jaw * 0.34, self.chin - 4), (0, self.chin)]
        self.face = face = p.mask(smooth(mirror([(CENTER + dx, y) for dx, y in half], CENTER), True))
        p.paint(face, p.linear(self.skin_light, self.skin_dark, (195, 220), (335, 285)))
        p.shape_fill(ellipse(206, 190, 42, 24), '#fff0d8', 0.28, 12, face)
        p.shape_fill([(256, 120), (330, 120), (330, 400), (246, 400), (262, 330), (250, 280)], self.shadow, 0.42, 14, face)
        for side in (-1, 1):
            x = CENTER + side * 35
            p.shape_fill(ellipse(x, 256, 26, 16), self.shadow, 0.5, 6, face)
            p.shape_fill(ellipse(x + side * 10, 282, 22, 8, side * -18), '#ffe2c0', 0.30 if side < 0 else 0.12, 6, face)
        for _, hollow in both_sides([(70, 292), (38, 318), (34, 346), (62, 336)]):
            p.shape_fill(hollow, self.shadow, self.hollow, 9, face)
        self.nose()

    def nose(self):
        p, face = self.painter, self.face
        p.shape_fill([(243, 236), (252, 262), (262, 304), (258, 318), (243, 314)], self.shadow, 0.5, 4, face)
        p.stroke([(237, 240), (235, 272), (236, 302)], 5, 10, '#fff0d8', 0.45, 3, face)
        p.shape_fill(ellipse(238, 306, 9, 7), '#ffeed6', 0.42, 3, face)
        p.shape_fill(ellipse(241, 322, 22, 6), self.shadow, 0.5, 4, face)
        for side, wing in both_sides([(12, 298), (19, 307), (15, 317)]):
            p.stroke(wing, 1, 1.4, self.shadow, 0.65, 0.5, face, 2.6)
            p.shape_fill(ellipse(CENTER + side * 8, 317, 5, 2.4, side * 14), '#1d0805', 0.85, 0.7, face)

    def eyes(self, iris, glow=None, squint=1.0, lid='#2a0f0a'):
        p = self.painter
        for side in (-1, 1):
            x, y = CENTER + side * 34, 257
            inner, outer = (x - side * 15, y + 2), (x + side * 16, y - 1)
            upper = smooth([inner, (x - side * 5, y - 7 * squint), (x + side * 7, y - 7 * squint), outer])
            lower = smooth([outer, (x + side * 5, y + 6 * squint), (x - side * 7, y + 6 * squint), inner])
            eye = p.mask(np.vstack([upper, lower]))
            p.paint(eye, '#e9dfd0' if side < 0 else '#b7a99b')
            p.shape_fill(ellipse(x, y - 1, 7.6, 7.6), '#14100f', 1, 0.4, eye)
            p.shape_fill(ellipse(x, y - 1, 6.7, 6.7), p.radial('#ffd0a0' if glow else '#c8dbe2', iris, (x - 1, y + 2), 7), 1, 0, eye)
            p.shape_fill(ellipse(x, y - 1, 3.1, 3.1), '#050303', 1, 0.3, eye)
            p.shape_fill(ellipse(x, y - 8, 18, 5), '#000000', 0.5, 2.4, eye)
            p.shape_fill(ellipse(x - 2.4, y - 3.4, 1.5, 1.5), '#ffffff', 0.95, 0.2)
            p.shape_fill(ribbon(upper, 1.2, 2.2, 3.4), lid, 0.95, 0.3)
            p.shape_fill(ribbon(lower, 0.8, 0.8, 1.3), lid, 0.55, 0.4)
            p.stroke([(x - side * 13, y - 8), (x, y - 14), (x + side * 18, y - 8)], 0.8, 0.8, self.shadow, 0.6, 0.6, self.face, 1.8)
            p.stroke([(x - side * 13, y + 9), (x, y + 14), (x + side * 14, y + 10)], 0.8, 0.8, self.shadow, 0.5, 1, self.face, 2)
            if glow:
                p.shape_fill(ellipse(x, y, 17, 11), glow, 0.45, 7, mode='screen')

    def brows(self, colors, thickness=8, tilt=3, drop=0, arch=5):
        p = self.painter
        for side, (inner, peak, outer) in both_sides([(12, 242 + tilt + drop), (42, 234 - arch + drop), (60, 241 - tilt * 0.6 + drop)]):
            p.stroke([inner, peak, outer], thickness * 0.9, 1.5, colors[0], 0.85, 1, self.face, thickness)
            p.strands([inner, peak, (outer[0] - side * 6, outer[1])],
                      [(inner[0] + side * 9, inner[1] - 8), (peak[0] + side * 10, peak[1] - 3), outer], 110, colors, 1.5, 1, 1.6, 0.9)

    def mouth(self, lip, width=25, curve=0):
        p, face, y = self.painter, self.face, 349
        left, right = CENTER - width, CENTER + width
        p.shape_fill([(left, y + curve), (232, y - 6), (240, y - 4), (248, y - 6), (right, y + curve), (240, y + 2)], lip, 0.8, 1, face)
        p.shape_fill(smooth([(left + 4, y + 1), (240, y + 1), (right - 4, y + 1), (256, y + 9), (224, y + 9)], True), lip, 0.65, 1.2, face)
        p.shape_fill(ellipse(234, y + 6, 9, 2), '#ffd6bd', 0.4, 1.4, face)
        p.stroke([(left - 1, y + curve), (228, y), (240, y + 1.5), (252, y), (right + 1, y + curve)], 1, 1, '#250a07', 0.95, 0.4, face, 2.4)
        p.shape_fill(ellipse(241, y + 18, 20, 5), self.shadow, 0.45, 4, face)

    def wrinkles(self, opacity):
        p, face = self.painter, self.face
        for y in (190, 202, 214):
            p.stroke([(196, y + 3), (222, y - 2), (258, y - 1), (286, y + 4)], 0.5, 0.5, self.shadow, opacity, 0.8, face, 2)
        for side, fold in both_sides([(20, 306), (34, 324), (38, 346)]):
            p.stroke(fold, 1, 1, self.shadow, min(1, opacity * 1.3), 1, face, 3)
            for angle in (-6, 1, 8):
                p.stroke([(CENTER + side * 54, 258 + angle * 0.5), (CENTER + side * 68, 258 + angle * 1.7)], 1.6, 0.4, self.shadow, opacity, 0.6, face)
            p.stroke([(CENTER + side * 4, 226), (CENTER + side * 5, 244)], 0.8, 0.8, self.shadow, opacity, 0.7, face)

    def moustache(self, colors, spread=46, droop=14, curl=0, thickness=12):
        p, y = self.painter, 332
        for side, spine in both_sides([(1, y - 3), (18, y + 2), (spread * 0.75, y + droop), (spread, y + droop - curl)]):
            p.stroke(spine, thickness * 0.7, 1.5, '#000000', 0.35, 4, middle_width=thickness * 1.2)
            p.stroke(spine, thickness * 0.8, 1.2, colors[0], 1, 0.6, middle_width=thickness)
            upper = [(spine[0][0], spine[0][1] - thickness * 0.4), (spine[1][0], spine[1][1] - thickness * 0.4), spine[2]]
            p.strands(upper, [(CENTER + side * 14, y + thickness * 0.8), spine[2], spine[3]], 260, colors, 1.4, 2, 1.2, 0.9)

    def finish(self, name, frame_light='#e2bf74', frame_dark='#6b4a1d'):
        p = self.painter
        p.paint(1 - p.mask(ellipse(240, 290, 270, 340), blur=50), '#050203', 0.7)
        p.grain(0.014)
        for inset, width, light, dark in ((0, 12, '#1c120c', '#080503'), (5, 4, frame_light, frame_dark), (12, 1.2, frame_light, frame_dark)):
            ring = p.mask(self.inset_rectangle(inset)) - p.mask(self.inset_rectangle(inset + width))
            p.paint(ring.clip(0, 1), p.linear(light, dark, (0, 0), (480, 600)))
        p.save(OUTPUT / f'{name}.png', 720)
        p.save(OUTPUT / 'small' / f'{name}.png', 240)

    def inset_rectangle(self, inset):
        return [(inset, inset), (480 - inset, inset), (480 - inset, 600 - inset), (inset, 600 - inset)]


def van_helsing():
    portrait = Portrait(11, '#dba57f', '#713c29', hollow=0.42)
    p = portrait.painter
    portrait.backdrop('#3d5568', '#0b0f16', (120, 160), 420)
    window = np.vstack([ellipse(112, 130, 62, 84)[30:], [(174, 420), (50, 420)]])
    p.shape_fill(window, '#bcd6e2', 0.65, 20, mode='screen')
    p.shape_fill(window, '#7f9fb0', 0.8, 1)
    p.shape_fill(ellipse(92, 120, 46, 46), '#f7f6e2', 0.4, 14, mode='screen')
    p.shape_fill(ellipse(92, 120, 24, 24), '#f7f6e2', 0.95, 1.4)
    for x in (81, 112, 143):
        p.stroke([(x, 45), (x, 420)], 3, 3, '#0d1218', 0.95)
    for y in range(90, 420, 48):
        p.stroke([(48, y), (176, y)], 2.4, 2.4, '#0d1218', 0.95)
    for x, tint in zip((340, 368, 400, 428), ('#4a2018', '#26352c', '#54401f', '#2b2238')):
        p.shape_fill([(x, 150), (x + 26, 150), (x + 26, 420), (x, 420)], tint, 0.5, 2)
    portrait.torso('#5b3d27', '#1d110a')
    portrait.neck()
    portrait.shirt_and_lapels('#6d4a2e', '#24150c', '#3d2f22')
    portrait.ears()
    p.strands([(170, 190), (164, 250), (172, 300)], [(146, 260), (142, 320), (160, 352)], 420, ['#8d8983', '#c9c4ba', '#5f5b57'], 1.8, 5, 4)
    p.strands([(310, 190), (316, 250), (308, 300)], [(334, 260), (338, 320), (320, 352)], 420, ['#57534f', '#8d8983', '#37332f'], 1.8, 5, 4)
    portrait.head()
    portrait.wrinkles(0.5)
    portrait.eyes('#4f86a0', squint=0.86)
    portrait.mouth('#7c3a30')
    grey = ['#8f8a82', '#d8d3c8', '#b4aea4', '#6b665f', '#efeadf']
    dark_grey = ['#6b665f', '#8f8a82', '#4b4742', '#aaa49a']
    beard = smooth(mirror([(240, 366), (262, 362), (286, 346), (311, 292), (310, 340), (294, 390), (268, 428), (240, 446)], CENTER), True)
    p.shape_fill(beard, '#000000', 0.5, 9)
    p.shape_fill(beard, p.linear('#a39d93', '#4a4641', (180, 340), (305, 400)), 1, 1)
    p.strands([(169, 290), (186, 350), (220, 364), (240, 366)], [(174, 366), (192, 414), (222, 444), (240, 456)], 1100, grey, 1.5, 5, 4)
    p.strands([(311, 290), (294, 350), (260, 364), (240, 366)], [(306, 366), (288, 414), (258, 444), (240, 456)], 1100, dark_grey, 1.5, 5, 4)
    portrait.moustache(grey, 48, 22, -2, 15)
    portrait.brows(grey[2:] + grey[:2], 11, 5, 1, 4)
    p.shape_fill(ellipse(240, 182, 92, 36), '#000000', 0.8, 10, portrait.face)
    crown = smooth([(170, 172), (168, 120), (178, 70), (208, 52), (238, 62), (270, 50), (302, 70), (312, 120), (310, 172)], True)
    brim = smooth([(62, 168), (110, 150), (170, 152), (240, 160), (310, 152), (370, 150), (420, 170), (372, 192), (308, 200), (240, 206), (172, 200), (108, 190)], True)
    p.shape_fill(crown, '#000000', 0.5, 8)
    area = p.mask(crown)
    p.paint(area, p.linear('#6b4b31', '#1e120b', (175, 80), (310, 130)))
    p.shape_fill([(230, 56), (250, 56), (246, 130), (238, 130)], '#000000', 0.5, 8, area)
    p.stroke([(194, 74), (188, 110), (186, 140)], 10, 16, '#d2a67a', 0.3, 7, area)
    p.shape_fill([(160, 136), (320, 136), (320, 174), (160, 174)], '#17100c', 0.95, 0.5, area)
    p.shape_fill(brim, '#000000', 0.5, 8)
    area = p.mask(brim)
    p.paint(area, p.linear('#755236', '#1c110a', (90, 150), (380, 195)))
    p.shape_fill(ellipse(240, 160, 84, 13), '#000000', 0.65, 5, area)
    p.stroke([(64, 168), (110, 151), (168, 153)], 1.5, 1.5, '#e0b888', 0.6, 0.8, area, 3)
    p.stroke([(62, 172), (108, 187), (240, 202), (372, 188), (420, 174)], 2, 2, '#000000', 0.5, 2, area, 10)
    for point in smooth([(196, 452), (212, 500), (240, 522), (268, 500), (284, 452)])[::3]:
        p.shape_fill(ellipse(*point, 2.2, 2.2), '#d9b45c')
    cross = p.mask([(234, 518), (246, 518), (246, 582), (234, 582)], [(218, 534), (262, 534), (262, 546), (218, 546)])
    p.emboss(cross, p.linear('#ffe9a6', '#a87525', (220, 520), (262, 582)), 1, 1.6)
    portrait.finish('van-helsing')


def forge(p):
    for row, y in enumerate(range(0, 600, 34)):
        for x in range(-40 if row % 2 else -5, 480, 70):
            tint = ['#5a3424', '#4a2a1e', '#66402c', '#3f2419'][p.random.integers(4)]
            p.shape_fill([(x + 2, y + 2), (x + 67, y + 2), (x + 67, y + 31), (x + 2, y + 31)], tint, 0.55, 1.2)
    p.shape_fill(ellipse(70, 380, 150, 170), '#ff7a1e', 0.6, 40, mode='screen')
    hearth = [(0, 440), (0, 290), (50, 262), (104, 290), (118, 440)]
    p.shape_fill(hearth, '#1a0905', 0.9, 2)
    for x, height, width in ((14, 92, 15), (36, 124, 18), (60, 106, 17), (84, 84, 14)):
        for share, color in ((1, '#e2430f'), (0.7, '#ff9a24'), (0.4, '#fff0a0')):
            flame = [(x - width * share, 436), (x - width * 0.8 * share, 436 - height * 0.45 * share), (x + 4 * share, 436 - height * share),
                     (x + width * 0.9 * share, 436 - height * 0.4 * share), (x + width * share, 436)]
            p.shape_fill(smooth(flame, True), color, 0.9, 1.6)
    for x, y, size in ((396, 96, 34), (436, 190, 30)):
        shoe = [(x + np.cos(t) * size * 0.8, y + np.sin(t) * size) for t in np.linspace(0.65 * np.pi, 2.35 * np.pi, 24)]
        p.shape_fill(ribbon(np.array(shoe) + 3, 9, 9, 14), '#000000', 0.5, 3)
        p.shape_fill(ribbon(shoe, 9, 9, 14), '#6d6a69', 1, 0.6)
        p.shape_fill(ribbon(np.array(shoe) - 1.6, 1, 1, 3), '#c9b8a4', 0.5, 1)
    for _ in range(60):
        x, y = p.random.uniform(0, 260), p.random.uniform(90, 400)
        p.shape_fill(ellipse(x, y, 1.3, 1.3), '#ffc45c', p.random.uniform(0.3, 0.9), 0.4)


def work_shirt(portrait):
    p = portrait.painter
    half = [(CENTER, 420), (304, 426), (352, 440), (420, 462), (462, 506), (486, 620), (CENTER, 620)]
    outline = smooth(mirror(half, CENTER), True)
    p.shape_fill(outline, '#000000', 0.6, 14)
    area = p.mask(outline)
    p.paint(area, p.linear('#d8ccb0', '#6f6450', (70, 450), (420, 560)))
    for x in range(10, 480, 17):
        p.stroke([(x, 420), (x + (x - CENTER) * 0.06, 620)], 1.6, 1.6, '#7b8aa0', 0.4, 0.8, area)
    p.shape_fill([(310, 420), (500, 420), (500, 620), (340, 620)], '#000000', 0.42, 26, area)
    for side, fold in both_sides([(150, 470), (128, 530), (136, 610)]):
        p.stroke(fold, 2, 3, '#2a2014', 0.5, 4, area, 8)
    throat = smooth([(182, 340), (176, 410), (160, 440), (240, 520), (320, 440), (304, 410), (298, 340)])
    skin = p.mask(throat)
    p.paint(skin, p.linear(portrait.skin_light, portrait.skin_dark, (180, 400), (300, 415)))
    p.shape_fill(ellipse(250, 398, 84, 40), portrait.shadow, 0.7, 12, skin)
    for _, tendon in both_sides([(44, 400), (30, 432), (8, 458)]):
        p.stroke(tendon, 2, 1, portrait.shadow, 0.45, 3, skin, 6)
    for side, collar in both_sides([(66, 410), (96, 440), (62, 492), (2, 522), (34, 470)]):
        p.shape_fill(collar, '#000000', 0.5, 5)
        p.shape_fill(collar, p.linear('#efe4c9', '#8a7c62', (160, 430), (320, 470)))
        p.stroke([collar[1], collar[2], collar[3]], 1, 1, '#4a3d2a', 0.6, 0.6)
    p.stroke([(240, 522), (240, 620)], 1.6, 1.6, '#4a3d2a', 0.7, 0.8)
    for y in (544, 584):
        p.emboss(p.mask(ellipse(240, y, 5, 5)), '#e8dcc0', 0.8, 1.2, 0.4, 0.8)
    for side in (-1, 1):
        brace = [(CENTER + side * 122, 440), (CENTER + side * 108, 520), (CENTER + side * 100, 622)]
        p.shape_fill(ribbon(smooth(brace), 27, 27), '#000000', 0.5, 5, area)
        p.shape_fill(ribbon(smooth(brace), 25, 25), p.linear('#8a4a22', '#3a1c0c', (110, 450), (370, 560)), 1, 0.5, area)
        for offset in (-9, 9):
            p.stroke([(x + offset, y) for x, y in brace], 1, 1, '#d8a468', 0.6, 0.4, area)


def zdenek():
    portrait = Portrait(29, '#f2c39c', '#96583c', jaw=84, chin=402, cheek=93, hollow=0.08)
    p = portrait.painter
    portrait.backdrop('#6a3820', '#140906', (110, 330), 430)
    forge(p)
    work_shirt(portrait)
    portrait.ears()
    portrait.head()
    for side in (-1, 1):
        p.shape_fill(ellipse(CENTER + side * 60, 304, 24, 17), '#e0705a', 0.34, 9, portrait.face)
        p.stroke([(CENTER + side * 86, 318), (CENTER + side * 74, 352), (CENTER + side * 46, 384)], 2, 2, portrait.shadow, 0.3, 4, portrait.face, 7)
        for _ in range(34):
            x, y = CENTER + side * p.random.normal(46, 14), p.random.normal(296, 8)
            p.shape_fill(ellipse(x, y, 1.5, 1.3), '#9a5630', p.random.uniform(0.3, 0.75), 0.4, portrait.face)
    for _ in range(14):
        p.shape_fill(ellipse(p.random.normal(240, 9), p.random.normal(292, 8), 1.4, 1.2), '#9a5630', 0.5, 0.4, portrait.face)
    p.stroke([(233, 386), (240, 382), (247, 386)], 1, 1, portrait.shadow, 0.5, 1.6, portrait.face, 3)
    portrait.eyes('#4d7fa8', squint=1.08)
    portrait.mouth('#b4604e', 32, -3)
    ginger = ['#8a4a1c', '#b56a2c', '#6a3412', '#d68c44']
    portrait.brows(ginger, 9, 1, -2, 4)
    scar = [(296, 216), (303, 232), (306, 250)]
    p.stroke(scar, 0.8, 0.8, '#ffdcc2', 0.75, 0.5, portrait.face, 2.2)
    hair = smooth([(146, 246), (136, 196), (148, 140), (182, 104), (214, 98), (246, 84), (286, 96), (320, 118), (342, 164), (341, 214), (334, 248),
                   (328, 208), (314, 184), (296, 196), (276, 168), (254, 188), (232, 164), (210, 190), (188, 168), (166, 200), (154, 216)], True)
    p.shape_fill(hair, '#000000', 0.5, 6)
    area = p.mask(hair, blur=0.8)
    p.paint(area, p.linear('#a75f26', '#43200c', (170, 110), (330, 200)))
    p.strands([(176, 158), (206, 132), (244, 124), (282, 132), (312, 160)], [(142, 152), (174, 102), (240, 80), (306, 104), (346, 160)], 900, ginger, 2, 6, 4, 0.85)
    p.strands([(176, 150), (190, 136), (196, 150)], [(138, 190), (148, 226), (160, 206)], 420, ginger, 2, 6, 4, 0.85)
    p.strands([(300, 138), (312, 150), (306, 160)], [(346, 186), (338, 228), (324, 208)], 420, ginger, 2, 6, 4, 0.85)
    for center, tip in zip((188, 206, 226, 246, 266, 286, 302), ((164, 200), (190, 196), (218, 182), (242, 196), (272, 182), (296, 198), (318, 204))):
        p.strands([(center - 16, 130), (center, 112), (center + 16, 130)], [(tip[0] - 7, tip[1] - 9), tip, (tip[0] + 7, tip[1] - 9)], 210, ginger, 2, 9, 4, 0.85)
    p.stroke([(176, 120), (206, 108), (244, 104)], 3, 3, '#ffc884', 0.4, 6, area, 14)
    portrait.finish('zdenek')


def holmwood():
    portrait = Portrait(37, '#f0c9a8', '#8f5a42', jaw=62, chin=398, cheek=72, hollow=0.24)
    p = portrait.painter
    portrait.backdrop('#2f5a48', '#08120e', (150, 190), 420)
    for row, y in enumerate(range(20, 600, 74)):
        for x in range(0 if row % 2 else 40, 500, 80):
            for angle in (0, 90, 180, 270):
                p.shape_fill(transform(ellipse(0, -15, 6, 15), x, y, 1, angle), '#7fae8c', 0.16, 1)
            p.shape_fill(ellipse(x, y, 5, 5), '#d4b568', 0.28, 1)
    for x in (44, 70, 432):
        p.shape_fill(ellipse(x, 232, 42, 58), '#ffbd5a', 0.5, 22, mode='screen')
        p.shape_fill([(x - 6, 250), (x + 6, 250), (x + 6, 330), (x - 6, 330)], '#efe2bd', 0.85, 0.8)
        p.shape_fill(smooth([(x, 214), (x + 6, 238), (x, 250), (x - 6, 238)], True), '#fff3b8', 1, 1)
    portrait.torso('#2b2b30', '#070708')
    portrait.neck()
    portrait.shirt_and_lapels('#3a3a42', '#0b0b0d', '#d9d2c0')
    fur = {-1: ['#4a3220', '#6f4e33', '#2a1a10', '#8c6846'], 1: ['#4a3220', '#2a1a10', '#57402b']}
    for side, roll in both_sides([(46, 416), (96, 432), (120, 480), (92, 560), (64, 620), (34, 620), (50, 520)]):
        p.shape_fill(smooth(roll, True), '#000000', 0.6, 8)
        p.shape_fill(smooth(roll, True), '#3b2718' if side < 0 else '#1f130b', 1, 2)
        p.strands([(CENTER + side * 48, 420), (CENTER + side * 58, 510), (CENTER + side * 42, 610)],
                  [(CENTER + side * 112, 440), (CENTER + side * 118, 510), (CENTER + side * 84, 618)], 1100, fur[side], 1.6, 7, 8)
    portrait.wing_collar()
    cravat = smooth([(214, 438), (240, 430), (266, 438), (272, 480), (256, 540), (240, 556), (224, 540), (208, 480)], True)
    p.shape_fill(cravat, '#000000', 0.5, 5)
    area = p.mask(cravat)
    p.paint(area, p.linear('#f7f1e4', '#8f8a7f', (212, 450), (272, 510)))
    for offset in (-16, -6, 5, 15):
        p.stroke([(240 + offset * 0.5, 444), (240 + offset, 490), (240 + offset * 0.5, 545)], 1, 1, '#5a554c', 0.5, 1.6, area, 3)
    p.emboss(p.mask(ellipse(240, 470, 7, 7)), p.radial('#b9f0ff', '#1c4f8a', (238, 468), 9), 1, 1.5)
    portrait.ears()
    blond = {-1: ['#b98a45', '#dcb46c', '#8a6230', '#f0d294'], 1: ['#b98a45', '#8a6230', '#7a5526']}
    for side in (-1, 1):
        p.strands([(CENTER + side * 74, 190), (CENTER + side * 76, 224), (CENTER + side * 72, 250)],
                  [(CENTER + side * 83, 224), (CENTER + side * 82, 250), (CENTER + side * 74, 276)], 300, blond[side], 1.7, 3, 3)
    portrait.head()
    for side in (-1, 1):
        p.strands([(CENTER + side * 71, 190), (CENTER + side * 70, 230), (CENTER + side * 69, 262)],
                  [(CENTER + side * 60, 222), (CENTER + side * 64, 262), (CENTER + side * 65, 300)], 260, blond[side], 1.5, 2, 2, 0.8, portrait.face)
    portrait.eyes('#4c8a5f')
    portrait.mouth('#a5554a', 26, -1)
    portrait.brows(['#9a7038', '#c79a55', '#7a5526'], 7, 1, -1, 6)
    portrait.moustache(blond[-1], 60, 12, 17, 12)
    p.shape_fill(ellipse(240, 172, 84, 26), '#000000', 0.75, 9, portrait.face)
    crown = [(174, 158), (166, 90), (160, 22), (200, 15), (240, 13), (280, 15), (320, 22), (314, 90), (306, 158)]
    p.shape_fill(crown, '#000000', 0.5, 8)
    area = p.mask(crown)
    p.paint(area, p.linear('#3d3d47', '#050506', (166, 80), (318, 90)))
    p.stroke([(188, 22), (194, 90), (198, 150)], 14, 12, '#c6cce0', 0.5, 6, area)
    p.stroke([(296, 22), (291, 90), (287, 150)], 5, 5, '#8b93ac', 0.4, 4, area)
    p.shape_fill([(160, 118), (320, 118), (320, 160), (160, 160)], '#60202a', 0.9, 0.4, area)
    p.shape_fill([(160, 118), (205, 118), (205, 160), (160, 160)], '#c25a66', 0.25, 10, area)
    p.shape_fill(ellipse(240, 21, 79, 7), '#24242b', 0.95, 0.6)
    brim = smooth([(120, 148), (150, 158), (240, 164), (330, 158), (360, 148), (352, 170), (300, 184), (240, 187), (180, 184), (128, 170)], True)
    p.shape_fill(brim, '#000000', 0.5, 7)
    area = p.mask(brim)
    p.paint(area, p.linear('#4b4b56', '#08080a', (130, 150), (350, 180)))
    p.stroke([(126, 166), (180, 181), (240, 184), (300, 181)], 1, 0.5, '#d4d9ea', 0.6, 0.7, area, 2.4)
    monocle = (p.mask(ellipse(275, 258, 23, 23)) - p.mask(ellipse(275, 258, 20.6, 20.6))).clip(0, 1)
    p.shape_fill(ellipse(275, 258, 21, 21), '#d8eef5', 0.14)
    p.shape_fill([(263, 248), (271, 241), (267, 268), (259, 264)], '#ffffff', 0.3, 1.6)
    p.paint(monocle, p.linear('#fff0bd', '#8a6224', (256, 240), (296, 278)))
    p.stroke([(297, 264), (314, 330), (300, 420), (292, 470)], 1.3, 1.3, '#e2bf74', 0.9)
    portrait.finish('holmwood')


def blood_moon_castle(p):
    p.shape_fill(ellipse(240, 190, 190, 190), '#ff4a2c', 0.5, 34, mode='screen')
    moon = p.mask(ellipse(240, 190, 172, 172), blur=0.8)
    p.paint(moon, p.radial('#f6a65c', '#a3261b', (200, 140), 250))
    for x, y, radius in ((130, 120, 22), (350, 110, 30), (110, 210, 16), (372, 220, 22), (160, 62, 13), (330, 60, 12)):
        p.shape_fill(ellipse(x, y, radius, radius * 0.9), '#7d1a14', 0.35, 4, moon)
    castle = [(0, 420), (0, 330), (22, 330), (22, 270), (30, 240), (38, 270), (38, 320), (58, 320), (58, 232), (70, 190), (82, 232), (82, 330), (112, 340), (130, 420)]
    p.shape_fill(castle, '#12040a', 1, 0.7)
    p.shape_fill([(480 - x * 0.9, y + 22) for x, y in castle], '#12040a', 1, 0.7)
    for x, y in ((70, 246), (70, 276), (30, 290), (418, 270)):
        p.shape_fill(ellipse(x, y, 2.4, 5), '#ffb347', 0.95, 0.6)
    for x, y, size, angle in ((84, 92, 0.55, -14), (396, 66, 0.7, 12), (424, 168, 0.42, 20), (150, 40, 0.34, 8)):
        p.shape_fill(bat_shape(x, y, size, angle), '#140308', 1, 0.5)


def cape(p):
    for side, wing in both_sides([(60, 500), (92, 400), (112, 300), (150, 236), (178, 330), (206, 440), (250, 560), (200, 620), (0, 620)]):
        p.shape_fill(smooth(wing, True), '#000000', 0.7, 10)
        p.shape_fill(smooth(wing, True), '#0b080d')
        lining = [(46, 520), (84, 410), (110, 316), (144, 256), (150, 340), (140, 440), (90, 560), (30, 620)]
        area = p.mask(smooth([(CENTER + side * dx, y) for dx, y in lining], True))
        p.paint(area, p.linear('#c01824', '#3a0409', (CENTER + side * 140, 260), (CENTER + side * 40, 560)))
        for fold in range(5):
            top, middle, bottom = 140 - fold * 5, 118 - fold * 9, 64 - fold * 6
            p.stroke([(CENTER + side * top, 270 + fold * 22), (CENTER + side * middle, 400), (CENTER + side * bottom, 560)], 2, 5, '#1a0104', 0.5, 4, area)
            p.stroke([(CENTER + side * (top - 6), 274 + fold * 22), (CENTER + side * (middle - 7), 400), (CENTER + side * (bottom - 6), 560)], 1, 2, '#ff6a62', 0.3, 2, area)


def fangs(portrait):
    p = portrait.painter
    p.shape_fill(ellipse(240, 352, 36, 20), portrait.shadow, 0.35, 8, portrait.face)
    p.shape_fill(smooth([(206, 344), (226, 341), (240, 344), (254, 341), (274, 344), (262, 362), (240, 369), (218, 362)], True), '#6e1220', 1, 0.8)
    inside = p.mask(smooth([(212, 347), (228, 345), (240, 347), (252, 345), (268, 347), (257, 358), (240, 363), (223, 358)], True))
    p.paint(inside, '#170205')
    for tooth in range(-3, 4):
        x = 240 + tooth * 6
        p.shape_fill([(x - 2.6, 342), (x + 2.6, 342), (x + 2.2, 351), (x - 2.2, 351)], '#e6e1d2', 1, 0.4, inside)
    for side in (-1, 1):
        x = CENTER + side * 19
        p.shape_fill([(x - 4.2, 345), (x + 4.2, 345), (x + side * 0.6, 369)], '#000000', 0.5, 1.4)
        p.shape_fill([(x - 3.9, 345), (x + 3.9, 345), (x + side * 0.5, 367)], '#fbf7ea', 1, 0.3)
    p.stroke([(260, 360), (262, 376), (260, 392)], 2.4, 2.8, '#a30d17', 0.95, 0.4)
    p.shape_fill(ellipse(260, 393, 2.4, 3.4), '#c41420', 1, 0.3)


def vampire():
    portrait = Portrait(66, '#dfe3dc', '#4d5a67', jaw=50, chin=406, cheek=70, hollow=0.62, shadow='#1b1a2c')
    p = portrait.painter
    portrait.backdrop('#5c0f16', '#0a0307', (240, 190), 400)
    blood_moon_castle(p)
    cape(p)
    chest = smooth(mirror([(240, 436), (286, 444), (330, 480), (350, 620), (240, 620)], CENTER), True)
    p.shape_fill(chest, p.linear('#26202c', '#060408', (160, 460), (330, 600)))
    portrait.neck()
    p.shape_fill([(204, 440), (276, 440), (262, 620), (218, 620)], p.linear('#ece9e2', '#70707c', (205, 450), (280, 480)))
    for _, lapel in both_sides([(46, 432), (80, 470), (16, 622), (4, 622), (26, 500)]):
        p.shape_fill(lapel, '#0d090f', 1, 0.6)
    portrait.wing_collar('#f4f2ec', '#777782')
    p.emboss(p.mask([(240, 446), (210, 432), (208, 462), (240, 452), (272, 462), (270, 432)]), '#17121b', 0.8, 3, 0.4)
    p.stroke([(190, 452), (214, 500), (240, 516), (266, 500), (290, 452)], 5, 5, '#8d1119', 1, 0.5)
    p.emboss(p.mask(ellipse(240, 536, 22, 25)), p.linear('#ffe3a0', '#8a5f22', (222, 515), (258, 560)), 1, 2)
    p.emboss(p.mask(ellipse(240, 536, 14, 17)), p.radial('#ff5a50', '#5a0007', (235, 528), 20), 1, 3, 0)
    portrait.ears(pointed=True)
    portrait.head()
    p.shape_fill([(262, 120), (330, 120), (330, 410), (250, 410), (268, 330)], '#10142a', 0.35, 12, portrait.face)
    p.stroke([(306, 190), (310, 250), (300, 320)], 2, 2, '#ff5040', 0.5, 4, portrait.face, 9)
    portrait.wrinkles(0.3)
    for side in (-1, 1):
        p.shape_fill(ellipse(CENTER + side * 34, 260, 24, 15), '#4a1023', 0.5, 6, portrait.face)
    portrait.eyes('#d40f12', '#ff2a1a', 0.95, '#12040a')
    black = ['#0a080d', '#1d1922', '#050407', '#332d3b']
    portrait.brows(black, 8, 9, 1, 8)
    fangs(portrait)
    hair = smooth([(168, 262), (157, 214), (160, 150), (190, 106), (240, 92), (290, 106), (320, 150), (323, 214), (312, 262),
                   (311, 214), (302, 180), (284, 158), (262, 166), (240, 200), (218, 166), (196, 158), (178, 180), (169, 214)], True)
    p.shape_fill(hair, '#000000', 0.5, 5)
    area = p.mask(hair, blur=0.6)
    p.paint(area, p.linear('#2b2633', '#050407', (170, 120), (320, 190)))
    for side in (-1, 1):
        p.strands([(CENTER, 198), (CENTER + side * 22, 166), (CENTER + side * 44, 158), (CENTER + side * 66, 190), (CENTER + side * 71, 256)],
                  [(CENTER, 92), (CENTER + side * 34, 96), (CENTER + side * 66, 122), (CENTER + side * 82, 170), (CENTER + side * 80, 244)],
                  700, black + (['#5d566b'] if side < 0 else []), 1.6, 5, 3, 0.85, area)
    p.stroke([(206, 110), (196, 130), (190, 156)], 3, 2, '#8f96b5', 0.45, 5, area, 10)
    portrait.finish('vampire', '#d8414a', '#4b070c')


if __name__ == '__main__':
    for draw_portrait in (van_helsing, zdenek, holmwood, vampire):
        draw_portrait()
