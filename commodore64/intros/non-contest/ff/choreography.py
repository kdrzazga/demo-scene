from pathlib import Path

import numpy as np

from convert_frames import CELL_HEIGHT, CELL_WIDTH, FRAME_NAMES, build_frames, frame_size

HERE = Path(__file__).parent
OUTPUT_INFO_ASM = HERE / "frames_info.asm"
OUTPUT_DATA_ASM = HERE / "frames_data.asm"

FACING_RIGHT = 0
FACING_LEFT = 1
SCREEN_COLUMNS = 40
DAMND_LEFT_SPOT = 0
DAMND_RIGHT_SPOT = 20
WALK_TICKS = 5
PAUSE_TICKS = 25

SPRITE_LINE_X_PERIOD = 504
DISPLAY_LEFT_X = 24
DISPLAY_RIGHT_X = 344
DISPLAY_TOP_Y = 50
CAPTION_TOP_LINE = 6
CAPTION_LINE_GAP = 24
CAPTION_WORDS = ["FINAL", "FIGHT"]
CAPTION_FAT_WIDTH = 36
CAPTION_SPRITE_HEIGHT = 21
CAPTION_GLYPH_SCALE_Y = 3
CAPTION_SPRITES_BANK_B = 0xC400
CAPTION_SPRITES_BANK_A = 0x5E00
GUY_MARGIN = 4
MAX_SPEED = 8
SPEED_COST = 0.04
ACCELERATION_COST = 0.4
HIDDEN_COST = 3.0
CLOSENESS_LEVELS = [8, 16, 24, 32]
CLOSENESS_COST = 0.15

NORMAL_REGIONS = [(0x1000, 0x4000), (0x4400, CAPTION_SPRITES_BANK_A), (0x8000, 0xC000), (0xC580, 0xD000)]
STAGING_ADDRESS = 0x6000
STAGED_LOW_REGION = (0x0200, 0x0800)
STAGED_IO_REGION = (0xD000, 0xE000)
STAGED_LOW_SOURCE = STAGING_ADDRESS
STAGED_IO_SOURCE = STAGING_ADDRESS + STAGED_LOW_REGION[1] - STAGED_LOW_REGION[0]

GLYPHS = {
    "F": ["#####", "##...", "##...", "####.", "##...", "##...", "##..."],
    "I": ["##"] * 7,
    "N": ["##..##", "###.##", "######", "##.###", "##..##", "##..##", "##..##"],
    "A": [".####.", "##..##", "##..##", "######", "##..##", "##..##", "##..##"],
    "L": ["##..."] * 6 + ["#####"],
    "G": [".####.", "##..##", "##....", "##.###", "##..##", "##..##", ".####."],
    "H": ["##..##"] * 3 + ["######"] + ["##..##"] * 3,
    "T": ["######"] + ["..##.."] * 6,
}


