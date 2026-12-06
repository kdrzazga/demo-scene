import math
import re
import shutil
import sys
from collections import Counter
from pathlib import Path

LOAD_ADDRESS_SIZE = 2
BITMAP_OFFSET = LOAD_ADDRESS_SIZE
SCREEN_OFFSET = LOAD_ADDRESS_SIZE + 8000
COLOR_RAM_OFFSET = LOAD_ADDRESS_SIZE + 9000
BACKGROUND_OFFSET = LOAD_ADDRESS_SIZE + 10000

BLACK, WHITE, YELLOW, ORANGE, BROWN, DARK_GREY, GREY, LIGHT_GREY = 0, 1, 7, 8, 9, 11, 12, 15

HAIR_AREAS = [
    [(55, 132), (45, 111), (49, 59), (72, 3), (97, 29), (78, 36), (59, 68)],
    [(49, 59), (72, 3), (72, 0), (30, 0), (30, 59)],
    [(72, 3), (97, 29), (110, 29), (110, 0), (72, 0)],
]

FOREHEAD_TOP_ROW = 29
CHIN_AREAS = [
    ((59, 64), (102, 129)),
    ((93, 102), (92, 122)),
]
FOREHEAD_LEFT_COLUMN = 40
FOREHEAD_RIGHT_COLUMN = 105
GLASSES_TOP_ROW_BY_COLUMNS = [
    (40, 58, 67),
    (59, 66, 72),
    (67, 69, 71),
    (70, 75, 70),
    (76, 78, 71),
    (79, 80, 72),
    (81, 88, 73),
    (89, 90, 72),
    (91, 91, 70),
    (92, 92, 69),
    (93, 105, 67),
]

LEFT_LENS_COLUMNS_BY_ROW = {
    73: (66, 77), 74: (65, 77), 75: (65, 78), 76: (65, 79), 77: (65, 79),
    78: (65, 79), 79: (64, 80), 80: (65, 80), 81: (64, 80), 82: (65, 80),
    83: (65, 80), 84: (65, 79), 85: (65, 79), 86: (65, 79), 87: (66, 79),
    88: (66, 78), 89: (66, 78), 90: (66, 77), 91: (66, 77), 92: (67, 76),
    93: (67, 76), 94: (68, 75), 95: (68, 74),
}
RIGHT_LENS_COLUMNS_BY_ROW = {
    70: (94, 100), 71: (93, 100), 72: (96, 101), 73: (96, 101), 74: (95, 101),
    75: (94, 100), 76: (95, 101), 77: (91, 101), 78: (89, 101), 79: (89, 101),
    80: (89, 101), 81: (89, 101), 82: (89, 101), 83: (89, 101), 84: (89, 101),
    85: (89, 100), 86: (89, 100), 87: (90, 100), 88: (90, 98), 89: (90, 97),
    90: (91, 96), 91: (92, 95),
}

