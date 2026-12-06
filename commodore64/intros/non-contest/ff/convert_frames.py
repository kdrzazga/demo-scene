import math
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image

PEPTO_PALETTE = {
    0: (0, 0, 0), 1: (255, 255, 255), 2: (0x88, 0x39, 0x32), 3: (0x67, 0xB6, 0xBD),
    4: (0x8B, 0x3F, 0x96), 5: (0x55, 0xA0, 0x49), 6: (0x40, 0x31, 0x8D), 7: (0xBF, 0xCE, 0x72),
    8: (0x8B, 0x54, 0x29), 9: (0x57, 0x42, 0x00), 10: (0xB8, 0x69, 0x62), 11: (0x50, 0x50, 0x50),
    12: (0x78, 0x78, 0x78), 13: (0x94, 0xE0, 0x89), 14: (0x78, 0x69, 0xC4), 15: (0x9F, 0x9F, 0x9F),
}
BACKGROUND = 0
ALIGN_BY_CANVAS = "canvas"
ALIGN_BY_HEAD = "head"
CHARACTERS = [
    ("damnd", ".", ["d1", "d2", "d3", "dw1", "dw2", "dw3", "dp1", "dp2", "dp3", "dp4"], ALIGN_BY_CANVAS),
    ("cody", "cody", ["codyw1", "codyw2", "codyw3", "codyw4", "codyw5"], ALIGN_BY_HEAD),
    ("haggar", "haggar", ["haggard1", "haggard2", "haggard3", "haggard4", "haggard5"], ALIGN_BY_HEAD),
]
FRAME_NAMES = [name for _, _, names, _ in CHARACTERS for name in names]
SCALE = 0.89
CELL_WIDTH = 4
CELL_HEIGHT = 8
SCREEN_ROWS = 25
HEAD_REGION_SHARE = 0.3
HEAD_SEARCH_X = 60
HEAD_SEARCH_Y = 10
DELTA_MINIMUM_SAVING = 300
HERE = Path(__file__).parent
OUTPUT_PREVIEW = HERE / "c64_frames_preview.png"


def nearest_c64_color(rgb):
    return min(PEPTO_PALETTE, key=lambda index: sum((a - b) ** 2 for a, b in zip(rgb, PEPTO_PALETTE[index])))


def color_distance(first, second):
    return sum((a - b) ** 2 for a, b in zip(PEPTO_PALETTE[first], PEPTO_PALETTE[second]))


def opaque_box(pixels):
    rows = np.where(pixels[:, :, 3].any(axis=1))[0]
    columns = np.where(pixels[:, :, 3].any(axis=0))[0]
    return columns[0], rows[0], columns[-1] + 1, rows[-1] + 1


def head_offset(reference, image):
    left, top, right, bottom = opaque_box(reference)
    head_bottom = top + int((bottom - top) * HEAD_REGION_SHARE)
    head = reference[top:head_bottom, left:right]
    head_opaque = head[:, :, 3] > 0
    padded = np.zeros(
        (image.shape[0] + 2 * (head.shape[0] + HEAD_SEARCH_Y), image.shape[1] + 2 * (head.shape[1] + HEAD_SEARCH_X), 4),
        dtype=image.dtype,
    )
    pad_y, pad_x = head.shape[0] + HEAD_SEARCH_Y, head.shape[1] + HEAD_SEARCH_X
    padded[pad_y:pad_y + image.shape[0], pad_x:pad_x + image.shape[1]] = image
    best_score, best_x = -1, 0
    for shift_y in range(-HEAD_SEARCH_Y, HEAD_SEARCH_Y + 1):
        for shift_x in range(-HEAD_SEARCH_X, HEAD_SEARCH_X + 1):
            window = padded[pad_y + top + shift_y:pad_y + head_bottom + shift_y, pad_x + left + shift_x:pad_x + right + shift_x]
            score = (np.all(window == head, axis=2) & head_opaque).sum()
            if score > best_score:
                best_score, best_x = score, shift_x
    return best_x


