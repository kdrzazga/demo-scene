import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CROP = (36, 36, 1924, 1404)
WIDTH = 160
HORIZONTAL_STRETCH = 2

NORTH, AUSTRIA, TRANSYLVANIA, ROMANIA, BALKANS = range(5)
REGION_COLORS = {NORTH: 10, AUSTRIA: 7, TRANSYLVANIA: 2, ROMANIA: 5, BALKANS: 13}
WATER_COLOR = 14
MOUNTAIN_COLOR = 15

HUE_SATURATION_CENTERS = {NORTH: (22, 70), AUSTRIA: (27, 112), TRANSYLVANIA: (20, 112), ROMANIA: (34, 65)}

BALKANS_OUTLINE = [(0, 760), (130, 680), (360, 650), (400, 780), (540, 880), (580, 790), (700, 790), (750, 830),
                   (900, 930), (950, 1000), (1050, 1050), (1200, 1068), (1330, 1072), (1330, 1200), (1380, 1300),
                   (1430, 1440), (0, 1440)]

HALF_BAND = 2.0
DOMINANT_BAND = 6.0
MIN_REGION_AREA = 1500
EDGE_COLUMNS = 4
EDGE_ROWS = 8
PEAK_THRESHOLD = 0.33
TRIANGLE_ROWS = [(0, 0), (-1, 1), (-1, 1), (-2, 2), (-2, 2)]


def large_components(mask):
    count, components, stats, _ = cv2.connectedComponentsWithStats(mask.astype(np.uint8), connectivity=4)
    large = 1 + np.nonzero(stats[1:, cv2.CC_STAT_AREA] >= MIN_REGION_AREA)[0]
    return np.isin(components, large)


def fill_from_neighbours(labels):
    filled = labels.copy()
    kernel = np.ones((3, 3), np.uint8)
    while (filled < 0).any():
        for region in np.unique(filled[filled >= 0]):
            grown = cv2.dilate((filled == region).astype(np.uint8), kernel) > 0
            filled[grown & (filled < 0)] = region
    return filled


def fill_holes(mask):
    padded = np.pad(mask.astype(np.uint8) * 255, 1)
    outside = padded.copy()
    flood_mask = np.zeros((padded.shape[0] + 2, padded.shape[1] + 2), np.uint8)
    cv2.floodFill(outside, flood_mask, (0, 0), 255)
    holes = outside[1:-1, 1:-1] == 0
    return mask | holes