JAWLINE_POINTS = [
    (64, 135), (66, 141), (69, 145), (72, 150), (75, 154), (78, 157), (82, 158),
    (86, 156), (89, 152), (91, 147), (93, 142), (95, 136), (96, 127),
]
JAWLINE_FIRST_ROW = 127
JAWLINE_LAST_ROW = 160
JAWLINE_OLD_LINE_REACH = 3
PIXEL_TOUCH_UPS = [
    ((58, 58), (94, 96), YELLOW),
    ((72, 72), (106, 108), YELLOW),
    ((73, 73), (106, 107), YELLOW),
    ((74, 74), (104, 106), YELLOW),
    ((71, 71), (110, 110), YELLOW),
    ((70, 70), (111, 111), YELLOW),
    ((93, 93), (116, 121), YELLOW),
    ((93, 93), (108, 118), YELLOW),
    ((94, 94), (113, 128), YELLOW),
    ((70, 70), (116, 124), YELLOW),
    ((78, 79), (129, 129), WHITE),
    ((79, 79), (130, 130), WHITE),
    ((84, 84), (128, 129), WHITE),
    ((95, 95), (128, 128), WHITE),
    ((88, 88), (121, 126), WHITE),
    ((89, 89), (121, 123), WHITE),
    ((90, 90), (121, 121), WHITE),
    ((75, 75), (124, 124), WHITE),
    ((74, 86), (122, 122), WHITE),
    ((86, 86), (78, 104), YELLOW),
    ((80, 80), (90, 102), YELLOW),
    ((81, 81), (86, 101), YELLOW),
    ((79, 79), (91, 102), YELLOW),
    ((78, 78), (93, 98), YELLOW),
    ((93, 93), (151, 151), YELLOW),
    ((94, 94), (152, 152), YELLOW),
    ((95, 95), (122, 128), YELLOW),
    ((100, 100), (98, 98), YELLOW),
    ((64, 64), (130, 131), YELLOW),
    ((98, 98), (92, 92), YELLOW),
    ((79, 79), (81, 81), YELLOW),
    ((78, 87), (128, 128), WHITE),
    ((74, 83), (123, 123), WHITE),
    ((85, 91), (121, 121), WHITE),
    ((87, 87), (126, 127), WHITE),
    ((94, 94), (112, 112), YELLOW),
    ((93, 93), (107, 107), YELLOW),
    ((92, 92), (103, 103), YELLOW),
    ((91, 91), (101, 101), YELLOW),
    ((99, 101), (91, 91), YELLOW),
    ((91, 91), (88, 88), YELLOW),
    ((93, 93), (83, 83), YELLOW),
    ((85, 85), (79, 79), YELLOW),
    ((82, 86), (73, 73), YELLOW),
    ((93, 93), (81, 82), YELLOW),
    ((92, 92), (83, 83), YELLOW),
    ((91, 91), (82, 82), YELLOW),
    ((91, 91), (84, 84), YELLOW),
    ((91, 91), (86, 86), YELLOW),
    ((100, 100), (71, 71), YELLOW),
    ((101, 101), (73, 84), YELLOW),
]
LEFT_SHOULDER_COLUMNS = (0, 59)
LEFT_SHOULDER_ROWS = (135, 199)
HEAD_OUTLINE_SMOOTHING_ROWS = 2
TORSO_OUTLINE_SMOOTHING_ROWS = 4
TORSO_TOP_ROW = 124
GRADIENT_WHITE_UNTIL_ROW = 16
GRADIENT_MAX_FIGURE_PIXELS_LOST = 5
FIGURE_BLACK_MARGIN = 8
GREY_DITHERED_INTO_YELLOW_AND_LIGHT_GREY_CELLS = {(22, 11)}
NOSE_CURVE_COLUMNS = (76, 92)
NOSE_CURVE_ROWS = (96, 111)
YELLOW_AND_LIGHT_GREY_MESH_AREAS = [
    ((87, 91), (80, 90)),
]
GRADIENT_BLACK_FROM_ROW = 190
BAYER_THRESHOLDS = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]
UNDER_CHIN_SHADING = [
    (64, [DARK_GREY] * 7 + [LIGHT_GREY] * 3),
    (90, [DARK_GREY] * 4 + [LIGHT_GREY] * 2),
]

C64_PALETTE_RGB = [
    (0, 0, 0), (255, 255, 255), (104, 55, 43), (112, 164, 178),
    (111, 61, 134), (88, 141, 67), (53, 40, 121), (184, 199, 111),
    (111, 79, 37), (67, 57, 0), (154, 103, 89), (68, 68, 68),
    (108, 108, 108), (154, 210, 132), (108, 94, 181), (149, 149, 149),
]


def color_distance(first, second):
    return sum((a - b) ** 2 for a, b in zip(C64_PALETTE_RGB[first], C64_PALETTE_RGB[second]))


def inside_polygon(x, y, polygon):
    inside = False
    for index, (x1, y1) in enumerate(polygon):
        x2, y2 = polygon[(index + 1) % len(polygon)]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            inside = not inside
    return inside