def head_aligned_images(paths):
    arrays = [np.array(Image.open(path).convert("RGBA")) for path in paths]
    reference = arrays[0]
    reference_bottom = opaque_box(reference)[3]
    placements = []
    for array in arrays:
        offset_x = head_offset(reference, array)
        offset_y = reference_bottom - opaque_box(array)[3]
        placements.append((-offset_x, offset_y))
    min_x = min(x for x, _ in placements)
    min_y = min(y for _, y in placements)
    width = max(x - min_x + array.shape[1] for (x, _), array in zip(placements, arrays))
    height = max(y - min_y + array.shape[0] for (_, y), array in zip(placements, arrays))
    images = []
    for (x, y), array in zip(placements, arrays):
        canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        canvas.alpha_composite(Image.fromarray(array), (x - min_x, y - min_y))
        images.append(canvas)
    return images


def load_fat_pixels(image, top_crop):
    canvas_width, canvas_height = image.size
    source = image.load()
    fat_width = math.ceil(canvas_width * SCALE / 2)
    fat_height = math.ceil((canvas_height - top_crop) * SCALE)
    color_cache = {}
    pixels = {}
    for fat_y in range(fat_height):
        source_y = top_crop + int((fat_y + 0.5) / SCALE)
        if source_y >= canvas_height:
            continue
        for fat_x in range(fat_width):
            source_x = int((fat_x + 0.5) * 2 / SCALE)
            if source_x >= canvas_width:
                continue
            red, green, blue, alpha = source[source_x, source_y]
            if alpha < 128:
                continue
            rgb = (red, green, blue)
            if rgb not in color_cache:
                color_cache[rgb] = nearest_c64_color(rgb)
            if color_cache[rgb] != BACKGROUND:
                pixels[fat_x, fat_y] = color_cache[rgb]
    return pixels


def build_cell(pixels, cell_x, cell_y):
    cell_colors = [
        [pixels.get((cell_x * CELL_WIDTH + x, cell_y * CELL_HEIGHT + y), BACKGROUND) for x in range(CELL_WIDTH)]
        for y in range(CELL_HEIGHT)
    ]
    usage = Counter(color for row in cell_colors for color in row if color != BACKGROUND)
    if not usage:
        return None
    kept = [color for color, _ in usage.most_common(3)]
    while len(kept) < 3:
        kept.append(kept[-1])
    remap = {BACKGROUND: BACKGROUND}
    for color in usage:
        remap[color] = color if color in kept else min(kept, key=lambda other: color_distance(color, other))
    bit_pair = {BACKGROUND: 0, kept[0]: 1, kept[1]: 2, kept[2]: 3}
    bitmap_bytes = []
    for row in cell_colors:
        value = 0
        for color in row:
            value = (value << 2) | bit_pair[remap[color]]
        bitmap_bytes.append(value)
    return {
        "bitmap": bitmap_bytes,
        "screen": (kept[0] << 4) | kept[1],
        "color": kept[2],
        "pixels": [[remap[color] for color in row] for row in cell_colors],
    }


EMPTY_CELL = {"bitmap": [0] * CELL_HEIGHT, "screen": 0, "color": 0, "pixels": None}


def build_spans(cells):
    spans = []
    for row in sorted({cell_y for _, cell_y in cells}):
        columns = sorted(cell_x for cell_x, cell_y in cells if cell_y == row)
        start = previous = columns[0]
        for column in columns[1:] + [None]:
            if column is not None and column == previous + 1:
                previous = column
                continue
            spans.append((row, start, previous - start + 1))
            if column is not None:
                start = previous = column
    return spans


def span_table(spans):
    table = []
    for span in spans:
        table += list(span)
    return table + [0xFF]


def cell_stream(cells, spans, field):
    stream = []
    for row, column, count in spans:
        for cell_x in range(column, column + count):
            value = cells[cell_x, row][field]
            stream += value if isinstance(value, list) else [value]
    return stream


def packed_color_stream(cells, spans):
    stream = []
    for row, column, count in spans:
        colors = [cells[cell_x, row]["color"] for cell_x in range(column, column + count)]
        for index in range(0, count, 2):
            high = colors[index + 1] if index + 1 < count else 0
            stream.append(colors[index] | (high << 4))
    return stream


def cell_key(cell):
    return tuple(cell["bitmap"]), cell["screen"], cell["color"]


def patch_cells(cells, base_cells):
    patch = {}
    for position in set(cells) | set(base_cells):
        if position not in cells:
            patch[position] = EMPTY_CELL
        elif position not in base_cells or cell_key(cells[position]) != cell_key(base_cells[position]):
            patch[position] = cells[position]
    return patch


