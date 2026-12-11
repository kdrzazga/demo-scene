#include "c64.h"

#define RAM_SIZE 65536
#define SCREEN_RAM 1024
#define COLOR_RAM 55296
#define TEXT_COLOR_ADDRESS 646
#define SPRITE_POINTERS 2040
#define VIC_BASE 53248
#define VIC_REGISTER_COUNT 47
#define VIC_SPRITE_X_HIGH_BITS 0x10
#define VIC_SPRITE_ENABLE 0x15
#define VIC_SPRITE_Y_EXPAND 0x17
#define VIC_SPRITE_X_EXPAND 0x1D
#define VIC_BORDER_COLOR 0x20
#define VIC_BACKGROUND_COLOR 0x21
#define VIC_SPRITE_COLORS 0x27
#define VIC_CONTROL_1 0x11
#define VIC_CONTROL_2 0x16
#define VIC_MEMORY_POINTERS 0x18
#define BITMAP_MODE_BIT 0x20
#define MULTICOLOR_MODE_BIT 0x10
#define BITMAP_UPPER_HALF_BIT 0x08
#define SCREEN_MATRIX_SHIFT 4
#define DEFAULT_CONTROL_1 0x1B
#define DEFAULT_CONTROL_2 0xC8
#define DEFAULT_MEMORY_POINTERS 0x15
#define CIA2_PORT_A 0xDD00
#define VIC_BANK_BITS 0x03
#define VIC_BANK_SIZE 0x4000
#define SCREEN_MATRIX_SIZE 0x0400
#define BITMAP_HALF_SIZE 0x2000
#define BITMAP_SIZE 8000
#define VIDEO_PLANES 4
#define MULTICOLOR_PAIR_BITS 0x06
#define MULTICOLOR_FIRST_PAIR_SHIFT 6
#define MULTICOLOR_PAIR_MASK 0x03
#define HIRES_FIRST_BIT_SHIFT 7
#define CELL_BACKGROUND 0
#define CELL_SCREEN_HIGH_NIBBLE 1
#define CELL_SCREEN_LOW_NIBBLE 2
#define CELL_COLOR_RAM 3
#define CELL_COLOR_COUNT 4
#define SPRITE_COUNT 8
#define SPRITE_WIDTH 24
#define SPRITE_HEIGHT 21
#define SPRITE_BYTES 63
#define SPRITE_BYTES_PER_ROW 3
#define SPRITE_BLOCK_SIZE 64
#define SPRITE_X_ORIGIN 24
#define SPRITE_Y_ORIGIN 50
#define CELL_PIXELS 8
#define COLOR_MASK 0x0F
#define C64_COLORS 16
#define BLINK_TICKS 6
#define SPACE 32
#define REVERSE_BIT 0x80
#define BLUE 6
#define LIGHT_BLUE 14

typedef struct {
    int left;
    int top;
    int width;
    int height;
    int visible;
} SpriteArea;

extern const byte charset[];

static const byte color_control_codes[C64_COLORS] = {
    144, 5, 28, 159, 156, 30, 31, 158, 129, 149, 150, 151, 152, 153, 154, 155
};

static byte screen_codes[SCREEN_CELLS];
static byte color_ram[SCREEN_CELLS];
static byte cell_dirty[SCREEN_CELLS];
static byte row_continues[SCREEN_ROWS];
static byte vic_registers[VIC_REGISTER_COUNT];
static SpriteArea drawn_sprites[SPRITE_COUNT];
static byte border_color;
static byte background_color;
static byte text_color;
static int cursor_column;
static int cursor_row;
static int reverse_mode;
static int cursor_enabled;
static int cursor_phase;
static unsigned blink_started;
static int display_dirty;
static int border_dirty;
static int sprites_dirty;
static int editor_screen_shown = 1;
static int custom_display_dirty;

static byte petscii_to_screen(byte code)
{
    if (code < 64)
        return code;
    if (code < 96)
        return code - 64;
    if (code < 128)
        return code - 32;
    if (code < 192)
        return code - 64;
    if (code < 255)
        return code - 128;
    return 94;
}

static byte screen_to_petscii(byte code)
{
    code &= ~REVERSE_BIT;
    if (code < 32)
        return code + 64;
    if (code < 64)
        return code;
    if (code < 96)
        return code + 32;
    return code + 64;
}