class KoalaImage:
    def __init__(self, path):
        with open(path, 'rb') as file:
            self.data = bytearray(file.read())
        self.background = self.data[BACKGROUND_OFFSET] & 15

    def cell_colors(self, cell_index):
        screen_byte = self.data[SCREEN_OFFSET + cell_index]
        return {
            1: screen_byte >> 4,
            2: screen_byte & 15,
            3: self.data[COLOR_RAM_OFFSET + cell_index] & 15,
        }

    def pixel_color(self, x, y):
        cell_x, cell_y = x // 4, y // 8
        bitmap_byte = self.data[BITMAP_OFFSET + cell_y * 320 + cell_x * 8 + (y & 7)]
        bit_pair = (bitmap_byte >> (6 - 2 * (x & 3))) & 3
        if bit_pair == 0:
            return self.background
        return self.cell_colors(cell_y * 40 + cell_x)[bit_pair]

    def cell_pixels(self, cell_x, cell_y):
        return [[self.pixel_color(cell_x * 4 + column, cell_y * 8 + row) for column in range(4)] for row in range(8)]

    def write_cell(self, cell_x, cell_y, pixels, slot_colors):
        cell_index = cell_y * 40 + cell_x
        self.data[SCREEN_OFFSET + cell_index] = (slot_colors[1] << 4) | slot_colors[2]
        self.data[COLOR_RAM_OFFSET + cell_index] = (self.data[COLOR_RAM_OFFSET + cell_index] & 0xF0) | slot_colors[3]
        bit_pair_of_color = {self.background: 0}
        bit_pair_of_color.update({color: slot for slot, color in slot_colors.items()})
        for row in range(8):
            bitmap_byte = 0
            for column in range(4):
                bitmap_byte = (bitmap_byte << 2) | bit_pair_of_color[pixels[row][column]]
            self.data[BITMAP_OFFSET + cell_y * 320 + cell_x * 8 + row] = bitmap_byte

    def save(self, path):
        with open(path, 'wb') as file:
            file.write(self.data)


def is_dither_black(image, x, y):
    neighbours = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
    black_neighbours = sum(
        1 for nx, ny in neighbours
        if not (0 <= nx < 160 and 0 <= ny < 200) or image.pixel_color(nx, ny) == BLACK
    )
    return black_neighbours < 2


def glasses_top_row(x):
    for first_column, last_column, top_row in GLASSES_TOP_ROW_BY_COLUMNS:
        if first_column <= x <= last_column:
            return top_row
    return FOREHEAD_TOP_ROW


def inside_forehead(x, y):
    return FOREHEAD_LEFT_COLUMN <= x <= FOREHEAD_RIGHT_COLUMN and FOREHEAD_TOP_ROW <= y < glasses_top_row(x)


def inside_chin(x, y):
    return any(
        first_x <= x <= last_x and first_y <= y <= last_y
        for (first_x, last_x), (first_y, last_y) in CHIN_AREAS
    )


def is_square_dither_spot(x, y):
    return x % 2 == 0 and y % 2 == 0


def inside_left_shoulder(x, y):
    return LEFT_SHOULDER_COLUMNS[0] <= x <= LEFT_SHOULDER_COLUMNS[1] and LEFT_SHOULDER_ROWS[0] <= y <= LEFT_SHOULDER_ROWS[1]


def inside_lens(x, y):
    for columns_by_row in (LEFT_LENS_COLUMNS_BY_ROW, RIGHT_LENS_COLUMNS_BY_ROW):
        first_column, last_column = columns_by_row.get(y, (1, 0))
        if first_column <= x <= last_column:
            return True
    return False


def is_in_light_grey_area(image, x, y):
    neighbours = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
    return sum(1 for nx, ny in neighbours if image.pixel_color(nx, ny) == LIGHT_GREY) >= 2


def is_sparse_dither_spot(x, y):
    return y % 2 == 0 and (x + y) % 4 == 0


def inside_mesh_area(x, y):
    return any(
        first_x <= x <= last_x and first_y <= y <= last_y
        for (first_x, last_x), (first_y, last_y) in YELLOW_AND_LIGHT_GREY_MESH_AREAS
    )


def inside_nose_curve(x, y):
    return NOSE_CURVE_COLUMNS[0] <= x <= NOSE_CURVE_COLUMNS[1] and NOSE_CURVE_ROWS[0] <= y <= NOSE_CURVE_ROWS[1]


