.code16
.text

.equ DOS_PRINT_STRING, 0x09
.equ DOS_GET_VECTOR, 0x35
.equ DOS_SET_VECTOR, 0x25
.equ DOS_EXIT, 0x4C
.equ BIOS_WAIT_KEY, 0x00
.equ TIMER_INTERRUPT, 0x08
.equ PIT_CHANNEL0_PORT, 0x40
.equ PIT_SPEAKER_PORT, 0x42
.equ PIT_COMMAND_PORT, 0x43
.equ PIT_CHANNEL0_SQUARE_WAVE, 0x36
.equ PIT_SPEAKER_SQUARE_WAVE, 0xB6
.equ SPEAKER_PORT, 0x61
.equ SPEAKER_ENABLE_BITS, 3
.equ FAST_TIMER_DIVISOR, 16384
.equ NORMAL_TIMER_DIVISOR, 0
.equ DOS_TICK_MASK, 3
.equ SIXTEENTH_TICKS, 8
.equ GAP_TICKS, 1
.equ NOTE_DIVISOR, 0
.equ NOTE_LENGTH, 2
.equ NOTE_BYTES, 4
.equ INTERRUPT_CONTROLLER_PORT, 0x20
.equ END_OF_INTERRUPT, 0x20

.globl start
start:
    movw $title_text, %dx
    movb $DOS_PRINT_STRING, %ah
    int $0x21
    call player_start
    movb $BIOS_WAIT_KEY, %ah
    int $0x16
    call player_stop
    movw $goodbye_text, %dx
    movb $DOS_PRINT_STRING, %ah
    int $0x21
    movb $DOS_EXIT, %ah
    xorb %al, %al
    int $0x21

player_start:
    movw $nocturne_notes, note_position
    movw $1, ticks_left
    movb $DOS_GET_VECTOR, %ah
    movb $TIMER_INTERRUPT, %al
    int $0x21
    movw %bx, old_timer_vector
    movw %es, old_timer_vector + 2
    cli
    movw $timer_handler, %dx
    movb $DOS_SET_VECTOR, %ah
    movb $TIMER_INTERRUPT, %al
    int $0x21
    movw $FAST_TIMER_DIVISOR, %ax
    call set_timer_divisor
    sti
    ret

player_stop:
    cli
    movw $NORMAL_TIMER_DIVISOR, %ax
    call set_timer_divisor
    pushw %ds
    movw old_timer_vector, %dx
    movw old_timer_vector + 2, %ax
    movw %ax, %ds
    movb $DOS_SET_VECTOR, %ah
    movb $TIMER_INTERRUPT, %al
    int $0x21
    popw %ds
    sti
    call speaker_off
    ret

set_timer_divisor:
    pushw %ax
    movb $PIT_CHANNEL0_SQUARE_WAVE, %al
    outb %al, $PIT_COMMAND_PORT
    popw %ax
    outb %al, $PIT_CHANNEL0_PORT
    movb %ah, %al
    outb %al, $PIT_CHANNEL0_PORT
    ret

timer_handler:
    pushw %ax
    pushw %bx
    pushw %si
    decw %cs:ticks_left
    jz next_note
    cmpw $GAP_TICKS, %cs:ticks_left
    jne note_stepped
    call speaker_off
    jmp note_stepped
next_note:
    movw %cs:note_position, %si
    movw %cs:NOTE_LENGTH(%si), %ax
    testw %ax, %ax
    jnz note_known
    movw $nocturne_notes, %si
    movw %cs:NOTE_LENGTH(%si), %ax
note_known:
    imulw $SIXTEENTH_TICKS, %ax, %ax
    movw %ax, %cs:ticks_left
    movw %cs:NOTE_DIVISOR(%si), %bx
    addw $NOTE_BYTES, %si
    movw %si, %cs:note_position
    testw %bx, %bx
    jz rest_note
    movb $PIT_SPEAKER_SQUARE_WAVE, %al
    outb %al, $PIT_COMMAND_PORT
    movb %bl, %al
    outb %al, $PIT_SPEAKER_PORT
    movb %bh, %al
    outb %al, $PIT_SPEAKER_PORT
    inb $SPEAKER_PORT, %al
    orb $SPEAKER_ENABLE_BITS, %al
    outb %al, $SPEAKER_PORT
    jmp note_stepped
rest_note:
    call speaker_off
note_stepped:
    incb %cs:tick_divider
    testb $DOS_TICK_MASK, %cs:tick_divider
    jnz acknowledge_timer
    popw %si
    popw %bx
    popw %ax
    ljmp *%cs:old_timer_vector
acknowledge_timer:
    movb $END_OF_INTERRUPT, %al
    outb %al, $INTERRUPT_CONTROLLER_PORT
    popw %si
    popw %bx
    popw %ax
    iret

speaker_off:
    inb $SPEAKER_PORT, %al
    andb $~SPEAKER_ENABLE_BITS, %al
    outb %al, $SPEAKER_PORT
    ret

title_text:     .ascii "K&A+ PC SPEAKER PLAYER\r\n"
                .ascii "Fryderyk Chopin - Nocturne Op. 9 No. 2\r\n"
                .ascii "Press any key to stop.\r\n$"
goodbye_text:   .ascii "Bye!\r\n$"
tick_divider:   .byte 0

.p2align 1
old_timer_vector:   .word 0, 0
note_position:      .word 0
ticks_left:         .word 0

.include "../bare-metal/picview/nocturne.s"