int screen_cursor_cell(void)
{
    return cursor_row * SCREEN_COLUMNS + cursor_column;
}

int screen_column(void)
{
    return cursor_column;
}

static void mark_cell(int cell)
{
    cell_dirty[cell] = 1;
    display_dirty = 1;
}

static void mark_all_cells(void)
{
    memset(cell_dirty, 1, SCREEN_CELLS);
    display_dirty = 1;
}

static void place_cursor(int column, int row)
{
    mark_cell(screen_cursor_cell());
    cursor_column = column;
    cursor_row = row;
    mark_cell(screen_cursor_cell());
}

static void place_cursor_at_cell(int cell)
{
    place_cursor(cell % SCREEN_COLUMNS, cell / SCREEN_COLUMNS);
}

static int is_continuation_row(int row)
{
    return row > 0 && row_continues[row - 1];
}

static int logical_line_first_row(int row)
{
    while (is_continuation_row(row))
        row--;
    return row;
}

static int logical_line_last_row(int row)
{
    while (row < SCREEN_ROWS - 1 && row_continues[row])
        row++;
    return row;
}

static void scroll_up(void)
{
    int last_row_start = SCREEN_CELLS - SCREEN_COLUMNS;
    memmove(screen_codes, screen_codes + SCREEN_COLUMNS, last_row_start);
    memmove(color_ram, color_ram + SCREEN_COLUMNS, last_row_start);
    memset(screen_codes + last_row_start, SPACE, SCREEN_COLUMNS);
    memset(color_ram + last_row_start, text_color, SCREEN_COLUMNS);
    memmove(row_continues, row_continues + 1, SCREEN_ROWS - 1);
    row_continues[SCREEN_ROWS - 1] = 0;
    mark_all_cells();
}

static void move_down(int column)
{
    if (cursor_row < SCREEN_ROWS - 1) {
        place_cursor(column, cursor_row + 1);
        return;
    }
    scroll_up();
    place_cursor(column, SCREEN_ROWS - 1);
}

static void advance_after_print(void)
{
    int links_next_row;
    if (cursor_column < SCREEN_COLUMNS - 1) {
        place_cursor(cursor_column + 1, cursor_row);
        return;
    }
    links_next_row = !is_continuation_row(cursor_row);
    move_down(0);
    if (links_next_row)
        row_continues[cursor_row - 1] = 1;
}

static void carriage_return(void)
{
    reverse_mode = 0;
    place_cursor(0, logical_line_last_row(cursor_row));
    move_down(0);
}

static void move_right(void)
{
    if (cursor_column < SCREEN_COLUMNS - 1)
        place_cursor(cursor_column + 1, cursor_row);
    else
        move_down(0);
}

static void move_left(void)
{
    if (cursor_column > 0)
        place_cursor(cursor_column - 1, cursor_row);
    else if (cursor_row > 0)
        place_cursor(SCREEN_COLUMNS - 1, cursor_row - 1);
}

static void move_up(void)
{
    if (cursor_row > 0)
        place_cursor(cursor_column, cursor_row - 1);
}

static void clear_screen(void)
{
    memset(screen_codes, SPACE, SCREEN_CELLS);
    memset(color_ram, text_color, SCREEN_CELLS);
    memset(row_continues, 0, SCREEN_ROWS);
    mark_all_cells();
    place_cursor(0, 0);
}

static int logical_line_end_cell(void)
{
    return (logical_line_last_row(cursor_row) + 1) * SCREEN_COLUMNS;
}

static void delete_character(void)
{
    int line_start = logical_line_first_row(cursor_row) * SCREEN_COLUMNS;
    int line_end = logical_line_end_cell();
    int cell = screen_cursor_cell();
    int index;
    if (cell == line_start)
        return;
    for (index = cell - 1; index < line_end - 1; index++) {
        screen_codes[index] = screen_codes[index + 1];
        color_ram[index] = color_ram[index + 1];
        mark_cell(index);
    }
    screen_codes[line_end - 1] = SPACE;
    mark_cell(line_end - 1);
    place_cursor_at_cell(cell - 1);
}

