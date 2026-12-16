import sys

import numpy as np

from koala import read_koala, write_koala

GREENS = {5, 13}
BLUES = {3, 6, 14}
VANHELSING_EYES = [(93, 77), (94, 77), (93, 84), (94, 84)]

CLEANUPS = {
    'holmewood': {'colors': GREENS, 'face_corner': (64, 56), 'keep': []},
    'vanhelsing': {'colors': BLUES, 'face_corner': (68, 64), 'keep': VANHELSING_EYES},
}

FACE_LEFT, FACE_TOP = 64, 64
WINDOW = 3


def replacement(colors, background, row, column, unwanted):
    cell_top, cell_left = row // 8 * 8, column // 4 * 4
    cell = colors[cell_top:cell_top + 8, cell_left:cell_left + 4]
    allowed = {int(value) for value in np.unique(cell)} - unwanted | {background}
    best, best_count = background, -1
    for candidate in sorted(allowed):
        if candidate == background:
            continue
        window = colors[max(0, row - WINDOW):row + WINDOW + 1, max(0, column - WINDOW):column + WINDOW + 1]
        count = int((window == candidate).sum())
        if count > best_count:
            best, best_count = candidate, count
    return best


def clean(colors, background, unwanted, keep):
    result = colors.copy()
    rows, columns = np.nonzero(np.isin(colors, list(unwanted)))
    for row, column in zip(rows, columns):
        if (row, column) in keep:
            continue
        result[row, column] = replacement(colors, background, row, column, unwanted)
    return result


def main():
    folder = sys.argv[1]
    for name, cleanup in CLEANUPS.items():
        portrait, background = read_koala(f'{folder}/{name}.kla')
        write_koala(f'{folder}/{name}.kla', clean(portrait, background, cleanup['colors'], set(cleanup['keep'])),
                    background)
        left, top = cleanup['face_corner']
        face_keep = {(row - top + FACE_TOP, column - left + FACE_LEFT) for row, column in cleanup['keep']}
        face, face_background = read_koala(f'{folder}/{name}_face.kla')
        write_koala(f'{folder}/{name}_face.kla', clean(face, face_background, cleanup['colors'], face_keep),
                    face_background)


main()