def region_labels(source):
    small = source.resize((490, 360), Image.LANCZOS).filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.BoxBlur(3))
    hsv = np.asarray(small.convert('HSV')).astype(float)
    hue, saturation = hsv[..., 0], hsv[..., 1]
    distances = np.stack([((hue - h) / 6) ** 2 + ((saturation - s) / 20) ** 2 for h, s in HUE_SATURATION_CENTERS.values()])
    labels = distances.argmin(0)
    inside = np.zeros(labels.shape, bool)
    inside[CROP[1] // 4:CROP[3] // 4, CROP[0] // 4:CROP[2] // 4] = True
    kept = np.full(labels.shape, -1)
    for region in HUE_SATURATION_CENTERS:
        kept[large_components((labels == region) & inside)] = region
    balkans = Image.new('L', (1960, 1440), 0)
    ImageDraw.Draw(balkans).polygon(BALKANS_OUTLINE, fill=255)
    balkans_small = np.asarray(balkans.resize((490, 360), Image.NEAREST)) > 0
    kept[balkans_small] = BALKANS
    kept = fill_from_neighbours(kept)
    full = Image.fromarray(kept.astype(np.uint8)).resize((1960, 1440), Image.NEAREST)
    return np.asarray(full.crop(CROP))


def water_mask(source):
    rgb = np.asarray(source.crop(CROP)).astype(int)
    red, green, blue = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    water = (green - red > 3) & (blue - red > -8)
    sea = cv2.morphologyEx(water.astype(np.uint8), cv2.MORPH_OPEN, np.ones((25, 25), np.uint8)) > 0
    return water | fill_holes(sea), fill_holes(sea)


def mountain_peaks(source, sea):
    rgb = np.asarray(source.crop(CROP)).astype(int)
    red, green, blue = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    brightness = (red + green + blue) / 3
    outline = ((brightness < 110) & (green <= red) & (red - blue > 15)).astype(np.float32)
    template = np.zeros((44, 56), np.float32)
    cv2.line(template, (2, 42), (28, 2), 1, 4)
    cv2.line(template, (28, 2), (54, 42), 1, 4)
    template -= template.mean()
    score = cv2.matchTemplate(outline, template, cv2.TM_CCORR) / (np.abs(template).sum() / 2)
    near_sea = cv2.dilate(sea.astype(np.uint8), np.ones((40, 40), np.uint8)) > 0
    peaks = []
    while True:
        y, x = np.unravel_index(score.argmax(), score.shape)
        if score[y, x] < PEAK_THRESHOLD:
            return peaks
        if not near_sea[y + 2, x + 28]:
            peaks.append((x + 28, y + 2))
        score[max(0, y - 22):y + 22, max(0, x - 24):x + 24] = -1


class MapPainter:
    def __init__(self, source_path, height):
        self.source = Image.open(source_path).convert('RGB')
        self.height = height

    def to_map(self, source_x, source_y):
        column = (source_x - CROP[0]) * WIDTH / (CROP[2] - CROP[0])
        row = (source_y - CROP[1]) * self.height / (CROP[3] - CROP[1])
        return column, row

    def block_fraction(self, mask):
        image = Image.fromarray((mask * 255).astype(np.uint8))
        return np.asarray(image.resize((WIDTH, self.height), Image.BOX)).astype(float) / 255

    def block_labels(self, labels):
        return np.asarray(Image.fromarray(labels.astype(np.uint8)).resize((WIDTH, self.height), Image.NEAREST)).astype(int)

    def dithered_regions(self, labels):
        colors = np.zeros(labels.shape, int)
        nearest_other_distance = np.full(labels.shape, np.inf)
        nearest_other_region = labels.copy()
        for region in REGION_COLORS:
            stretched = np.repeat((labels != region).astype(np.uint8), HORIZONTAL_STRETCH, axis=1)
            distance = cv2.distanceTransform(stretched, cv2.DIST_L2, 5)[:, ::HORIZONTAL_STRETCH]
            closer = (labels != region) & (distance < nearest_other_distance)
            nearest_other_distance[closer] = distance[closer]
            nearest_other_region[closer] = region
        rows, columns = np.indices(labels.shape)
        half_pattern = (rows + columns) % 2 == 0
        quarter_pattern = (rows % 2 == 0) & (columns % 2 == 0)
        use_other = np.where(nearest_other_distance <= HALF_BAND, half_pattern,
                             np.where(nearest_other_distance <= DOMINANT_BAND, quarter_pattern, False))
        chosen = np.where(use_other, nearest_other_region, labels)
        for region, color in REGION_COLORS.items():
            colors[chosen == region] = color
        return colors

    def draw_triangles(self, colors, peaks):
        for x, y in peaks:
            column, row = self.to_map(x + CROP[0], y + CROP[1])
            apex_column, apex_row = round(column), round(row)
            for offset, (left, right) in enumerate(TRIANGLE_ROWS):
                line = apex_row + offset
                if 0 <= line < self.height:
                    colors[line, max(0, apex_column + left):min(WIDTH, apex_column + right + 1)] = MOUNTAIN_COLOR

    def extend_sea_to_edges(self, colors):
        for row in range(self.height):
            if colors[row, EDGE_COLUMNS] == WATER_COLOR:
                colors[row, :EDGE_COLUMNS] = WATER_COLOR
            if colors[row, WIDTH - 1 - EDGE_COLUMNS] == WATER_COLOR:
                colors[row, WIDTH - EDGE_COLUMNS:] = WATER_COLOR
        for column in range(WIDTH):
            if colors[self.height - 1 - EDGE_ROWS, column] == WATER_COLOR:
                colors[self.height - EDGE_ROWS:, column] = WATER_COLOR

    def paint(self):
        labels = self.block_labels(region_labels(self.source))
        water, sea = water_mask(self.source)
        colors = self.dithered_regions(labels)
        self.draw_triangles(colors, mountain_peaks(self.source, sea))
        colors[self.block_fraction(water) > 0.35] = WATER_COLOR
        self.extend_sea_to_edges(colors)
        return colors