static void insert_character(void)
{
    int line_end = logical_line_end_cell();
    int cell = screen_cursor_cell();
    int index;
    for (index = line_end - 1; index > cell; index--) {
        screen_codes[index] = screen_codes[index - 1];
        color_ram[index] = color_ram[index - 1];
        mark_cell(index);
    }
    screen_codes[cell] = SPACE;
    color_ram[cell] = text_color;
    mark_cell(cell);
}

static void set_text_color(byte color)
{
    text_color = color & COLOR_MASK;
    ram_write(TEXT_COLOR_ADDRESS, text_color);
}

static void put_screen_code(byte code)
{
    int cell = screen_cursor_cell();
    screen_codes[cell] = reverse_mode ? code | REVERSE_BIT : code;
    color_ram[cell] = text_color;
    mark_cell(cell);
    advance_after_print();
}

static int apply_color_code(byte code)
{
    int color;
    for (color = 0; color < C64_COLORS; color++) {
        if (color_control_codes[color] == code) {
            set_text_color(color);
            return 1;
        }
    }
    return 0;
}

void screen_put(byte code)
{
    switch (code) {
    case PETSCII_RETURN:
    case PETSCII_SHIFT_RETURN:
        carriage_return();
        return;
    case PETSCII_CLEAR:
        clear_screen();
        return;
    case PETSCII_HOME:
        place_cursor(0, 0);
        return;
    case PETSCII_DOWN:
        move_down(cursor_column);
        return;
    case PETSCII_UP:
        move_up();
        return;
    case PETSCII_RIGHT:
        move_right();
        return;
    case PETSCII_LEFT:
        move_left();
        return;
    case PETSCII_REVERSE_ON:
        reverse_mode = 1;
        return;
    case PETSCII_REVERSE_OFF:
        reverse_mode = 0;
        return;
    case PETSCII_DELETE:
        delete_character();
        return;
    case PETSCII_INSERT:
        insert_character();
        return;
    }
    if (apply_color_code(code))
        return;
    if ((code >= 32 && code < 128) || code >= 160)
        put_screen_code(petscii_to_screen(code));
}

void screen_print(const char *text)
{
    while (*text)
        screen_put((byte)*text++);
}

void screen_take_line(byte *buffer, int start_cell)
{
    int line_start = logical_line_first_row(cursor_row) * SCREEN_COLUMNS;
    int line_end = logical_line_end_cell();
    int length = 0;
    int cell;
    if (start_cell > line_start && start_cell < line_end)
        line_start = start_cell;
    for (cell = line_start; cell < line_end && length < LINE_CAPACITY - 1; cell++)
        buffer[length++] = screen_to_petscii(screen_codes[cell]);
    while (length > 0 && buffer[length - 1] == SPACE)
        length--;
    buffer[length] = 0;
    carriage_return();
}

void screen_show_cursor(int enabled)
{
    cursor_enabled = enabled;
    cursor_phase = 1;
    blink_started = timer_ticks();
    mark_cell(screen_cursor_cell());
}

void screen_blink_cursor(void)
{
    unsigned now;
    if (!cursor_enabled)
        return;
    now = timer_ticks();
    if (now - blink_started < BLINK_TICKS)
        return;
    blink_started = now;
    cursor_phase = !cursor_phase;
    mark_cell(screen_cursor_cell());
}

static void mark_inner_area(const SpriteArea *area)
{
    int left = area->left < 0 ? 0 : area->left;
    int top = area->top < 0 ? 0 : area->top;
    int right = area->left + area->width;
    int bottom = area->top + area->height;
    int row;
    int column;
    if (right > VIDEO_INNER_WIDTH)
        right = VIDEO_INNER_WIDTH;
    if (bottom > VIDEO_INNER_HEIGHT)
        bottom = VIDEO_INNER_HEIGHT;
    if (left >= right || top >= bottom)
        return;
    for (row = top / CELL_PIXELS; row <= (bottom - 1) / CELL_PIXELS; row++)
        for (column = left / CELL_PIXELS; column <= (right - 1) / CELL_PIXELS; column++)
            mark_cell(row * SCREEN_COLUMNS + column);
}

static void sprites_changed(void)
{
    int sprite;
    for (sprite = 0; sprite < SPRITE_COUNT; sprite++)
        if (drawn_sprites[sprite].visible)
            mark_inner_area(&drawn_sprites[sprite]);
    sprites_dirty = 1;
    display_dirty = 1;
}

