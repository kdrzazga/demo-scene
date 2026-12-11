#ifndef C64_H
#define C64_H

typedef unsigned char byte;
typedef unsigned short word;
typedef unsigned jmp_buf[6];

#define SCREEN_COLUMNS 40
#define SCREEN_ROWS 25
#define SCREEN_CELLS 1000
#define LINE_CAPACITY 88
#define DISK_SEGMENT 0x3000
#define DISK_BINARY_MARKER 0x01
#define SID_BASE 0xD400
#define SID_REGISTER_COUNT 0x1D

#define VIDEO_BORDER_LEFT 20
#define VIDEO_BORDER_TOP 20
#define VIDEO_INNER_WIDTH 320
#define VIDEO_INNER_HEIGHT 200

enum petscii_code {
    PETSCII_STOP = 3,
    PETSCII_RETURN = 13,
    PETSCII_DOWN = 17,
    PETSCII_REVERSE_ON = 18,
    PETSCII_HOME = 19,
    PETSCII_DELETE = 20,
    PETSCII_RIGHT = 29,
    PETSCII_SHIFT_RETURN = 141,
    PETSCII_UP = 145,
    PETSCII_REVERSE_OFF = 146,
    PETSCII_CLEAR = 147,
    PETSCII_INSERT = 148,
    PETSCII_LEFT = 157
};

void *memset(void *destination, int value, unsigned length);
void *memcpy(void *destination, const void *source, unsigned length);
void *memmove(void *destination, const void *source, unsigned length);
unsigned string_length(const char *text);
int setjmp(jmp_buf trap);
void longjmp(jmp_buf trap, int value);

void port_write(word port, byte value);
void port_write_word(word port, word value);
byte port_read(word port);
void vram_write(unsigned offset, byte value);
byte ram_read(unsigned address);
void ram_write(unsigned address, byte value);
void bios_set_video_mode(byte mode);
int keyboard_key_waiting(void);
word keyboard_read_key(void);
byte keyboard_shift_flags(void);
int bios_read_date(byte *date_bcd);
unsigned timer_ticks(void);
void timer_init(void);
unsigned timer_clock(void);
void cpu_idle(void);
void machine_reboot(void);

void video_init(void);
void video_fill(byte color);
void video_draw_cell(int column, int row, const byte *glyph, int inverted, byte foreground, byte background);
void video_select_plane(int plane);
int video_inner_plane(int x);
void video_put_inner_pixel(int x, int y, byte color);

void screen_init(void);
void screen_put(byte code);
void screen_print(const char *text);
void screen_refresh(void);
void screen_show_cursor(int enabled);
void screen_blink_cursor(void);
int screen_cursor_cell(void);
int screen_column(void);
void screen_take_line(byte *buffer, int start_cell);
void machine_poke(unsigned address, byte value);
byte machine_peek(unsigned address);
void screen_restore_text_mode(void);

int editor_stop_pressed(void);
byte editor_take_key(void);
void editor_read_line(byte *buffer, int from_cursor);

extern const char disk_header[];
byte disk_read_byte(unsigned offset);
int disk_has_file(unsigned offset);
unsigned disk_read_text(unsigned offset, byte *buffer);

void basic_run(void);
int basic_load_file(const byte *name, int name_length, int to_file_address, unsigned load_address, unsigned *end_address);

void sid_write(unsigned register_index, byte value);
byte sid_read(unsigned register_index);
void sid_update(unsigned now);
void sid_silence(void);

void cpu_call(unsigned address);
int cpu_run(unsigned instruction_budget);

#endif
