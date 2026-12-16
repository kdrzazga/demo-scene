import numpy as np
from PIL import Image

PALETTE = [(0, 0, 0), (255, 255, 255), (104, 55, 43), (112, 164, 178), (111, 61, 134), (88, 141, 67), (53, 40, 121),
           (184, 199, 111), (111, 79, 37), (67, 57, 0), (154, 103, 89), (68, 68, 68), (108, 108, 108), (154, 210, 132),
           (108, 94, 181), (149, 149, 149)]


def read_koala(path):
    data = open(path, 'rb').read()
    bitmap, screen, color_ram, background = data[2:8002], data[8002:9002], data[9002:10002], data[10002] & 15
    colors = np.zeros((200, 160), int)
    for index in range(1000):
        cell_row, cell_column = divmod(index, 40)
        choices = [background, screen[index] >> 4, screen[index] & 15, color_ram[index] & 15]
        for line in range(8):
            byte = bitmap[index * 8 + line]
            for pixel in range(4):
                colors[cell_row * 8 + line, cell_column * 4 + pixel] = choices[(byte >> (6 - 2 * pixel)) & 3]
    return colors, background


def write_koala(path, colors, background):
    bitmap = bytearray(8000)
    screen = bytearray(1000)
    color_ram = bytearray(1000)
    for index in range(1000):
        cell_row, cell_column = divmod(index, 40)
        cell = colors[cell_row * 8:cell_row * 8 + 8, cell_column * 4:cell_column * 4 + 4]
        values, counts = np.unique(cell[cell != background], return_counts=True)
        if len(values) > 3:
            raise ValueError(f'cell {cell_column},{cell_row} has {len(values) + 1} colours')
        ordered = [int(value) for value in values[np.argsort(-counts)]] + [0, 0, 0]
        upper, lower, ram = ordered[:3]
        codes = {background: 0, upper: 1, lower: 2, ram: 3}
        screen[index] = (upper << 4) | lower
        color_ram[index] = ram
        for line in range(8):
            byte = 0
            for pixel in range(4):
                byte = (byte << 2) | codes[int(cell[line, pixel])]
            bitmap[index * 8 + line] = byte
    open(path, 'wb').write(bytes([0x00, 0x60]) + bitmap + screen + color_ram + bytes([background]))


def save_preview(colors, path):
    rgb = np.array(PALETTE, np.uint8)[colors]
    Image.fromarray(rgb).resize((640, 400), Image.NEAREST).save(path)
