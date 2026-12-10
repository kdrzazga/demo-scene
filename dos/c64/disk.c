#include "c64.h"

#define PARAGRAPH_SHIFT 4
#define PARAGRAPH_MASK 0x0F

const char disk_header[] = "\x12\"C64 EMU DISK    \" 00 2A";

byte disk_read_byte(unsigned offset)
{
    byte value;
    word segment = DISK_SEGMENT + (offset >> PARAGRAPH_SHIFT);
    unsigned offset_in_paragraph = offset & PARAGRAPH_MASK;
    __asm__ volatile ("pushw %%es\n\tmovw %2, %%es\n\tmovb %%es:(%1), %0\n\tpopw %%es"
                      : "=q"(value) : "r"(offset_in_paragraph), "r"(segment) : "memory");
    return value;
}

int disk_has_file(unsigned offset)
{
    return disk_read_byte(offset) != 0;
}

unsigned disk_read_text(unsigned offset, byte *buffer)
{
    int length = 0;
    byte character;
    while ((character = disk_read_byte(offset++)) != 0)
        if (length < LINE_CAPACITY - 1)
            buffer[length++] = character;
    buffer[length] = 0;
    return offset;
}
