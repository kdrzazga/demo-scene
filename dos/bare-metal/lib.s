set_video_mode:
    pusha
    cmpb $0, cga_active
    je set_vga_mode
    movw $0x0004, %ax
    int $0x10
    movb $0x0B, %ah
    movw $CGA_BACKGROUND_SELECT | BLACK, %bx
    int $0x10
    movb $0x0B, %ah
    movw $CGA_PALETTE_SELECT | CGA_GREEN_RED_BROWN, %bx
    int $0x10
    jmp video_mode_set
set_vga_mode:
    movw $0x0013, %ax
    int $0x10
video_mode_set:
    popa
    ret

fill_rect:
    pusha
    movw %bx, %di
    shlw $8, %di
    shlw $6, %bx
    addw %bx, %di
    addw %ax, %di
    movb draw_color, %al
    cmpb $0, cga_active
    je fill_rect_row
    movw $cga_colors, %bx
    xlat
fill_rect_row:
    pushw %di
    pushw %cx
    rep stosb
    popw %cx
    popw %di
    addw $SCREEN_WIDTH, %di
    decw %dx
    jnz fill_rect_row
    popa
    ret

clear_back_buffer:
    xorw %di, %di
    xorl %eax, %eax
    movw $16000, %cx
    rep stosl
    ret

present_frame:
    call draw_clock
present_frame_without_clock:
    movw $VGA_STATUS_PORT, %dx
wait_retrace_end:
    inb %dx, %al
    testb $VERTICAL_RETRACE_BIT, %al
    jnz wait_retrace_end
wait_retrace_start:
    inb %dx, %al
    testb $VERTICAL_RETRACE_BIT, %al
    jz wait_retrace_start
    pushw %ds
    movw $BACK_SEGMENT, %ax
    movw %ax, %ds
    xorw %si, %si
    cmpb $0, %cs:cga_active
    jne copy_to_cga
    movw $VGA_SEGMENT, %ax
    movw %ax, %es
    xorw %di, %di
    movw $16000, %cx
    rep movsl
    jmp frame_copied
copy_to_cga:
    movw $CGA_SEGMENT, %ax
    movw %ax, %es
    pushw %bp
    xorw %bp, %bp
cga_copy_line:
    movw %bp, %di
    shrw $1, %di
    imulw $CGA_BYTES_PER_LINE, %di
    testw $1, %bp
    jz cga_line_address_known
    addw $CGA_ODD_LINES_OFFSET, %di
cga_line_address_known:
    movw $CGA_BYTES_PER_LINE, %cx
cga_pack_pixels:
    lodsb
    movb %al, %ah
    lodsb
    shlb $2, %ah
    orb %al, %ah
    lodsb
    shlb $2, %ah
    orb %al, %ah
    lodsb
    shlb $2, %ah
    orb %al, %ah
    movb %ah, %al
    stosb
    loop cga_pack_pixels
    incw %bp
    cmpw $SCREEN_HEIGHT, %bp
    jb cga_copy_line
    popw %bp
frame_copied:
    popw %ds
    movw $BACK_SEGMENT, %ax
    movw %ax, %es
    incw frame_count
    call sound_update
    ret

sound_play:
    movw %si, sound_effect
    call sound_next_note
    ret

sound_update:
    cmpw $0, sound_effect
    je sound_idle
    decw sound_frames_left
    jnz sound_idle
    call sound_next_note
sound_idle:
    ret

sound_next_note:
    pusha
    movw sound_effect, %si
    movw SOUND_NOTE_FRAMES(%si), %cx
    jcxz sound_finished
    movw %cx, sound_frames_left
    movw SOUND_NOTE_DIVISOR(%si), %bx
    addw $SOUND_NOTE_BYTES, %si
    movw %si, sound_effect
    testw %bx, %bx
    jz sound_rest
    movb $SOUND_PIT_SQUARE_WAVE, %al
    outb %al, $SOUND_PIT_COMMAND_PORT
    movb %bl, %al
    outb %al, $SOUND_PIT_SPEAKER_PORT
    movb %bh, %al
    outb %al, $SOUND_PIT_SPEAKER_PORT
    inb $SOUND_SPEAKER_PORT, %al
    orb $SOUND_SPEAKER_ENABLE_BITS, %al
    outb %al, $SOUND_SPEAKER_PORT
    popa
    ret