static int sprite_enabled(int sprite)
{
    return vic_registers[VIC_SPRITE_ENABLE] >> sprite & 1;
}

static unsigned sprite_shape_address(int sprite)
{
    return ram_read(SPRITE_POINTERS + sprite) * SPRITE_BLOCK_SIZE;
}

static int touches_sprite_shape(unsigned address)
{
    int sprite;
    for (sprite = 0; sprite < SPRITE_COUNT; sprite++) {
        unsigned shape_address = sprite_shape_address(sprite);
        if (sprite_enabled(sprite) && address >= shape_address && address < shape_address + SPRITE_BYTES)
            return 1;
    }
    return 0;
}

static void plot_sprite_pixel(int x, int y, int plane, byte color)
{
    if (x < 0 || x >= VIDEO_INNER_WIDTH || y < 0 || y >= VIDEO_INNER_HEIGHT)
        return;
    if (video_inner_plane(x) != plane)
        return;
    video_put_inner_pixel(x, y, color);
}

static void draw_sprite(int sprite)
{
    byte shape[SPRITE_BYTES];
    SpriteArea *area = &drawn_sprites[sprite];
    unsigned shape_address = sprite_shape_address(sprite);
    int x_scale = (vic_registers[VIC_SPRITE_X_EXPAND] >> sprite & 1) + 1;
    int y_scale = (vic_registers[VIC_SPRITE_Y_EXPAND] >> sprite & 1) + 1;
    byte color = vic_registers[VIC_SPRITE_COLORS + sprite] & COLOR_MASK;
    int index;
    int plane;
    int row;
    int column;
    int repeat_x;
    int repeat_y;
    for (index = 0; index < SPRITE_BYTES; index++)
        shape[index] = ram_read(shape_address + index);
    area->left = vic_registers[sprite * 2] + ((vic_registers[VIC_SPRITE_X_HIGH_BITS] >> sprite & 1) << 8) - SPRITE_X_ORIGIN;
    area->top = vic_registers[sprite * 2 + 1] - SPRITE_Y_ORIGIN;
    area->width = SPRITE_WIDTH * x_scale;
    area->height = SPRITE_HEIGHT * y_scale;
    for (plane = 0; plane < 4; plane++) {
        video_select_plane(plane);
        for (row = 0; row < SPRITE_HEIGHT; row++) {
            for (column = 0; column < SPRITE_WIDTH; column++) {
                if (!(shape[row * SPRITE_BYTES_PER_ROW + column / 8] & 0x80 >> (column & 7)))
                    continue;
                for (repeat_y = 0; repeat_y < y_scale; repeat_y++)
                    for (repeat_x = 0; repeat_x < x_scale; repeat_x++)
                        plot_sprite_pixel(area->left + column * x_scale + repeat_x,
                                          area->top + row * y_scale + repeat_y, plane, color);
            }
        }
    }
}

static void draw_sprites(void)
{
    int sprite;
    for (sprite = SPRITE_COUNT - 1; sprite >= 0; sprite--) {
        drawn_sprites[sprite].visible = sprite_enabled(sprite);
        if (drawn_sprites[sprite].visible)
            draw_sprite(sprite);
    }
}

static unsigned vic_bank_base(void)
{
    return (VIC_BANK_BITS - (ram_read(CIA2_PORT_A) & VIC_BANK_BITS)) * VIC_BANK_SIZE;
}

static unsigned visible_screen_base(void)
{
    return vic_bank_base() + (vic_registers[VIC_MEMORY_POINTERS] >> SCREEN_MATRIX_SHIFT) * SCREEN_MATRIX_SIZE;
}

static unsigned visible_bitmap_base(void)
{
    return vic_bank_base() + (vic_registers[VIC_MEMORY_POINTERS] & BITMAP_UPPER_HALF_BIT ? BITMAP_HALF_SIZE : 0);
}

static int bitmap_mode(void)
{
    return vic_registers[VIC_CONTROL_1] & BITMAP_MODE_BIT;
}

static int multicolor_mode(void)
{
    return vic_registers[VIC_CONTROL_2] & MULTICOLOR_MODE_BIT;
}

static int shows_editor_screen(void)
{
    return !bitmap_mode() && visible_screen_base() == SCREEN_RAM;
}