def build_steps(frames_by_name):
    steps = []

    def step(frame, column, facing, duration):
        steps.append((FRAME_NAMES.index(frame), column, facing, duration))

    def idle(column, facing, cycles):
        for _ in range(cycles):
            step("d1", column, facing, 8)
            step("d2", column, facing, 6)
            step("d3", column, facing, 8)
            step("d2", column, facing, 6)

    def punch(column, facing):
        for frame, duration in [("dp1", 6), ("dp2", 5), ("dp3", 5), ("dp4", 16), ("dp3", 5), ("dp2", 5), ("dp1", 6)]:
            step(frame, column, facing, duration)

    def walk(walk_frames, from_column, to_column, facing):
        direction = 1 if to_column > from_column else -1
        for distance, column in enumerate(range(from_column, to_column, direction)):
            step(walk_frames[distance % len(walk_frames)], column, facing, WALK_TICKS)

    def stroll_across(walk_frames, standing_frame, source_faces_left=False):
        used = [frames_by_name[name] for name in walk_frames + [standing_frame]]
        leftmost_column = max(max(frame["last_column"] - frame["mirror_sum"], 0) for frame in used)
        rightmost_column = SCREEN_COLUMNS - 1 - max(
            max(frame["last_column"], frame["mirror_sum"] - frame["first_column"]) for frame in used)
        heading_right = FACING_LEFT if source_faces_left else FACING_RIGHT
        heading_left = FACING_RIGHT if source_faces_left else FACING_LEFT
        step(standing_frame, leftmost_column, heading_right, PAUSE_TICKS)
        walk(walk_frames, leftmost_column, rightmost_column, heading_right)
        step(standing_frame, rightmost_column, heading_right, PAUSE_TICKS)
        step(standing_frame, rightmost_column, heading_left, PAUSE_TICKS)
        walk(walk_frames, rightmost_column, leftmost_column, heading_left)
        step(standing_frame, leftmost_column, heading_left, PAUSE_TICKS)

    damnd_walk = ["dw1", "dw2", "dw3", "dw2"]
    idle(DAMND_LEFT_SPOT, FACING_RIGHT, 2)
    punch(DAMND_LEFT_SPOT, FACING_RIGHT)
    idle(DAMND_LEFT_SPOT, FACING_RIGHT, 1)
    walk(damnd_walk, DAMND_LEFT_SPOT, DAMND_RIGHT_SPOT, FACING_RIGHT)
    idle(DAMND_RIGHT_SPOT, FACING_RIGHT, 1)
    idle(DAMND_RIGHT_SPOT, FACING_LEFT, 1)
    punch(DAMND_RIGHT_SPOT, FACING_LEFT)
    idle(DAMND_RIGHT_SPOT, FACING_LEFT, 1)
    walk(damnd_walk, DAMND_RIGHT_SPOT, DAMND_LEFT_SPOT, FACING_LEFT)
    idle(DAMND_LEFT_SPOT, FACING_LEFT, 1)
    stroll_across(["codyw1", "codyw2", "codyw3", "codyw4", "codyw5"], "codyw3", source_faces_left=True)
    stroll_across(["haggard1", "haggard2", "haggard3", "haggard4", "haggard5"], "haggard1")
    return steps


def caption_bitmaps():
    lines = []
    for word in CAPTION_WORDS:
        glyph_columns = []
        for letter in word:
            if glyph_columns:
                glyph_columns.append(None)
            glyph = GLYPHS[letter]
            glyph_columns += [[row[x] == "#" for row in glyph] for x in range(len(glyph[0]))]
        left = (CAPTION_FAT_WIDTH - len(glyph_columns)) // 2
        bitmap = [[0] * CAPTION_FAT_WIDTH for _ in range(CAPTION_SPRITE_HEIGHT)]
        for x, column in enumerate(glyph_columns):
            if column is None:
                continue
            for glyph_row, lit in enumerate(column):
                if not lit:
                    continue
                for repeat in range(CAPTION_GLYPH_SCALE_Y):
                    line = glyph_row * CAPTION_GLYPH_SCALE_Y + repeat
                    bitmap[line][left + x] = 1 + line * 3 // CAPTION_SPRITE_HEIGHT
        lines.append(bitmap)
    return lines


def caption_sprite_bytes(lines):
    data = []
    for bitmap in lines:
        for sprite in range(3):
            for row in bitmap:
                for byte in range(3):
                    value = 0
                    for fat in range(4):
                        value = (value << 2) | row[sprite * 12 + byte * 4 + fat]
                    data.append(value)
            data.append(0)
    return data


def caption_pixel_offsets(lines):
    fat_columns = {x for bitmap in lines for row in bitmap for x, value in enumerate(row) if value}
    return sorted({2 * x + half for x in fat_columns for half in (0, 1)})


def guy_obstacle(frame, column, facing):
    band_top = CAPTION_TOP_LINE - GUY_MARGIN
    band_bottom = CAPTION_TOP_LINE + CAPTION_LINE_GAP + CAPTION_SPRITE_HEIGHT + GUY_MARGIN
    occupied = np.zeros(SPRITE_LINE_X_PERIOD, dtype=bool)
    for (cell_x, cell_y), cell in frame["cells"].items():
        if facing == FACING_RIGHT:
            screen_column = column + cell_x
        else:
            screen_column = column + frame["mirror_sum"] - cell_x
        for y, row in enumerate(cell["pixels"]):
            if not band_top <= cell_y * CELL_HEIGHT + y < band_bottom:
                continue
            for fat, color in enumerate(row):
                if color:
                    position = fat if facing == FACING_RIGHT else CELL_WIDTH - 1 - fat
                    hires = DISPLAY_LEFT_X + screen_column * 8 + position * 2
                    occupied[hires:hires + 2] = True
    return occupied


