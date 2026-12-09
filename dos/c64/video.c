#include "c64.h"

#define SEQUENCER_PORT 0x3C4
#define MISC_OUTPUT_PORT 0x3C2
#define CRTC_PORT 0x3D4
#define DAC_WRITE_INDEX_PORT 0x3C8
#define DAC_DATA_PORT 0x3C9
#define MAP_MASK_REGISTER 2
#define ALL_PLANES 0x0F
#define CRTC_VERTICAL_RETRACE_END 0x11
#define CRTC_WRITE_PROTECT 0x80
#define VGA_256_COLOR_MODE 0x13
#define UNCHAINED_MEMORY_MODE 0x0604
#define SEQUENCER_SYNCHRONOUS_RESET 0x0100
#define SEQUENCER_RESTART 0x0300
#define DOT_CLOCK_28MHZ_480_LINES 0xE7
#define BYTES_PER_LINE 90
#define VIDEO_LINES 240
#define PLANE_SIZE (BYTES_PER_LINE * VIDEO_LINES)
#define CELL_PIXELS 8
#define PIXELS_PER_PLANE_BYTE 4
#define C64_COLORS 16

static const word mode_360x240_crtc[] = {
    0x6B00, 0x5901, 0x5A02, 0x8E03, 0x5E04, 0x8A05,
    0x0D06, 0x3E07, 0x4109, 0xEA10, 0xAC11, 0xDF12,
    0x2D13, 0x0014, 0xE715, 0x0616, 0xE317
};

static const byte c64_palette[C64_COLORS][3] = {
    {0x00, 0x00, 0x00}, {0xFF, 0xFF, 0xFF}, {0x68, 0x37, 0x2B}, {0x70, 0xA4, 0xB2},
    {0x6F, 0x3D, 0x86}, {0x58, 0x8D, 0x43}, {0x35, 0x28, 0x79}, {0xB8, 0xC7, 0x6F},
    {0x6F, 0x4F, 0x25}, {0x43, 0x39, 0x00}, {0x9A, 0x67, 0x59}, {0x44, 0x44, 0x44},
    {0x6C, 0x6C, 0x6C}, {0x9A, 0xD2, 0x84}, {0x6C, 0x5E, 0xB5}, {0x95, 0x95, 0x95}
};

static void select_plane_mask(byte mask)
{
    port_write_word(SEQUENCER_PORT, (word)(mask << 8 | MAP_MASK_REGISTER));
}

static void load_c64_palette(void)
{
    int color;
    int channel;
    port_write(DAC_WRITE_INDEX_PORT, 0);
    for (color = 0; color < C64_COLORS; color++)
        for (channel = 0; channel < 3; channel++)
            port_write(DAC_DATA_PORT, c64_palette[color][channel] >> 2);
}

void video_init(void)
{
    unsigned index;
    bios_set_video_mode(VGA_256_COLOR_MODE);
    port_write_word(SEQUENCER_PORT, UNCHAINED_MEMORY_MODE);
    port_write_word(SEQUENCER_PORT, SEQUENCER_SYNCHRONOUS_RESET);
    port_write(MISC_OUTPUT_PORT, DOT_CLOCK_28MHZ_480_LINES);
    port_write_word(SEQUENCER_PORT, SEQUENCER_RESTART);
    port_write(CRTC_PORT, CRTC_VERTICAL_RETRACE_END);
    port_write(CRTC_PORT + 1, port_read(CRTC_PORT + 1) & ~CRTC_WRITE_PROTECT);
    for (index = 0; index < sizeof mode_360x240_crtc / sizeof mode_360x240_crtc[0]; index++)
        port_write_word(CRTC_PORT, mode_360x240_crtc[index]);
    load_c64_palette();
}

void video_fill(byte color)
{
    unsigned offset;
    select_plane_mask(ALL_PLANES);
    for (offset = 0; offset < PLANE_SIZE; offset++)
        vram_write(offset, color);
}

void video_draw_cell(int column, int row, const byte *glyph, int inverted, byte foreground, byte background)
{
    unsigned base = (VIDEO_BORDER_TOP + row * CELL_PIXELS) * BYTES_PER_LINE
                  + (VIDEO_BORDER_LEFT + column * CELL_PIXELS) / PIXELS_PER_PLANE_BYTE;
    byte flip = inverted ? 0xFF : 0x00;
    int plane;
    int line;
    for (plane = 0; plane < 4; plane++) {
        byte left_pixel = 0x80 >> plane;
        byte right_pixel = 0x08 >> plane;
        unsigned offset = base;
        select_plane_mask(1 << plane);
        for (line = 0; line < CELL_PIXELS; line++) {
            byte bits = glyph[line] ^ flip;
            vram_write(offset, bits & left_pixel ? foreground : background);
            vram_write(offset + 1, bits & right_pixel ? foreground : background);
            offset += BYTES_PER_LINE;
        }
    }
}

void video_select_plane(int plane)
{
    select_plane_mask(1 << plane);
}

int video_inner_plane(int x)
{
    return (VIDEO_BORDER_LEFT + x) & 3;
}

void video_put_inner_pixel(int x, int y, byte color)
{
    vram_write((VIDEO_BORDER_TOP + y) * BYTES_PER_LINE + (VIDEO_BORDER_LEFT + x) / PIXELS_PER_PLANE_BYTE, color);
}
