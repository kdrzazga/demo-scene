#include "c64.h"

void *memset(void *destination, int value, unsigned length)
{
    byte *target = destination;
    while (length--)
        *target++ = (byte)value;
    return destination;
}

void *memcpy(void *destination, const void *source, unsigned length)
{
    byte *target = destination;
    const byte *origin = source;
    while (length--)
        *target++ = *origin++;
    return destination;
}

void *memmove(void *destination, const void *source, unsigned length)
{
    byte *target = destination;
    const byte *origin = source;
    if (target <= origin)
        return memcpy(destination, source, length);
    target += length;
    origin += length;
    while (length--)
        *--target = *--origin;
    return destination;
}

unsigned string_length(const char *text)
{
    unsigned length = 0;
    while (text[length])
        length++;
    return length;
}

void port_write(word port, byte value)
{
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}

void port_write_word(word port, word value)
{
    __asm__ volatile ("outw %0, %1" : : "a"(value), "Nd"(port));
}

byte port_read(word port)
{
    byte value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

void vram_write(unsigned offset, byte value)
{
    __asm__ volatile ("movb %1, %%fs:(%0)" : : "r"(offset), "q"(value) : "memory");
}

byte ram_read(unsigned address)
{
    byte value;
    __asm__ volatile ("movb %%gs:(%1), %0" : "=q"(value) : "r"(address) : "memory");
    return value;
}

void ram_write(unsigned address, byte value)
{
    __asm__ volatile ("movb %1, %%gs:(%0)" : : "r"(address), "q"(value) : "memory");
}

void bios_set_video_mode(byte mode)
{
    unsigned function = mode;
    __asm__ volatile ("int $0x10" : "+a"(function) : : "ebx", "ecx", "edx", "esi", "edi", "cc", "memory");
}

int keyboard_key_waiting(void)
{
    unsigned function = 0x1100;
    byte empty;
    __asm__ volatile ("int $0x16\n\tsetz %1" : "+a"(function), "=q"(empty) : : "cc");
    return !empty;
}

word keyboard_read_key(void)
{
    unsigned function = 0x1000;
    __asm__ volatile ("int $0x16" : "+a"(function) : : "cc");
    return (word)function;
}

unsigned timer_ticks(void)
{
    unsigned function = 0;
    unsigned high;
    unsigned low;
    __asm__ volatile ("int $0x1a" : "+a"(function), "=c"(high), "=d"(low) : : "cc");
    return (high & 0xFFFF) << 16 | (low & 0xFFFF);
}

void cpu_idle(void)
{
    __asm__ volatile ("sti\n\thlt");
}