def recolored(image, x, y, color, with_lens_dither):
    if color in (GREY, LIGHT_GREY) and inside_nose_curve(x, y) and (x + y) % 2 == 0:
        return YELLOW
    if (
        color == GREY and (x // 4, y // 8) in GREY_DITHERED_INTO_YELLOW_AND_LIGHT_GREY_CELLS
        or color in (GREY, LIGHT_GREY) and inside_mesh_area(x, y)
    ):
        return YELLOW if (x + y) % 2 == 0 else LIGHT_GREY
    if inside_lens(x, y) and color in (GREY, LIGHT_GREY):
        return YELLOW if with_lens_dither and is_square_dither_spot(x, y) else LIGHT_GREY
    if with_lens_dither and color == LIGHT_GREY and inside_lens(x, y) and is_in_light_grey_area(image, x, y) and is_sparse_dither_spot(x, y):
        return YELLOW
    if inside_left_shoulder(x, y) and color in (GREY, LIGHT_GREY):
        return DARK_GREY
    if inside_chin(x, y) and color in (GREY, LIGHT_GREY):
        return YELLOW
    in_hair = any(inside_polygon(x + 0.5, y + 0.5, area) for area in HAIR_AREAS)
    if inside_forehead(x, y) and (color == LIGHT_GREY or (color == GREY and not in_hair)):
        return YELLOW
    if not in_hair:
        return color
    if color == BLACK and is_dither_black(image, x, y):
        return BROWN
    if color == DARK_GREY:
        return BROWN
    if color == BROWN:
        return ORANGE
    if color == GREY:
        return BROWN if (x + y) % 2 == 0 else DARK_GREY
    return color


def fit_to_three_colors(pixels, background, cell_x, cell_y, holds_shading):
    pixels, used_colors, drops = fitted_to_three_colors(pixels, background, holds_shading)
    for dropped_count, dropped, replacement in drops:
        print(f"cell {cell_x},{cell_y}: {dropped_count}px of color {dropped} become {replacement}")
    return pixels, used_colors


def fitted_to_three_colors(pixels, background, holds_shading):
    drops = []
    used_colors = {color for row in pixels for color in row} - {background}
    while len(used_colors) > 3:
        pixel_counts = Counter(color for row in pixels for color in row if color != background)
        if holds_shading and DARK_GREY in used_colors and BROWN in used_colors:
            dropped, replacement = BROWN, DARK_GREY
        elif DARK_GREY in used_colors and BROWN in used_colors:
            dropped, replacement = DARK_GREY, BROWN
        elif ORANGE in used_colors and BROWN in used_colors:
            dropped, replacement = ORANGE, BROWN
        elif WHITE in used_colors and GREY in used_colors and LIGHT_GREY in used_colors:
            dropped, replacement = GREY, LIGHT_GREY
        else:
            dropped = min(used_colors - {BROWN, ORANGE}, key=lambda color: pixel_counts[color])
            replacement = min(used_colors - {dropped}, key=lambda color: color_distance(color, dropped))
        drops.append((pixel_counts[dropped], dropped, replacement))
        pixels = [[replacement if color == dropped else color for color in row] for row in pixels]
        used_colors.discard(dropped)
    return pixels, used_colors, drops


def assign_slots(previous_slot_colors, used_colors):
    slot_colors = {}
    for slot, color in previous_slot_colors.items():
        if color in used_colors and color not in slot_colors.values():
            slot_colors[slot] = color
    free_slots = [slot for slot in (1, 2, 3) if slot not in slot_colors]
    for color in sorted(used_colors - set(slot_colors.values())):
        slot_colors[free_slots.pop(0)] = color
    for slot in (1, 2, 3):
        slot_colors.setdefault(slot, previous_slot_colors[slot])
    return slot_colors


def four_connected_segment(start, end):
    (x, y), (end_x, end_y) = start, end
    step_x = (end_x > x) - (end_x < x)
    step_y = (end_y > y) - (end_y < y)
    width, height = abs(end_x - x), abs(end_y - y)
    pixels = [(x, y)]
    done_x = done_y = 0
    while done_x < width or done_y < height:
        if done_y >= height or (done_x < width and (done_x + 0.5) * height < (done_y + 0.5) * width):
            x += step_x
            done_x += 1
        else:
            y += step_y
            done_y += 1
        pixels.append((x, y))
    return pixels


def jawline_pixels():
    pixels = []
    for start, end in zip(JAWLINE_POINTS, JAWLINE_POINTS[1:]):
        pixels.extend(pixel for pixel in four_connected_segment(start, end) if pixel not in pixels)
    return pixels


def distance_to_segment(px, py, x1, y1, x2, y2):
    dx, dy = x2 - x1, y2 - y1
    t = max(0.0, min(1.0, ((px - x1) * dx + (py - y1) * dy) / (dx * dx + dy * dy)))
    return max(abs(px - (x1 + t * dx)), abs(py - (y1 + t * dy)))


def distance_to_jawline(x, y):
    return min(distance_to_segment(x, y, *start, *end) for start, end in zip(JAWLINE_POINTS, JAWLINE_POINTS[1:]))


def is_jawline_dark_grey_spot(index_along_line):
    return index_along_line % 8 == 4


def jawline_colors(image):
    first_column, last_column = JAWLINE_POINTS[0][0], JAWLINE_POINTS[-1][0]
    new_colors = {}
    for y in range(JAWLINE_FIRST_ROW, JAWLINE_LAST_ROW + 1):
        for x in range(first_column, last_column):
            if image.pixel_color(x, y) in (BROWN, DARK_GREY, GREY, LIGHT_GREY) and distance_to_jawline(x, y) <= JAWLINE_OLD_LINE_REACH:
                new_colors[(x, y)] = YELLOW
    for index_along_line, pixel in enumerate(jawline_pixels()):
        new_colors[pixel] = DARK_GREY if is_jawline_dark_grey_spot(index_along_line) else BROWN
    new_colors.update(under_chin_shading_colors())
    return new_colors


def under_chin_shading_colors():
    lowest_line_row = {}
    for x, y in jawline_pixels():
        lowest_line_row[x] = max(lowest_line_row.get(x, y), y)
    new_colors = {}
    for first_column, shades in UNDER_CHIN_SHADING:
        for offset, shade in enumerate(shades):
            x = first_column + offset
            new_colors[(x, lowest_line_row[x] + 1)] = shade
    return new_colors


def pixel_touch_up_colors():
    return {
        (x, y): color
        for (first_x, last_x), (first_y, last_y), color in PIXEL_TOUCH_UPS
        for x in range(first_x, last_x + 1)
        for y in range(first_y, last_y + 1)
    }


def figure_spans(image):
    raw_spans = {}
    for y in range(200):
        figure_columns = [x for x in range(160) if image.pixel_color(x, y) != image.background]
        if figure_columns:
            raw_spans[y] = (min(figure_columns), max(figure_columns))
    spans = {}
    for y in range(200):
        smoothing_rows = TORSO_OUTLINE_SMOOTHING_ROWS if y >= TORSO_TOP_ROW else HEAD_OUTLINE_SMOOTHING_ROWS
        nearby_spans = [
            raw_spans[nearby_y]
            for nearby_y in range(max(y - smoothing_rows, 0 if y < TORSO_TOP_ROW else TORSO_TOP_ROW), y + smoothing_rows + 1)
            if nearby_y in raw_spans and (nearby_y < TORSO_TOP_ROW) == (y < TORSO_TOP_ROW)
        ]
        if nearby_spans:
            spans[y] = (min(left for left, _ in nearby_spans), max(right for _, right in nearby_spans))
    for y in range(TORSO_TOP_ROW + 1, 200):
        if y - 1 in spans:
            left, right = spans.get(y, spans[y - 1])
            spans[y] = (min(left, spans[y - 1][0]), max(right, spans[y - 1][1]))
    return spans


def white_share(y):
    if y <= GRADIENT_WHITE_UNTIL_ROW:
        return 1.0
    if y >= GRADIENT_BLACK_FROM_ROW:
        return 0.0
    return (GRADIENT_BLACK_FROM_ROW - y) / (GRADIENT_BLACK_FROM_ROW - GRADIENT_WHITE_UNTIL_ROW)


def gradient_color(x, y):
    threshold = (BAYER_THRESHOLDS[y % 4][x % 4] + 0.5) / 16
    return WHITE if white_share(y) > threshold else BLACK


def distance_to_figure(spans, x, y):
    nearest_distance = float('inf')
    for nearby_y in range(y - FIGURE_BLACK_MARGIN, y + FIGURE_BLACK_MARGIN + 1):
        if nearby_y not in spans:
            continue
        left, right = spans[nearby_y]
        horizontal_distance = max(0, left - x, x - right)
        nearest_distance = min(nearest_distance, math.hypot(horizontal_distance, nearby_y - y))
    return nearest_distance


def background_gradient_colors(image):
    spans = figure_spans(image)
    gradient_colors = {}
    for y in range(200):
        for x in range(160):
            if image.pixel_color(x, y) == image.background and distance_to_figure(spans, x, y) > FIGURE_BLACK_MARGIN:
                gradient_colors[(x, y)] = gradient_color(x, y)
    return gradient_colors


def recolored_cell(image, cell_x, cell_y, original_pixels, with_lens_dither, edge_colors):
    return [
        [
            edge_colors.get(
                (cell_x * 4 + column, cell_y * 8 + row),
                recolored(image, cell_x * 4 + column, cell_y * 8 + row, original_pixels[row][column], with_lens_dither),
            )
            for column in range(4)
        ]
        for row in range(8)
    ]


def count_colors(pixels, background):
    return len({color for row in pixels for color in row} - {background})


def pixels_recolored_by_fit(pixels, background, holds_shading):
    fitted_pixels, _, _ = fitted_to_three_colors(pixels, background, holds_shading)
    return {
        (column, row)
        for row in range(8)
        for column in range(4)
        if fitted_pixels[row][column] != pixels[row][column]
    }


def gradient_fits(gradient_pixels, figure_pixels, background, holds_shading):
    if count_colors(gradient_pixels, background) <= 3:
        return True
    gradient_losses = pixels_recolored_by_fit(gradient_pixels, background, holds_shading)
    figure_losses = pixels_recolored_by_fit(figure_pixels, background, holds_shading)
    white_lost = any(gradient_pixels[row][column] == WHITE for column, row in gradient_losses if figure_pixels[row][column] == background)
    figure_pixels_lost = len({(column, row) for column, row in gradient_losses if figure_pixels[row][column] != background} - figure_losses)
    return not white_lost and figure_pixels_lost <= GRADIENT_MAX_FIGURE_PIXELS_LOST


def would_lose_dark_grey_frame(pixels):
    used_colors = {color for row in pixels for color in row}
    return DARK_GREY in used_colors and BROWN in used_colors


def recolor_hair(image):
    edge_colors = jawline_colors(image)
    edge_colors.update(pixel_touch_up_colors())
    shading_cells = {(x // 4, y // 8) for x, y in under_chin_shading_colors()}
    gradient_colors = background_gradient_colors(image)
    changed_cells = 0
    for cell_y in range(25):
        for cell_x in range(40):
            original_pixels = image.cell_pixels(cell_x, cell_y)
            target_pixels = recolored_cell(image, cell_x, cell_y, original_pixels, with_lens_dither=True, edge_colors=gradient_colors | edge_colors)
            holds_shading = (cell_x, cell_y) in shading_cells
            figure_pixels = recolored_cell(image, cell_x, cell_y, original_pixels, with_lens_dither=True, edge_colors=edge_colors)
            if not gradient_fits(target_pixels, figure_pixels, image.background, holds_shading):
                print(f"cell {cell_x},{cell_y}: background gradient skipped")
                target_pixels = figure_pixels
            if count_colors(target_pixels, image.background) > 3 and would_lose_dark_grey_frame(target_pixels):
                target_pixels = recolored_cell(image, cell_x, cell_y, original_pixels, with_lens_dither=False, edge_colors=edge_colors)
            if target_pixels == original_pixels:
                continue
            changed_cells += 1
            target_pixels, used_colors = fit_to_three_colors(
                target_pixels, image.background, cell_x, cell_y, holds_shading=holds_shading
            )
            slot_colors = assign_slots(image.cell_colors(cell_y * 40 + cell_x), used_colors)
            image.write_cell(cell_x, cell_y, target_pixels, slot_colors)
    print(f"changed cells: {changed_cells}")


def next_backup_path(path):
    stem_pattern = re.compile(re.escape(path.stem) + r'(\d+)' + re.escape(path.suffix) + '$')
    existing_numbers = [int(match.group(1)) for sibling in path.parent.iterdir() if (match := stem_pattern.match(sibling.name))]
    return path.with_name(f"{path.stem}{max(existing_numbers, default=0) + 1}{path.suffix}")


def back_up(path):
    if not path.exists():
        return
    backup_path = next_backup_path(path)
    shutil.copy2(path, backup_path)
    print(f"backup: {backup_path.name}")


def main():
    source_path = Path(sys.argv[1])
    destination_path = Path(sys.argv[2]) if len(sys.argv) > 2 else None
    image = KoalaImage(source_path)
    recolor_hair(image)
    if destination_path:
        back_up(destination_path)
        image.save(destination_path)


if __name__ == '__main__':
    main()
