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

static byte typeahead[TYPEAHEAD_CAPACITY];
static int typeahead_count;

static byte translate_extended_key(byte scan_code)
{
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

static byte wait_for_key(void)
{
    for (;;) {
        if (typeahead_count)
            return take_remembered_key();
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