static int touches_custom_display(unsigned address)
{
    unsigned screen = visible_screen_base();
    unsigned bitmap;
    if (address >= screen && address < screen + SCREEN_CELLS)
        return 1;
    if (!bitmap_mode())
        return 0;
    bitmap = visible_bitmap_base();
    return address >= bitmap && address < bitmap + BITMAP_SIZE;
}

static byte bitmap_pixel_color(byte bits, int pixel, const byte *cell_colors, int multicolor)
{
    if (multicolor)
        return cell_colors[bits >> (MULTICOLOR_FIRST_PAIR_SHIFT - (pixel & MULTICOLOR_PAIR_BITS)) & MULTICOLOR_PAIR_MASK];
    return bits >> (HIRES_FIRST_BIT_SHIFT - pixel) & 1 ? cell_colors[CELL_SCREEN_HIGH_NIBBLE] : cell_colors[CELL_SCREEN_LOW_NIBBLE];
}

static void draw_bitmap_cell(unsigned bitmap, int cell, byte screen_colors, int plane, int multicolor)
{
    byte cell_colors[CELL_COLOR_COUNT];
    int left = cell % SCREEN_COLUMNS * CELL_PIXELS;
    int top = cell / SCREEN_COLUMNS * CELL_PIXELS;
    int first_pixel = (plane - video_inner_plane(left)) & (VIDEO_PLANES - 1);
    int line;
    int pixel;
    cell_colors[CELL_BACKGROUND] = background_color;
    cell_colors[CELL_SCREEN_HIGH_NIBBLE] = screen_colors >> 4;
    cell_colors[CELL_SCREEN_LOW_NIBBLE] = screen_colors & COLOR_MASK;
    cell_colors[CELL_COLOR_RAM] = color_ram[cell];
    for (line = 0; line < CELL_PIXELS; line++) {
        byte bits = ram_read(bitmap + cell * CELL_PIXELS + line);
        for (pixel = first_pixel; pixel < CELL_PIXELS; pixel += VIDEO_PLANES)
            video_put_inner_pixel(left + pixel, top + line, bitmap_pixel_color(bits, pixel, cell_colors, multicolor));
    }
}

static void draw_bitmap_screen(void)
{
    unsigned bitmap = visible_bitmap_base();
    unsigned screen = visible_screen_base();
    int multicolor = multicolor_mode();
    int plane;
    int cell;
    for (plane = 0; plane < VIDEO_PLANES; plane++) {
        video_select_plane(plane);
        for (cell = 0; cell < SCREEN_CELLS; cell++)
            draw_bitmap_cell(bitmap, cell, ram_read(screen + cell), plane, multicolor);
    }
}

static void draw_text_screen_from_memory(void)
{
    unsigned screen = visible_screen_base();
    int cell;
    for (cell = 0; cell < SCREEN_CELLS; cell++) {
        byte code = ram_read(screen + cell);
        video_draw_cell(cell % SCREEN_COLUMNS, cell / SCREEN_COLUMNS, charset + (code & ~REVERSE_BIT) * CELL_PIXELS,
                        code & REVERSE_BIT ? 1 : 0, color_ram[cell], background_color);
    }
}

static void refresh_custom_display(void)
{
    if (border_dirty) {
        border_dirty = 0;
        video_fill(border_color);
        custom_display_dirty = 1;
    }
    display_dirty = 0;
    if (!custom_display_dirty)
        return;
    custom_display_dirty = 0;
    if (bitmap_mode())
        draw_bitmap_screen();
    else
        draw_text_screen_from_memory();
}

static void follow_display_mode(void)
{
    int editor_screen = shows_editor_screen();
    if (editor_screen == editor_screen_shown)
        return;
    editor_screen_shown = editor_screen;
    border_dirty = 1;
    custom_display_dirty = 1;
    sprites_dirty = 1;
    display_dirty = 1;
}

static void draw_cell(int cell)
{
    byte code = screen_codes[cell];
    int inverted = code & REVERSE_BIT ? 1 : 0;
    byte foreground = color_ram[cell];
    if (cursor_enabled && cursor_phase && cell == screen_cursor_cell()) {
        inverted = !inverted;
        foreground = text_color;
    }
    video_draw_cell(cell % SCREEN_COLUMNS, cell / SCREEN_COLUMNS,
                    charset + (code & ~REVERSE_BIT) * CELL_PIXELS, inverted, foreground, background_color);
}

