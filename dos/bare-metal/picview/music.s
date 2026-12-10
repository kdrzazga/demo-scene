.equ MUSIC_TIMER_VECTOR, 0x08 * 4
.equ MUSIC_PIT_CHANNEL0_PORT, 0x40
.equ MUSIC_PIT_CHANNEL0_SQUARE_WAVE, 0x36
.equ MUSIC_FAST_TIMER_DIVISOR, 16384
.equ MUSIC_BIOS_TICK_MASK, 3
.equ MUSIC_EIGHTH_TICKS, 24
.equ MUSIC_GAP_TICKS, 1
.equ MUSIC_INTERRUPT_CONTROLLER_PORT, 0x20
.equ MUSIC_END_OF_INTERRUPT, 0x20

.equ NOCTURNE_BB4, 2560
.equ NOCTURNE_C5, 2280
.equ NOCTURNE_D5, 2032
.equ NOCTURNE_EB5, 1918
.equ NOCTURNE_F5, 1708
.equ NOCTURNE_G5, 1522
.equ NOCTURNE_AB5, 1437
.equ NOCTURNE_BB5, 1280
.equ NOCTURNE_C6, 1140
.equ NOCTURNE_REST, 0

music_start:
    pusha
    pushw %es
    movw $nocturne_notes, music_position
    movw $1, music_ticks_left
    movb $0, music_timer_divider
    xorw %ax, %ax
    movw %ax, %es
    cli
    movw %es:MUSIC_TIMER_VECTOR, %ax
    movw %ax, music_old_timer_vector
    movw %es:MUSIC_TIMER_VECTOR + 2, %ax
    movw %ax, music_old_timer_vector + 2
    movw $music_timer_handler, %es:MUSIC_TIMER_VECTOR
    movw %cs, %es:MUSIC_TIMER_VECTOR + 2
    movw $MUSIC_FAST_TIMER_DIVISOR, %ax
    call music_set_timer_divisor
    sti
    popw %es
    popa
    ret

music_stop:
    pusha
    pushw %es
    xorw %ax, %ax
    movw %ax, %es
    cli
    call music_set_timer_divisor
    movw music_old_timer_vector, %ax
    movw %ax, %es:MUSIC_TIMER_VECTOR
    movw music_old_timer_vector + 2, %ax
    movw %ax, %es:MUSIC_TIMER_VECTOR + 2
    sti
    call sound_stop
    popw %es
    popa
    ret

music_set_timer_divisor:
    pushw %ax
    movb $MUSIC_PIT_CHANNEL0_SQUARE_WAVE, %al
    outb %al, $SOUND_PIT_COMMAND_PORT
    popw %ax
    outb %al, $MUSIC_PIT_CHANNEL0_PORT
    movb %ah, %al
    outb %al, $MUSIC_PIT_CHANNEL0_PORT
    ret

music_timer_handler:
    pushw %ax
    pushw %bx
    pushw %si
    decw %cs:music_ticks_left
    jz music_next_note
    cmpw $MUSIC_GAP_TICKS, %cs:music_ticks_left
    jne music_stepped
    call music_speaker_off
    jmp music_stepped
music_next_note:
    movw %cs:music_position, %si
    movw %cs:SOUND_NOTE_FRAMES(%si), %ax
    testw %ax, %ax
    jnz music_note_known
    movw $nocturne_notes, %si
    movw %cs:SOUND_NOTE_FRAMES(%si), %ax
music_note_known:
    imulw $MUSIC_EIGHTH_TICKS, %ax, %ax
    movw %ax, %cs:music_ticks_left
    movw %cs:SOUND_NOTE_DIVISOR(%si), %bx
    addw $SOUND_NOTE_BYTES, %si
    movw %si, %cs:music_position
    testw %bx, %bx
    jz music_rest
    movb $SOUND_PIT_SQUARE_WAVE, %al
    outb %al, $SOUND_PIT_COMMAND_PORT
    movb %bl, %al
    outb %al, $SOUND_PIT_SPEAKER_PORT
    movb %bh, %al
    outb %al, $SOUND_PIT_SPEAKER_PORT
    inb $SOUND_SPEAKER_PORT, %al
    orb $SOUND_SPEAKER_ENABLE_BITS, %al
    outb %al, $SOUND_SPEAKER_PORT
    jmp music_stepped
music_rest:
    call music_speaker_off
music_stepped:
    incb %cs:music_timer_divider
    testb $MUSIC_BIOS_TICK_MASK, %cs:music_timer_divider
    jnz music_acknowledge
    popw %si
    popw %bx
    popw %ax
    ljmp *%cs:music_old_timer_vector
music_acknowledge:
    movb $MUSIC_END_OF_INTERRUPT, %al
    outb %al, $MUSIC_INTERRUPT_CONTROLLER_PORT
    popw %si
    popw %bx
    popw %ax
    iret

music_speaker_off:
    inb $SOUND_SPEAKER_PORT, %al
    andb $~SOUND_SPEAKER_ENABLE_BITS, %al
    outb %al, $SOUND_SPEAKER_PORT
    ret

music_timer_divider:        .byte 0

.p2align 1
music_old_timer_vector:     .word 0, 0
music_position:             .word 0
music_ticks_left:           .word 0
nocturne_notes:
    .word NOCTURNE_BB4, 1
    .word NOCTURNE_G5, 4, NOCTURNE_F5, 1, NOCTURNE_G5, 1, NOCTURNE_F5, 3, NOCTURNE_EB5, 2, NOCTURNE_BB4, 1
    .word NOCTURNE_G5, 2, NOCTURNE_C5, 1, NOCTURNE_C6, 2, NOCTURNE_G5, 1, NOCTURNE_BB5, 3, NOCTURNE_AB5, 2, NOCTURNE_G5, 1
    .word NOCTURNE_F5, 3, NOCTURNE_G5, 1, NOCTURNE_D5, 2, NOCTURNE_EB5, 3, NOCTURNE_C5, 2, NOCTURNE_BB4, 1
    .word NOCTURNE_BB4, 2, NOCTURNE_BB5, 1, NOCTURNE_AB5, 2, NOCTURNE_G5, 1, NOCTURNE_F5, 1, NOCTURNE_G5, 1, NOCTURNE_C5, 1, NOCTURNE_D5, 1, NOCTURNE_EB5, 1, NOCTURNE_BB4, 1
    .word NOCTURNE_G5, 4, NOCTURNE_F5, 1, NOCTURNE_G5, 1, NOCTURNE_F5, 3, NOCTURNE_EB5, 2, NOCTURNE_BB4, 1
    .word NOCTURNE_G5, 2, NOCTURNE_C5, 1, NOCTURNE_C6, 2, NOCTURNE_G5, 1, NOCTURNE_BB5, 3, NOCTURNE_AB5, 2, NOCTURNE_G5, 1
    .word NOCTURNE_F5, 3, NOCTURNE_G5, 1, NOCTURNE_D5, 2, NOCTURNE_EB5, 3, NOCTURNE_C5, 2, NOCTURNE_BB4, 1
    .word NOCTURNE_D5, 1, NOCTURNE_EB5, 1, NOCTURNE_F5, 1, NOCTURNE_EB5, 6, NOCTURNE_REST, 3
    .word 0, 0