def character_images(folder, names, alignment):
    paths = [HERE / folder / f"{name}.png" for name in names]
    if alignment == ALIGN_BY_HEAD:
        return head_aligned_images(paths)
    return [Image.open(path).convert("RGBA") for path in paths]


def build_character(character, folder, names, alignment):
    images = character_images(folder, names, alignment)
    top_crop = min(image.getchannel("A").getbbox()[1] for image in images)
    cell_sets = []
    for image in images:
        pixels = load_fat_pixels(image, top_crop)
        cells = {}
        for cell_x, cell_y in {(x // CELL_WIDTH, y // CELL_HEIGHT) for x, y in pixels}:
            cell = build_cell(pixels, cell_x, cell_y)
            if cell:
                cells[cell_x, cell_y] = cell
        cell_sets.append(cells)
    lowest_row = max(cell_y for cells in cell_sets for _, cell_y in cells)
    row_shift = SCREEN_ROWS - 1 - lowest_row
    if row_shift < 0:
        raise SystemExit(f"{character} too tall: {lowest_row + 1} rows")
    cell_sets = [{(x, y + row_shift): cell for (x, y), cell in cells.items()} for cells in cell_sets]
    first_columns = [x for x, _ in cell_sets[0]]
    mirror_sum = min(first_columns) + max(first_columns)

    frames = []
    for name, cells in zip(names, cell_sets):
        spans = build_spans(cells)
        frame = {
            "name": name,
            "character": character,
            "cells": cells,
            "mirror_sum": mirror_sum,
            "first_column": min(x for x, _ in cells),
            "last_column": max(x for x, _ in cells),
            "spans": span_table(spans),
            "colors": packed_color_stream(cells, spans),
            "base": None,
            "draw_spans": None,
            "screens": cell_stream(cells, spans, "screen"),
            "bitmaps": cell_stream(cells, spans, "bitmap"),
        }
        full_size = len(frame["screens"]) + len(frame["bitmaps"])
        best = None
        for candidate in frames:
            if candidate["base"] is not None:
                continue
            patch = patch_cells(cells, candidate["cells"])
            if not patch:
                continue
            patch_spans = build_spans(patch)
            patch_size = len(patch_spans) * 3 + 1 + len(patch) * 9
            if full_size - patch_size >= DELTA_MINIMUM_SAVING and (best is None or patch_size < best[0]):
                best = (patch_size, candidate, patch, patch_spans)
        if best:
            _, base, patch, patch_spans = best
            frame["base"] = base["name"]
            frame["draw_spans"] = span_table(patch_spans)
            frame["screens"] = cell_stream(patch, patch_spans, "screen")
            frame["bitmaps"] = cell_stream(patch, patch_spans, "bitmap")
        frames.append(frame)
    return frames


def build_frames():
    frames = []
    for character in CHARACTERS:
        frames += build_character(*character)
    return frames


def frame_size(frame):
    parts = ["spans", "colors", "screens", "bitmaps"] + (["draw_spans"] if frame["draw_spans"] else [])
    return sum(len(frame[part]) for part in parts)


def write_preview(frames):
    widths = [(frame["last_column"] - frame["first_column"] + 2) * CELL_WIDTH * 2 for frame in frames]
    preview = Image.new("RGB", (sum(widths), SCREEN_ROWS * CELL_HEIGHT), PEPTO_PALETTE[BACKGROUND])
    offset = 0
    for frame, width in zip(frames, widths):
        for (cell_x, cell_y), cell in frame["cells"].items():
            for y, row in enumerate(cell["pixels"]):
                for x, color in enumerate(row):
                    left = offset + ((cell_x - frame["first_column"]) * CELL_WIDTH + x) * 2
                    top = cell_y * CELL_HEIGHT + y
                    preview.putpixel((left, top), PEPTO_PALETTE[color])
                    preview.putpixel((left + 1, top), PEPTO_PALETTE[color])
        offset += width
    preview.save(OUTPUT_PREVIEW)


def main():
    frames = build_frames()
    for frame in frames:
        base = f", delta on {frame['base']}" if frame["base"] else ""
        print(f"{frame['name']}: {len(frame['cells'])} cells, {frame_size(frame)} bytes, "
              f"columns {frame['first_column']}..{frame['last_column']}{base}")
    print(f"total {sum(frame_size(frame) for frame in frames)} bytes")
    write_preview(frames)


if __name__ == "__main__":
    main()
