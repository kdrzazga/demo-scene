import sys

import numpy as np
from PIL import Image

from koala import PALETTE, read_koala, write_koala

FACE_LEFT, FACE_TOP, FACE_WIDTH, FACE_HEIGHT = 64, 64, 32, 72

SILHOUETTES = {
    'vanhelsing': {
        'face_corner': (68, 64),
        'outline': [(54, 74, 86), (60, 73, 88), (71, 72, 88), (72, 69, 90), (82, 69, 90), (84, 73, 89),
                    (96, 73, 91), (124, 73, 89), (128, 68, 90), (136, 62, 92), (159, 59, 94)],
    },
    'zdenek': {
        'face_corner': (64, 56),
        'outline': [(58, 76, 84), (62, 73, 87), (70, 70, 89), (80, 68, 90), (87, 67, 90), (112, 66, 90),
                    (124, 60, 90), (132, 57, 90), (159, 57, 90)],
    },
    'holmewood': {
        'face_corner': (64, 56),
        'outline': [(47, 71, 87), (73, 71, 87), (74, 66, 89), (80, 66, 89), (81, 72, 86), (104, 72, 86),
                    (120, 72, 85), (128, 68, 88), (140, 65, 90), (159, 64, 91)],
    },
}


def silhouette_mask(outline):
    mask = np.zeros((200, 160), bool)
    rows = [row for row, _, _ in outline]
    lefts = [left for _, left, _ in outline]
    rights = [right for _, _, right in outline]
    for row in range(rows[0], rows[-1] + 1):
        left = round(np.interp(row, rows, lefts))
        right = round(np.interp(row, rows, rights))
        mask[row, left:right + 1] = True
    return mask


def frame_interior(colors, background):
    rows, columns = np.nonzero(colors != background)
    interior = np.zeros(colors.shape, bool)
    interior[rows.min() + 2:rows.max() - 1, columns.min() + 1:columns.max()] = True
    return interior


def clear_outside(colors, background, keep, interior):
    cleared = colors.copy()
    cleared[interior & ~keep] = background
    return cleared


def face_mask(mask, corner):
    left, top = corner
    shifted = np.zeros(mask.shape, bool)
    shifted[FACE_TOP:FACE_TOP + FACE_HEIGHT, FACE_LEFT:FACE_LEFT + FACE_WIDTH] = \
        mask[top:top + FACE_HEIGHT, left:left + FACE_WIDTH]
    return shifted


def face_interior():
    interior = np.zeros((200, 160), bool)
    interior[FACE_TOP:FACE_TOP + FACE_HEIGHT, FACE_LEFT:FACE_LEFT + FACE_WIDTH] = True
    return interior


def preview(colors, path):
    Image.fromarray(np.array(PALETTE, np.uint8)[colors]).resize((640, 400), Image.NEAREST).save(path)


def main():
    folder = sys.argv[1]
    preview_folder = sys.argv[2] if len(sys.argv) > 2 else None
    for name, silhouette in SILHOUETTES.items():
        mask = silhouette_mask(silhouette['outline'])
        portrait, background = read_koala(f'{folder}/{name}.kla')
        portrait = clear_outside(portrait, background, mask, frame_interior(portrait, background))
        write_koala(f'{folder}/{name}.kla', portrait, background)
        face, face_background = read_koala(f'{folder}/{name}_face.kla')
        face = clear_outside(face, face_background, face_mask(mask, silhouette['face_corner']), face_interior())
        write_koala(f'{folder}/{name}_face.kla', face, face_background)
        if preview_folder:
            preview(read_koala(f'{folder}/{name}.kla')[0], f'{preview_folder}/{name}_cut.png')
            preview(read_koala(f'{folder}/{name}_face.kla')[0], f'{preview_folder}/{name}_face_cut.png')


main()