void screen_refresh(void)
{
    int sprites_need_drawing;
    int cell;
    follow_display_mode();
    if (!editor_screen_shown) {
        refresh_custom_display();
        return;
    }
    if (!display_dirty)
        return;
    display_dirty = 0;
    if (border_dirty) {
        border_dirty = 0;
        video_fill(border_color);
        memset(cell_dirty, 1, SCREEN_CELLS);
    }
    sprites_need_drawing = sprites_dirty;
    sprites_dirty = 0;
    for (cell = 0; cell < SCREEN_CELLS; cell++) {
        if (cell_dirty[cell]) {
            cell_dirty[cell] = 0;
            draw_cell(cell);
            sprites_need_drawing = 1;
        }
    }
    if (sprites_need_drawing)
        draw_sprites();
}

static void poke_vic_register(unsigned index, byte value)
{
    vic_registers[index] = value;
    custom_display_dirty = 1;
    if (index == VIC_BORDER_COLOR) {
        border_color = value & COLOR_MASK;
        border_dirty = 1;
        display_dirty = 1;
    } else if (index == VIC_BACKGROUND_COLOR) {
        background_color = value & COLOR_MASK;
        mark_all_cells();
    } else {
        sprites_changed();
    }
}

void machine_poke(unsigned address, byte value)
{
    ram_write(address, value);
    if (!editor_screen_shown && touches_custom_display(address))
        custom_display_dirty = 1;
    if (address >= SCREEN_RAM && address < SCREEN_RAM + SCREEN_CELLS) {
        screen_codes[address - SCREEN_RAM] = value;
        mark_cell(address - SCREEN_RAM);
    } else if (address >= COLOR_RAM && address < COLOR_RAM + SCREEN_CELLS) {
        color_ram[address - COLOR_RAM] = value & COLOR_MASK;
        mark_cell(address - COLOR_RAM);
        custom_display_dirty = 1;
    } else if (address == CIA2_PORT_A) {
        custom_display_dirty = 1;
    } else if (address == TEXT_COLOR_ADDRESS) {
        text_color = value & COLOR_MASK;
    } else if (address >= VIC_BASE && address < VIC_BASE + VIC_REGISTER_COUNT) {
        poke_vic_register(address - VIC_BASE, value);
    } else if (address >= SPRITE_POINTERS && address < SPRITE_POINTERS + SPRITE_COUNT) {
        sprites_changed();
    } else if (touches_sprite_shape(address)) {
        sprites_changed();
    } else if (address >= SID_BASE && address < SID_BASE + SID_REGISTER_COUNT) {
        sid_write(address - SID_BASE, value);
    }
}

byte machine_peek(unsigned address)
{
    if (address >= SID_BASE && address < SID_BASE + SID_REGISTER_COUNT)
        return sid_read(address - SID_BASE);
    return ram_read(address);
}

static void set_vic_register(unsigned index, byte value)
{
    poke_vic_register(index, value);
    ram_write(VIC_BASE + index, value);
}

static void select_text_screen_setup(void)
{
    set_vic_register(VIC_CONTROL_1, DEFAULT_CONTROL_1);
    set_vic_register(VIC_CONTROL_2, DEFAULT_CONTROL_2);
    set_vic_register(VIC_MEMORY_POINTERS, DEFAULT_MEMORY_POINTERS);
    ram_write(CIA2_PORT_A, (ram_read(CIA2_PORT_A) & ~VIC_BANK_BITS) | VIC_BANK_BITS);
}

void screen_restore_text_mode(void)
{
    if (shows_editor_screen())
        return;
    select_text_screen_setup();
    clear_screen();
}

void screen_init(void)
{
    unsigned address;
    for (address = 0; address < RAM_SIZE; address++)
        ram_write(address, 0);
    set_vic_register(VIC_BORDER_COLOR, LIGHT_BLUE);
    set_vic_register(VIC_BACKGROUND_COLOR, BLUE);
    select_text_screen_setup();
    set_text_color(LIGHT_BLUE);
    clear_screen();
    screen_refresh();
}