sound_finished:
    movw $0, sound_effect
sound_rest:
    inb $SOUND_SPEAKER_PORT, %al
    andb $~SOUND_SPEAKER_ENABLE_BITS, %al
    outb %al, $SOUND_SPEAKER_PORT
    popa
    ret

sound_stop:
    pusha
    movw $0, sound_effect
    jmp sound_rest

draw_clock:
    call read_clock
    movb $BLACK, draw_color
    movw $CLOCK_X, %ax
    movw $HUD_TEXT_Y, %bx
    movw $CLOCK_WIDTH, %cx
    movw $GLYPH_SIZE, %dx
    call fill_rect
    movb $LIGHT_CYAN, %cl
    movw $1, %dx
    movw $time_text, %si
    call print_at
    ret

read_clock:
    pusha
    movb $0x02, %ah
    int $0x1A
    jc clock_unavailable
    movw $time_text, %di
    movb %ch, %al
    call store_bcd
    movb %cl, %al
    call store_bcd
    movb %dh, %al
    call store_bcd
clock_unavailable:
    popa
    ret

store_bcd:
    movb %al, %ah
    shrb $4, %al
    addb $0x30, %al
    movb %al, (%di)
    andb $0x0F, %ah
    addb $0x30, %ah
    movb %ah, 1(%di)
    addw $3, %di
    ret

format_number:
    pusha
    movw $number_text + 4, %di
    movw $5, %cx
    movw $10, %bx
format_next_digit:
    xorw %dx, %dx
    divw %bx
    addb $0x30, %dl
    movb %dl, (%di)
    decw %di
    loop format_next_digit
    popa
    movw $number_text, %si
    ret

string_length:
    pushw %si
    xorw %cx, %cx
string_length_next:
    cmpb $0, (%si)
    je string_length_done
    incw %cx
    incw %si
    jmp string_length_next
string_length_done:
    popw %si
    ret

print_centered:
    pushw %cx
    call string_length
    movw %cx, %ax
    shlw $3, %ax
    imulw %dx, %ax
    negw %ax
    addw $SCREEN_WIDTH, %ax
    sarw $1, %ax
    popw %cx
    call print_at
    ret

print_at:
    movw %ax, text_x
    movw %bx, text_y
    movb %cl, draw_color
    movw %dx, text_scale
    call draw_string
    ret

draw_string:
    pusha
draw_string_next:
    lodsb
    testb %al, %al
    jz draw_string_done
    call draw_char
    movw text_scale, %ax
    shlw $3, %ax
    addw %ax, text_x
    jmp draw_string_next
draw_string_done:
    popa
    ret

draw_char:
    pusha
    xorb %ah, %ah
    shlw $3, %ax
    addw $font_copy, %ax
    movw %ax, %si
    movw $GLYPH_SIZE, %di
    call draw_bitmap_rows
    popa
    ret

draw_bitmap:
    movw %ax, text_x
    movw %bx, text_y
    movb %cl, draw_color
    movw %dx, text_scale
    call draw_bitmap_rows
    ret

draw_bitmap_rows:
    pusha
    movw text_y, %bx
    movw %di, %bp
bitmap_row:
    lodsb
    movb %al, glyph_bits
    movw text_x, %ax
    movw $8, %di
bitmap_column:
    shlb $1, glyph_bits
    jnc bitmap_gap
    movw text_scale, %cx
    movw %cx, %dx
    call fill_rect
bitmap_gap:
    addw text_scale, %ax
    decw %di
    jnz bitmap_column
    addw text_scale, %bx
    decw %bp
    jnz bitmap_row
    popa
    ret

draw_start_prompt:
    testw $BLINK_BIT, frame_count
    jnz start_prompt_hidden
    movb $WHITE, %cl
    movw $1, %dx
    movw $press_start_text, %si
    call print_centered
start_prompt_hidden:
    ret

draw_game_over_banner:
    movw $70, %bx
    movb $LIGHT_RED, %cl
    movw $3, %dx
    movw $game_over_text, %si
    call print_centered
    movw $130, %bx
    call draw_start_prompt
    ret

read_screen_action:
    call read_key_press
    jz screen_action_none
    cmpb $SCAN_ESC, %al
    je screen_action_leave
    cmpb $SCAN_SPACE, %al
    je screen_action_start
    cmpb $SCAN_ENTER, %al
    je screen_action_start
