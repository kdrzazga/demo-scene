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

byte keyboard_shift_flags(void)
{
    unsigned function = 0x0200;
    __asm__ volatile ("int $0x16" : "+a"(function) : : "cc");
    return (byte)function;
}

int bios_read_date(byte *date_bcd)
{
    unsigned function = 0x0400;
    unsigned century_year = 0;
    unsigned month_day = 0;
    byte failed;
    __asm__ volatile ("clc\n\tint $0x1a\n\tsetc %2"
                      : "+a"(function), "+c"(century_year), "=q"(failed), "+d"(month_day) : : "cc");
    date_bcd[0] = century_year >> 8;
    date_bcd[1] = century_year;
    date_bcd[2] = month_day >> 8;
    date_bcd[3] = month_day;
    return !failed;
}

unsigned timer_ticks(void)
{
    unsigned function = 0;
    unsigned high;
    unsigned low;
    __asm__ volatile ("int $0x1a" : "+a"(function), "=c"(high), "=d"(low) : : "cc");
    return (high & 0xFFFF) << 16 | (low & 0xFFFF);
}

#define PIT_CHANNEL0_PORT 0x40
#define PIT_COMMAND_PORT 0x43
#define PIT_CHANNEL0_RATE_GENERATOR 0x34
#define PIT_CHANNEL0_LATCH 0x00
#define TIMER_CLOCK_WRAP_GLITCH 0x20000

static unsigned last_clock;

void timer_init(void)
{
    __asm__ volatile ("cli");
    port_write(PIT_COMMAND_PORT, PIT_CHANNEL0_RATE_GENERATOR);
    port_write(PIT_CHANNEL0_PORT, 0);
    port_write(PIT_CHANNEL0_PORT, 0);
    __asm__ volatile ("sti");
    last_clock = timer_clock();
}

static word pit_counter(void)
{
    byte low;
    byte high;
    port_write(PIT_COMMAND_PORT, PIT_CHANNEL0_LATCH);
    low = port_read(PIT_CHANNEL0_PORT);
    high = port_read(PIT_CHANNEL0_PORT);
    return (word)(high << 8 | low);
}

unsigned timer_clock(void)
{
    unsigned ticks_before;
    unsigned ticks_after;
    word counter;
    unsigned now;
    do {
        ticks_before = timer_ticks();
        counter = pit_counter();
        ticks_after = timer_ticks();
    } while (ticks_before != ticks_after);
    now = ticks_before << 16 | (word)(0xFFFF - counter);
    if ((int)(now - last_clock) < 0 && (int)(last_clock - now) < TIMER_CLOCK_WRAP_GLITCH)
        now = last_clock;
    last_clock = now;
    return now;
}

#define KEYBOARD_CONTROLLER_PORT 0x64
#define KEYBOARD_CONTROLLER_BUSY 0x02
#define KEYBOARD_CONTROLLER_RESET 0xFE

void machine_reboot(void)
{
    __asm__ volatile ("cli\n\t"
                      "pushw %%es\n\t"
                      "movw $0x40, %%ax\n\t"
                      "movw %%ax, %%es\n\t"
                      "movw $0x1234, %%es:0x72\n\t"
                      "popw %%es" : : : "eax", "memory");
    while (port_read(KEYBOARD_CONTROLLER_PORT) & KEYBOARD_CONTROLLER_BUSY)
        ;
    port_write(KEYBOARD_CONTROLLER_PORT, KEYBOARD_CONTROLLER_RESET);
    __asm__ volatile ("ljmp $0xFFFF, $0x0000");
}

void cpu_idle(void)
{
    __asm__ volatile ("sti\n\thlt");
}