def dilate(occupied, distance):
    result = occupied.copy()
    for shift in range(1, distance + 1):
        result |= np.roll(occupied, shift) | np.roll(occupied, -shift)
    return result


def blocked_positions(occupied, offsets):
    blocked = np.zeros(SPRITE_LINE_X_PERIOD, dtype=bool)
    for offset in offsets:
        blocked |= np.roll(occupied, -offset)
    return blocked


def plan_caption(steps, frames, offsets):
    cache = {}

    def step_constraints(index):
        frame, column, facing, _ = steps[index]
        key = (frame, column, facing)
        if key not in cache:
            occupied = guy_obstacle(frames[frame], column, facing)
            blocked = blocked_positions(dilate(occupied, GUY_MARGIN), offsets)
            closeness = sum(
                blocked_positions(dilate(occupied, GUY_MARGIN + level), offsets).astype(float)
                for level in CLOSENESS_LEVELS
            ) * CLOSENESS_COST
            cache[key] = (blocked, closeness)
        return cache[key]

    positions = np.arange(SPRITE_LINE_X_PERIOD)
    fully_visible = (positions + offsets[0] >= DISPLAY_LEFT_X) & (positions + offsets[-1] < DISPLAY_RIGHT_X)
    hidden_cost = np.where(fully_visible, 0.0, HIDDEN_COST)

    ticks = []
    for index, (_, _, _, duration) in enumerate(steps):
        blocked, closeness = step_constraints(index)
        for tick in range(duration):
            if tick == duration - 1:
                next_blocked, next_closeness = step_constraints((index + 1) % len(steps))
                ticks.append((blocked | next_blocked, hidden_cost + np.maximum(closeness, next_closeness)))
            else:
                ticks.append((blocked, hidden_cost + closeness))

    speeds = range(-MAX_SPEED, MAX_SPEED + 1)
    speed_count = len(speeds)

    def solve(initial_cost):
        cost = initial_cost
        choices = []
        for blocked, tick_cost in ticks[1:] + ticks[:1]:
            new_cost = np.full_like(cost, np.inf)
            choice = np.zeros(cost.shape, dtype=np.int8)
            for source_index, speed in enumerate(speeds):
                for acceleration in (-1, 0, 1):
                    new_speed = speed + acceleration
                    if abs(new_speed) > MAX_SPEED:
                        continue
                    target_index = new_speed + MAX_SPEED
                    candidate = np.roll(cost[:, source_index], new_speed)
                    candidate = candidate + SPEED_COST * new_speed * new_speed + ACCELERATION_COST * abs(acceleration)
                    better = candidate < new_cost[:, target_index]
                    new_cost[better, target_index] = candidate[better]
                    choice[better, target_index] = acceleration
            new_cost += tick_cost[:, None]
            new_cost[blocked] = np.inf
            cost = new_cost
            choices.append(choice)
        return cost, choices

    def backtrack(choices, position, speed_index):
        path = [position]
        for choice in reversed(choices):
            speed = speed_index - MAX_SPEED
            acceleration = int(choice[position, speed_index])
            position = (position - speed) % SPRITE_LINE_X_PERIOD
            speed_index -= acceleration
            path.append(position)
        path.reverse()
        return path

    first_blocked, first_cost = ticks[0]
    free_start = np.full((SPRITE_LINE_X_PERIOD, speed_count), np.inf)
    allowed = ~first_blocked & fully_visible
    free_start[allowed, MAX_SPEED] = first_cost[allowed]
    cost, choices = solve(free_start)
    best_position, best_speed = np.unravel_index(np.argmin(cost), cost.shape)
    if not np.isfinite(cost[best_position, best_speed]):
        raise SystemExit("caption cannot avoid the guy")
    start = backtrack(choices, int(best_position), int(best_speed))[0]

    fixed_start = np.full((SPRITE_LINE_X_PERIOD, speed_count), np.inf)
    fixed_start[start, MAX_SPEED] = first_cost[start]
    cost, choices = solve(fixed_start)
    if not np.isfinite(cost[start, MAX_SPEED]):
        raise SystemExit("caption cannot close the loop")
    track = backtrack(choices, start, MAX_SPEED)[:-1]
    hidden_ticks = sum(1 for position in track if not fully_visible[position])
    print(f"caption track: {len(track)} ticks, start x {start}, hidden {hidden_ticks} ticks")
    return track


