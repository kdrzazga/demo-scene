import cv2
import numpy as np


def rgb(hex_color):
    return np.array([int(hex_color[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def smooth(points, closed=False, steps=14):
    points = np.array(points, float)
    if closed:
        padded = np.vstack([points[-1], points, points[0], points[1]])
    else:
        padded = np.vstack([2 * points[0] - points[1], points, 2 * points[-1] - points[-2]])
    ts = np.linspace(0, 1, steps, endpoint=False)[:, None]
    curve = []
    for before, start, end, after in zip(padded, padded[1:], padded[2:], padded[3:]):
        curve.append(0.5 * (2 * start + (end - before) * ts
                            + (2 * before - 5 * start + 4 * end - after) * ts ** 2
                            + (3 * start - before - 3 * end + after) * ts ** 3))
    if not closed:
        curve.append(points[-1:])
    return np.vstack(curve)


def mirror(points, center_x):
    points = [tuple(p) for p in points]
    return points + [(2 * center_x - x, y) for x, y in reversed(points) if x != center_x]


def ellipse(x, y, rx, ry, angle=0, count=60):
    t = np.linspace(0, 2 * np.pi, count, endpoint=False)
    px, py = rx * np.cos(t), ry * np.sin(t)
    c, s = np.cos(np.radians(angle)), np.sin(np.radians(angle))
    return np.stack([x + px * c - py * s, y + px * s + py * c], 1)


def ribbon(points, start_width, end_width, middle_width=None):
    points = np.array(points, float)
    direction = np.gradient(points, axis=0)
    direction /= np.linalg.norm(direction, axis=1, keepdims=True) + 1e-9
    normal = np.stack([-direction[:, 1], direction[:, 0]], 1)
    t = np.linspace(0, 1, len(points))
    if middle_width is None:
        widths = start_width + (end_width - start_width) * t
    else:
        widths = np.interp(t, [0, 0.5, 1], [start_width, middle_width, end_width])
    half = widths[:, None] / 2
    return np.vstack([points + normal * half, (points - normal * half)[::-1]])


def transform(points, x=0, y=0, scale=1, angle=0, flip=False):
    points = np.array(points, float) * ([-scale, scale] if flip else [scale, scale])
    c, s = np.cos(np.radians(angle)), np.sin(np.radians(angle))
    return points @ np.array([[c, s], [-s, c]]) + [x, y]


class Painter:
    def __init__(self, width, height, scale, seed=7):
        self.width, self.height, self.scale = width, height, scale
        self.shape = (height * scale, width * scale)
        self.image = np.zeros((*self.shape, 3), np.float32)
        self.random = np.random.default_rng(seed)
        ys, xs = np.mgrid[0:self.shape[0], 0:self.shape[1]].astype(np.float32)
        self.xs, self.ys = xs / scale, ys / scale

    def mask(self, *polygons, blur=0):
        area = np.zeros(self.shape, np.uint8)
        for polygon in polygons:
            fixed = np.round(np.array(polygon) * self.scale * 16).astype(np.int32)
            cv2.fillPoly(area, [fixed], 255, cv2.LINE_AA, shift=4)
        return self.soften(area.astype(np.float32) / 255, blur)

    def soften(self, area, blur):
        if not blur:
            return area
        sigma = blur * self.scale
        shrink = max(1, int(sigma / 6))
        if shrink == 1:
            return cv2.GaussianBlur(area, (0, 0), sigma)
        small = cv2.resize(area, None, fx=1 / shrink, fy=1 / shrink, interpolation=cv2.INTER_AREA)
        small = cv2.GaussianBlur(small, (0, 0), sigma / shrink)
        return cv2.resize(small, (area.shape[1], area.shape[0]), interpolation=cv2.INTER_CUBIC).clip(0, 1)

    def linear(self, first, second, start, end):
        axis = np.array(end, float) - start
        t = ((self.xs - start[0]) * axis[0] + (self.ys - start[1]) * axis[1]) / (axis @ axis)
        return self.blend_colors(first, second, t)

    def radial(self, first, second, center, radius):
        return self.blend_colors(first, second, np.hypot(self.xs - center[0], self.ys - center[1]) / radius)

    def blend_colors(self, first, second, t):
        t = t.clip(0, 1)[..., None].astype(np.float32)
        return rgb(first) * (1 - t) + rgb(second) * t

    def paint(self, area, color, opacity=1.0, clip=None, mode='normal'):
        color = rgb(color) if isinstance(color, str) else color
        strength = area * opacity if clip is None else area * clip * opacity
        if mode == 'screen':
            color = 1 - (1 - self.image) * (1 - color)
        self.image += (color - self.image) * strength[..., None]

    def shape_fill(self, polygon, color, opacity=1.0, blur=0, clip=None, mode='normal'):
        self.paint(self.mask(polygon, blur=blur), color, opacity, clip, mode)

    def stroke(self, points, start_width, end_width, color, opacity=1.0, blur=0, clip=None, middle_width=None, mode='normal'):
        self.shape_fill(ribbon(smooth(points), start_width, end_width, middle_width), color, opacity, blur, clip, mode)

    def strands(self, root, tip, count, colors, width=1.2, bend=4, jitter=3, opacity=0.8, clip=None):
        root, tip = smooth(root), smooth(tip)
        for _ in range(count):
            position = self.random.random()
            start = self.along(root, position) + self.random.normal(0, jitter * 0.4, 2)
            end = self.along(tip, np.clip(position + self.random.normal(0, 0.03), 0, 1)) + self.random.normal(0, jitter, 2)
            middle = (start + end) / 2 + self.random.normal(0, bend, 2)
            t = np.linspace(0, 1, 9)[:, None]
            curve = (1 - t) ** 2 * start + 2 * t * (1 - t) * middle + t ** 2 * end
            color = rgb(colors[self.random.integers(len(colors))])
            polygon = ribbon(curve, width * 0.7, width * 0.15, width)
            self.paint_small(polygon, color, opacity * self.random.uniform(0.5, 1), clip)

    def along(self, curve, position):
        index = position * (len(curve) - 1)
        low = min(int(index), len(curve) - 2)
        return curve[low] + (curve[low + 1] - curve[low]) * (index - low)

    def paint_small(self, polygon, color, opacity, clip=None):
        points = np.array(polygon) * self.scale
        left, top = np.maximum(np.floor(points.min(0)).astype(int) - 2, 0)
        right, bottom = np.ceil(points.max(0)).astype(int) + 3
        right, bottom = min(right, self.shape[1]), min(bottom, self.shape[0])
        if right <= left or bottom <= top:
            return
        area = np.zeros((bottom - top, right - left), np.uint8)
        fixed = np.round((points - [left, top]) * 16).astype(np.int32)
        cv2.fillPoly(area, [fixed], 255, cv2.LINE_AA, shift=4)
        strength = area.astype(np.float32) / 255 * opacity
        if clip is not None:
            strength *= clip[top:bottom, left:right]
        region = self.image[top:bottom, left:right]
        region += (color - region) * strength[..., None]

    def emboss(self, area, color, depth=1.0, radius=3.0, shadow=0.6, outline=1.5):
        offset = 3 * self.scale
        self.paint(self.soften(np.roll(area, (offset, offset), (0, 1)), 3), '#000000', shadow)
        if outline:
            size = int(2 * outline * self.scale) + 1
            self.paint(cv2.dilate(area, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (size, size))), '#0b0807', 0.9)
        self.paint(area, color)
        height = self.soften(area, radius) * 0.7 + self.soften(area, radius * 0.4) * 0.3
        rows, columns = np.gradient(height)
        slope = (rows + columns) * self.scale * radius * depth * 1.3
        self.paint(area * slope.clip(0, 0.75), '#ffffff')
        self.paint(area * (-slope).clip(0, 0.75), '#000000')

    def grain(self, amount):
        noise = self.random.normal(0, 1, self.shape).astype(np.float32)
        noise = cv2.GaussianBlur(noise, (0, 0), self.scale * 0.6)
        self.image += (noise / noise.std() * amount)[..., None]

    def save(self, path, width, alpha=None):
        size = (width, round(self.height * width / self.width))
        picture = cv2.resize(self.image.clip(0, 1) * 255, size, interpolation=cv2.INTER_AREA)[..., ::-1]
        if alpha is not None:
            picture = np.dstack([picture, cv2.resize(alpha, size, interpolation=cv2.INTER_AREA) * 255])
        path.parent.mkdir(parents=True, exist_ok=True)
        cv2.imwrite(str(path), np.round(picture).astype(np.uint8))
