#include "c64.h"

#define TYPEAHEAD_CAPACITY 10
#define ASCII_BACKSPACE 8
#define ASCII_RETURN 13
#define ASCII_ESCAPE 27
#define EXTENDED_KEY_PREFIX 0xE0
#define SCAN_HOME 0x47
#define SCAN_UP 0x48
#define SCAN_LEFT 0x4B
#define SCAN_RIGHT 0x4D
#define SCAN_END 0x4F
#define SCAN_DOWN 0x50
#define SCAN_INSERT 0x52
#define SCAN_DELETE 0x53
#define SCAN_DIGIT_1 0x02
#define SCAN_DIGIT_9 0x0A
#define SCAN_DIGIT_0 0x0B
#define SCAN_ALT_DIGIT_1 0x78
#define COLOR_DIGIT_KEYS 8
#define KEYBOARD_DATA_PORT 0x60
#define SHIFT_FLAG_CONTROL 0x04

static byte typeahead[TYPEAHEAD_CAPACITY];
static int typeahead_count;
static byte last_scan_code;

static const byte control_digit_colors[COLOR_DIGIT_KEYS] = {144, 5, 28, 159, 156, 30, 31, 158};
static const byte commodore_digit_colors[COLOR_DIGIT_KEYS] = {129, 149, 150, 151, 152, 153, 154, 155};

static byte translate_extended_key(byte scan_code)
{
    if (scan_code >= SCAN_ALT_DIGIT_1 && scan_code < SCAN_ALT_DIGIT_1 + COLOR_DIGIT_KEYS)
        return commodore_digit_colors[scan_code - SCAN_ALT_DIGIT_1];
    switch (scan_code) {
    case SCAN_HOME:
        return PETSCII_HOME;
    case SCAN_END:
        return PETSCII_CLEAR;
    case SCAN_UP:
        return PETSCII_UP;
    case SCAN_DOWN:
        return PETSCII_DOWN;
    case SCAN_LEFT:
        return PETSCII_LEFT;
    case SCAN_RIGHT:
        return PETSCII_RIGHT;
    case SCAN_INSERT:
        return PETSCII_INSERT;
    case SCAN_DELETE:
        return PETSCII_DELETE;
    }
    return 0;
}

static byte translate_key(word key)
{
    byte ascii = key & 0xFF;
    byte scan_code = key >> 8;
    if (ascii == 0 || (ascii == EXTENDED_KEY_PREFIX && scan_code != 0))
        return translate_extended_key(scan_code);
    if (ascii == ASCII_RETURN)
        return PETSCII_RETURN;
    if (ascii == ASCII_BACKSPACE)
        return PETSCII_DELETE;
    if (ascii == ASCII_ESCAPE)
        return PETSCII_STOP;
    if (ascii >= 'a' && ascii <= 'z')
        return ascii - 'a' + 'A';
    if (ascii >= ' ' && ascii < 127)
        return ascii;
    return 0;
}

static void remember_key(byte key)
{
    if (key && typeahead_count < TYPEAHEAD_CAPACITY)
        typeahead[typeahead_count++] = key;
}

static byte take_remembered_key(void)
{
    byte key = typeahead[0];
    typeahead_count--;
    memmove(typeahead, typeahead + 1, typeahead_count);
    return key;
}

int editor_stop_pressed(void)
{
    while (keyboard_key_waiting()) {
        byte key = translate_key(keyboard_read_key());
        if (key == PETSCII_STOP)
            return 1;
        remember_key(key);
    }
    return 0;
}

static byte control_digit_pressed(void)
{
    byte scan_code = port_read(KEYBOARD_DATA_PORT);
    int is_new_press = scan_code != last_scan_code;
    last_scan_code = scan_code;
    if (!is_new_press || !(keyboard_shift_flags() & SHIFT_FLAG_CONTROL))
        return 0;
    if (scan_code >= SCAN_DIGIT_1 && scan_code < SCAN_DIGIT_1 + COLOR_DIGIT_KEYS)
        return control_digit_colors[scan_code - SCAN_DIGIT_1];
    if (scan_code == SCAN_DIGIT_9)
        return PETSCII_REVERSE_ON;
    if (scan_code == SCAN_DIGIT_0)
        return PETSCII_REVERSE_OFF;
    return 0;
}

byte editor_take_key(void)
{
    if (typeahead_count)
        return take_remembered_key();
    while (keyboard_key_waiting()) {
        byte key = translate_key(keyboard_read_key());
        if (key)
            return key;
    }
    return 0;
}

static byte wait_for_key(void)
{
    for (;;) {
        byte color_key;
        sid_update(timer_clock());
        if (typeahead_count)
            return take_remembered_key();
        color_key = control_digit_pressed();
        if (color_key)
            return color_key;
        if (keyboard_key_waiting()) {
            byte key = translate_key(keyboard_read_key());
            if (key)
                return key;
            continue;
        }
        screen_blink_cursor();
        screen_refresh();
        cpu_idle();
    }
}

void editor_read_line(byte *buffer, int from_cursor)
{
    int start_cell = from_cursor ? screen_cursor_cell() : -1;
    byte key;
    screen_show_cursor(1);
    for (;;) {
        screen_refresh();
        key = wait_for_key();
        if (key == PETSCII_RETURN)
            break;
        if (key != PETSCII_STOP)
            screen_put(key);
        screen_show_cursor(1);
    }
    screen_show_cursor(0);
    screen_take_line(buffer, start_cell);
    screen_refresh();
}