def check_bounds(steps, frames):
    for frame_index, column, facing, _ in steps:
        frame = frames[frame_index]
        if facing == FACING_RIGHT:
            leftmost, rightmost = column + frame["first_column"], column + frame["last_column"]
        else:
            leftmost = column + frame["mirror_sum"] - frame["last_column"]
            rightmost = column + frame["mirror_sum"] - frame["first_column"]
        if leftmost < 0 or rightmost >= SCREEN_COLUMNS:
            raise SystemExit(f"{frame['name']} at column {column} facing {facing} leaves the screen")


def byte_lines(values, indent="    "):
    return [
        indent + ".byte " + ",".join(f"${value:02x}" for value in values[start:start + 32])
        for start in range(0, len(values), 32)
    ]


def labelled_bytes(label, values):
    return [f"{label}:"] + byte_lines(values)


def build_blocks(frames, steps, track):
    normal_blocks = {}
    anywhere_blocks = {}
    tables = []
    for part in ["spans", "colors", "draw_spans", "screens", "bitmaps"]:
        for half, selector in [("lo", "<"), ("hi", ">")]:
            labels = [
                f"frame_{frame['name']}_{part if part != 'draw_spans' or frame['draw_spans'] else 'spans'}"
                for frame in frames
            ]
            tables.append(f"frame_{part}_{half}:")
            tables.append("    .byte " + ",".join(f"{selector}{label}" for label in labels))
    frame_index = {frame["name"]: index for index, frame in enumerate(frames)}
    bases = [frame_index[frame["base"]] if frame["base"] else 0xFF for frame in frames]
    tables += labelled_bytes("frame_base", bases)
    tables += labelled_bytes("frame_mirror_sum", [frame["mirror_sum"] for frame in frames])
    normal_blocks["frame tables"] = tables

    for frame in frames:
        name = frame["name"]
        normal_blocks[f"{name} spans"] = labelled_bytes(f"frame_{name}_spans", frame["spans"]) + labelled_bytes(
            f"frame_{name}_colors", frame["colors"])
        if frame["draw_spans"]:
            anywhere_blocks[f"{name} draw spans"] = labelled_bytes(f"frame_{name}_draw_spans", frame["draw_spans"])
        anywhere_blocks[f"{name} screens"] = labelled_bytes(f"frame_{name}_screens", frame["screens"])
        anywhere_blocks[f"{name} bitmaps"] = labelled_bytes(f"frame_{name}_bitmaps", frame["bitmaps"])

    script = ["script:"] + [f"    .byte {frame}, {column}, {facing}, {duration}" for frame, column, facing, duration in steps]
    script.append("    .byte $ff")
    normal_blocks["script"] = script
    halved = [position // 2 for position in track]
    normal_blocks["caption track"] = labelled_bytes("caption_track", halved) + [
        ".label caption_track_last = caption_track + " + str(len(halved) - 1)]
    return normal_blocks, anywhere_blocks


def block_size(lines):
    size = 0
    for line in lines:
        stripped = line.strip()
        if stripped.startswith(".byte"):
            size += stripped.count(",") + 1
    return size


def place(blocks, regions, placements):
    for name, lines in sorted(blocks.items(), key=lambda item: -block_size(item[1])):
        size = block_size(lines)
        fitting = [region for region in regions if region[1] - region[0] >= size]
        if not fitting:
            free = sum(end - start for start, end in regions)
            raise SystemExit(f"out of memory placing {name} ({size} bytes); {free} bytes free in fragments")
        region = min(fitting, key=lambda region: region[1] - region[0])
        placements.append((region[0], name, lines))
        region[0] += size


def write_data(normal_blocks, anywhere_blocks, sprite_data):
    normal = [list(region) for region in NORMAL_REGIONS]
    staged_low = [list(STAGED_LOW_REGION)]
    staged_io = [list(STAGED_IO_REGION)]
    placements = []
    place(normal_blocks, normal, placements)
    place(anywhere_blocks, staged_io + staged_low + normal, placements)

    def staging_source(address):
        if STAGED_IO_REGION[0] <= address < STAGED_IO_REGION[1]:
            return STAGED_IO_SOURCE + address - STAGED_IO_REGION[0]
        if STAGED_LOW_REGION[0] <= address < STAGED_LOW_REGION[1]:
            return STAGED_LOW_SOURCE + address - STAGED_LOW_REGION[0]
        return None

    lines = ["// generated by choreography.py", f"* = ${CAPTION_SPRITES_BANK_B:04x} \"caption sprites\"", "caption_sprites:"]
    lines += byte_lines(sprite_data)
    for address, name, block in sorted(placements):
        source = staging_source(address)
        if source is None:
            lines.append(f"* = ${address:04x} \"{name}\"")
            lines += block
        else:
            lines.append(f"* = ${source:04x} \"{name} (staged for ${address:04x})\"")
            lines.append(f".pseudopc ${address:04x} {{")
            lines += block
            lines.append("}")
    OUTPUT_DATA_ASM.write_text("\n".join(lines) + "\n", encoding="utf-8")
    left = [(hex(start), end - start) for start, end in normal + staged_low + staged_io if end > start]
    print("free after placement:", left, "total", sum(size for _, size in left))


def write_info(sprite_data):
    lines = [
        "// generated by choreography.py",
        f".const CAPTION_SPRITES_BANK_B = ${CAPTION_SPRITES_BANK_B:04x}",
        f".const CAPTION_SPRITES_BANK_A = ${CAPTION_SPRITES_BANK_A:04x}",
        f".const CAPTION_SPRITE_BYTES = {len(sprite_data)}",
        f".const CAPTION_FIRST_LINE_Y = {DISPLAY_TOP_Y + CAPTION_TOP_LINE}",
        f".const CAPTION_SECOND_LINE_Y = {DISPLAY_TOP_Y + CAPTION_TOP_LINE + CAPTION_LINE_GAP}",
        f".const STAGED_LOW_SOURCE = ${STAGED_LOW_SOURCE:04x}",
        f".const STAGED_LOW_DESTINATION = ${STAGED_LOW_REGION[0]:04x}",
        f".const STAGED_LOW_PAGES = {(STAGED_LOW_REGION[1] - STAGED_LOW_REGION[0]) // 256}",
        f".const STAGED_IO_SOURCE = ${STAGED_IO_SOURCE:04x}",
        f".const STAGED_IO_DESTINATION = ${STAGED_IO_REGION[0]:04x}",
        f".const STAGED_IO_PAGES = {(STAGED_IO_REGION[1] - STAGED_IO_REGION[0]) // 256}",
        f".const FIRST_DATA_ADDRESS = ${min(start for start, _ in NORMAL_REGIONS):04x}",
    ]
    OUTPUT_INFO_ASM.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main():
    frames = build_frames()
    frames_by_name = {frame["name"]: frame for frame in frames}
    steps = build_steps(frames_by_name)
    check_bounds(steps, frames)
    lines = caption_bitmaps()
    offsets = caption_pixel_offsets(lines)
    track = plan_caption(steps, frames, offsets)
    sprite_data = caption_sprite_bytes(lines)
    print(f"{len(steps)} steps, frames {sum(frame_size(frame) for frame in frames)} bytes")
    normal_blocks, anywhere_blocks = build_blocks(frames, steps, track)
    write_data(normal_blocks, anywhere_blocks, sprite_data)
    write_info(sprite_data)


if __name__ == "__main__":
    main()