screen_action_none:
    movb $ACTION_NONE, %al
    ret
screen_action_start:
    movb $ACTION_START, %al
    ret
screen_action_leave:
    movb $ACTION_LEAVE, %al
    ret

read_key_press:
    pushw %bx
    movb key_queue_head, %bl
    cmpb key_queue_tail, %bl
    je no_key_press
    xorb %bh, %bh
    movb key_queue(%bx), %al
    incb %bl
    andb $KEY_QUEUE_MASK, %bl
    movb %bl, key_queue_head
    popw %bx
    testb %al, %al
    ret
no_key_press:
    popw %bx
    xorb %al, %al
    ret

flush_key_presses:
    movb key_queue_tail, %al
    movb %al, key_queue_head
    ret

seed_random:
    pushw %es
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    movw %es:BIOS_TICK_COUNT, %ax
    popw %es
    orw $1, %ax
    movw %ax, random_seed
    ret

random_below:
    pushw %bx
    pushw %dx
    movw %ax, %bx
    movw random_seed, %ax
    movw $25173, %dx
    mulw %dx
    addw $13849, %ax
    movw %ax, random_seed
    mulw %bx
    movw %dx, %ax
    popw %dx
    popw %bx
    ret

copy_bios_font:
    pushw %es
    pushw %bp
    movw $0x1130, %ax
    movb $0x03, %bh
    int $0x10
    pushw %ds
    pushw %es
    popw %ds
    movw %bp, %si
    pushw %cs
    popw %es
    movw $font_copy, %di
    movw $512, %cx
    rep movsw
    popw %ds
    popw %bp
    popw %es
    ret

install_keyboard_handler:
    cli
    pushw %ds
    xorw %ax, %ax
    movw %ax, %ds
    movw KEYBOARD_VECTOR, %ax
    movw %ax, %cs:bios_keyboard_vector
    movw KEYBOARD_VECTOR + 2, %ax
    movw %ax, %cs:bios_keyboard_vector + 2
    movw $keyboard_handler, KEYBOARD_VECTOR
    movw %cs, KEYBOARD_VECTOR + 2
    popw %ds
    sti
    ret

keyboard_handler:
    pushw %ax
    pushw %bx
    inb $KEYBOARD_DATA_PORT, %al
    cmpb $EXTENDED_PREFIX, %al
    je keyboard_handled
    movb %al, %bl
    andb $0x7F, %bl
    xorb %bh, %bh
    testb $RELEASE_BIT, %al
    jnz key_released
    movb $1, %cs:key_state(%bx)
    movb %cs:key_queue_tail, %bl
    movb %bl, %ah
    incb %ah
    andb $KEY_QUEUE_MASK, %ah
    cmpb %cs:key_queue_head, %ah
    je keyboard_handled
    movb %al, %cs:key_queue(%bx)
    movb %ah, %cs:key_queue_tail
    jmp keyboard_handled
key_released:
    movb $0, %cs:key_state(%bx)
keyboard_handled:
    movb $END_OF_INTERRUPT, %al
    outb %al, $PIC_COMMAND_PORT
    popw %bx
    popw %ax
    iret

cga_colors:
    .byte CGA_BLACK, CGA_BLACK, CGA_GREEN, CGA_GREEN, CGA_RED, CGA_RED, CGA_RED, CGA_BROWN
    .byte CGA_BROWN, CGA_GREEN, CGA_GREEN, CGA_GREEN, CGA_RED, CGA_BROWN, CGA_BROWN, CGA_BROWN

press_start_text:   .asciz "PRESS SPACE OR ENTER"
game_over_text:     .asciz "GAME OVER"
score_label_text:   .asciz "SCORE"
number_text:        .asciz "00000"
time_text:          .asciz "00:00:00"

.p2align 1
frame_count:        .word 0
sound_effect:       .word 0
sound_frames_left:  .word 0
text_x:             .word 0
text_y:             .word 0
text_scale:         .word 1
random_seed:        .word 1
cga_active:         .byte 1
bios_keyboard_vector: .word 0, 0
draw_color:         .byte 0
glyph_bits:         .byte 0
key_queue_head:     .byte 0
key_queue_tail:     .byte 0
key_queue:          .space KEY_QUEUE_MASK + 1

.p2align 4
key_state:          .space 128
font_copy:          .space 1024
