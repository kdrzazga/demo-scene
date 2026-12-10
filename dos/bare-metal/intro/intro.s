.equ INTRO_LOGO_X, 8
.equ INTRO_LOGO_TOP_Y, 16
.equ INTRO_LOGO_BOTTOM_Y, 116
.equ INTRO_PIXELS_PER_LOGO_BYTE, 4
.equ INTRO_LOGO_PIXEL_MASK, 3
.equ INTRO_SCROLL_NORMAL_Y, 140
.equ INTRO_SCROLL_RAISED_Y, 20
.equ INTRO_SCROLL_SPEED, 2
.equ INTRO_CHAR_COLUMNS_SHIFT, 4
.equ INTRO_SCALE_SHIFT, 1
.equ INTRO_GLYPH_COLUMN_MASK, 7
.equ INTRO_LEFT_GLYPH_BIT, 0x80
.equ INTRO_TOP_LINE_ABOVE_SCROLL, 7
.equ INTRO_BOTTOM_LINE_BELOW_SCROLL, 22
.equ INTRO_FRAMES_PER_SECOND, 70
.equ INTRO_BOB_START_FRAME, 3 * INTRO_FRAMES_PER_SECOND
.equ INTRO_SWAP_START_FRAME, 5 * INTRO_FRAMES_PER_SECOND
.equ INTRO_RETURN_START_FRAME, 9 * INTRO_FRAMES_PER_SECOND
.equ INTRO_SWAP_FRAMES, 2 * INTRO_FRAMES_PER_SECOND
.equ INTRO_PACMEN_START_FRAME, 12 * INTRO_FRAMES_PER_SECOND
.equ INTRO_BOB_PHASE_SHIFT, 1
.equ INTRO_BOB_PHASE_MASK, 63
.equ INTRO_EASE_STEPS, 64
.equ INTRO_EASE_FULL, 256
.equ INTRO_EASE_SHIFT, 8
.equ INTRO_ART_X, (SCREEN_WIDTH - INTRO_ART_WIDTH) / 2
.equ INTRO_ART_Y, (SCREEN_HEIGHT - INTRO_ART_HEIGHT) / 2
.equ INTRO_ART_BLINK_FRAMES, 12
.equ INTRO_ART_COLOR_COUNT, 3
.equ INTRO_ART_LEFT_BIT, 0x80
.equ INTRO_TUNNEL_SLOTS, 16
.equ INTRO_TUNNEL_SPAWN_FRAMES, 175
.equ INTRO_TUNNEL_SPAWN_MASK, 7
.equ INTRO_TUNNEL_GROWTH_SHIFT, 4
.equ INTRO_TUNNEL_THICKNESS_SHIFT, 6
.equ INTRO_TUNNEL_HEIGHT_NUMERATOR, 5
.equ INTRO_TUNNEL_HEIGHT_SHIFT, 3
.equ INTRO_CENTER_X, SCREEN_WIDTH / 2
.equ INTRO_CENTER_Y, SCREEN_HEIGHT / 2
.equ INTRO_PACMAN_COUNT, 5
.equ INTRO_PACMAN_SIZE, 14
.equ INTRO_PACMAN_RECORD_BYTES, 8
.equ INTRO_PACMAN_X, 0
.equ INTRO_PACMAN_Y, 2
.equ INTRO_PACMAN_STEP, 4
.equ INTRO_PACMAN_COLOR, 6
.equ INTRO_PACMAN_CHOMP_BIT, 8
.equ INTRO_LINE_HEIGHT, 2
.equ INTRO_END_FRAMES, 210
.equ INTRO_SIXTEENTH_FRAMES, 9
.equ INTRO_NOTE_GAP_FRAMES, 1
.equ INTRO_NOTE_BYTES, 4
.equ INTRO_PIT_COMMAND_PORT, 0x43
.equ INTRO_PIT_SPEAKER_PORT, 0x42
.equ INTRO_PIT_SQUARE_WAVE, 0xB6
.equ INTRO_SPEAKER_PORT, 0x61
.equ INTRO_SPEAKER_ENABLE_BITS, 3
.equ INTRO_CGA_CYAN_MAGENTA_WHITE, 1
.equ INTRO_CGA_INTENSE_BACKGROUND, 0x10
.equ INTRO_CYAN, 1
.equ INTRO_MAGENTA, 2
.equ INTRO_WHITE, 3

.equ NOTE_REST, 0
.equ NOTE_C4, 4560
.equ NOTE_E4, 3620
.equ NOTE_F4, 3417
.equ NOTE_G4, 3044
.equ NOTE_GS4, 2873
.equ NOTE_A4, 2712
.equ NOTE_B4, 2416
.equ NOTE_C5, 2280
.equ NOTE_D5, 2032
.equ NOTE_DS5, 1918
.equ NOTE_E5, 1810
.equ NOTE_F5, 1708
.equ NOTE_E6, 905

intro_show:
    pusha
    movb $0x0B, %ah
    movw $CGA_PALETTE_SELECT | INTRO_CGA_CYAN_MAGENTA_WHITE, %bx
    int $0x10
    movb $0x0B, %ah
    movw $CGA_BACKGROUND_SELECT | INTRO_CGA_INTENSE_BACKGROUND | BLACK, %bx
    int $0x10
    call intro_tunnel
    cmpb $0, intro_skipped
    jne intro_finished
    movw $intro_scroll_text, %si
    call string_length
    movw %cx, intro_scroll_text_length
    movw %cx, %ax
    shlw $INTRO_CHAR_COLUMNS_SHIFT, %ax
    addw $SCREEN_WIDTH, %ax
    movw %ax, intro_scroll_length
    movw $0, intro_scroll_position
    movw $0, intro_end_frames
    movw $0, intro_note_index
    movw $0, intro_note_frames
    movw $0, intro_frame_number
    call flush_key_presses
intro_frame:
    call intro_update_layout
    call clear_back_buffer
    call intro_draw_logo
    call intro_draw_frame_lines
    call intro_draw_scroller
    call intro_update_pacmen
    call intro_play_music
    call present_frame_without_clock
    incw intro_frame_number
    call read_key_press
    jnz intro_finished
    movw intro_scroll_position, %ax
    cmpw intro_scroll_length, %ax
    jae intro_scroll_done
    addw $INTRO_SCROLL_SPEED, intro_scroll_position
    jmp intro_frame
intro_scroll_done:
    call clear_back_buffer
    call intro_draw_art
    call intro_play_music
    call present_frame_without_clock
    call read_key_press
    jnz intro_finished
    incw intro_end_frames
    cmpw $INTRO_END_FRAMES, intro_end_frames
    jb intro_scroll_done
intro_finished:
    call intro_speaker_off
    call set_video_mode
    popa
    ret

intro_tunnel:
    pusha
    movb $0, intro_skipped
    movw $0, intro_frame_number
    movw $intro_tunnel_half_widths, %di
    movw $INTRO_TUNNEL_SLOTS, %cx
    pushw %es
    pushw %ds
    popw %es
    xorw %ax, %ax
    rep stosw
    popw %es
    call flush_key_presses
intro_tunnel_frame:
    call clear_back_buffer
    cmpw $INTRO_TUNNEL_SPAWN_FRAMES, intro_frame_number
    jae intro_tunnel_spawned
    testw $INTRO_TUNNEL_SPAWN_MASK, intro_frame_number
    jnz intro_tunnel_spawned
    xorw %bx, %bx
intro_tunnel_find_slot:
    cmpw $0, intro_tunnel_half_widths(%bx)
    je intro_tunnel_slot_found
    addw $2, %bx
    cmpw $INTRO_TUNNEL_SLOTS * 2, %bx
    jb intro_tunnel_find_slot
    jmp intro_tunnel_spawned
intro_tunnel_slot_found:
    movw $1, intro_tunnel_half_widths(%bx)
intro_tunnel_spawned:
    xorw %bp, %bp
    xorw %bx, %bx
intro_tunnel_slot:
    movw intro_tunnel_half_widths(%bx), %ax
    testw %ax, %ax
    jz intro_tunnel_slot_done
    movw %ax, %dx
    shrw $INTRO_TUNNEL_GROWTH_SHIFT, %dx
    incw %dx
    addw %dx, %ax
    cmpw $INTRO_CENTER_X, %ax
    jbe intro_tunnel_visible
    xorw %ax, %ax
    movw %ax, intro_tunnel_half_widths(%bx)
    jmp intro_tunnel_slot_done
intro_tunnel_visible:
    movw %ax, intro_tunnel_half_widths(%bx)
    call intro_draw_tunnel_rectangle
    incw %bp
intro_tunnel_slot_done:
    addw $2, %bx
    cmpw $INTRO_TUNNEL_SLOTS * 2, %bx
    jb intro_tunnel_slot
    call present_frame_without_clock
    call read_key_press
    jnz intro_tunnel_skipped
    incw intro_frame_number
    cmpw $INTRO_TUNNEL_SPAWN_FRAMES, intro_frame_number
    jb intro_tunnel_frame
    testw %bp, %bp
    jnz intro_tunnel_frame
    popa
    ret
intro_tunnel_skipped:
    movb $1, intro_skipped
    popa
    ret

intro_draw_tunnel_rectangle:
    pusha
    movw %ax, %si
    movw $INTRO_TUNNEL_HEIGHT_NUMERATOR, %cx
    mulw %cx
    shrw $INTRO_TUNNEL_HEIGHT_SHIFT, %ax
    jnz intro_tunnel_height_known
    incw %ax
intro_tunnel_height_known:
    movw %ax, %di
    movw %si, %bp
    shrw $INTRO_TUNNEL_THICKNESS_SHIFT, %bp
    incw %bp
    movb $WHITE, draw_color
    movw $INTRO_CENTER_X, %ax
    subw %si, %ax
    movw $INTRO_CENTER_Y, %bx
    subw %di, %bx
    movw %si, %cx
    shlw $1, %cx
    movw %bp, %dx
    call fill_rect
    movw $INTRO_CENTER_Y, %bx
    addw %di, %bx
    subw %bp, %bx
    call fill_rect
    movw $INTRO_CENTER_Y, %bx
    subw %di, %bx
    movw %bp, %cx
    movw %di, %dx
    shlw $1, %dx
    call fill_rect
    movw $INTRO_CENTER_X, %ax
    addw %si, %ax
    subw %bp, %ax
    call fill_rect
    popa
    ret

intro_update_layout:
    pusha
    movw intro_frame_number, %bx
    xorw %ax, %ax
    cmpw $INTRO_SWAP_START_FRAME, %bx
    jb intro_swap_known
    cmpw $INTRO_SWAP_START_FRAME + INTRO_SWAP_FRAMES, %bx
    jae intro_swap_held
    subw $INTRO_SWAP_START_FRAME, %bx
    call intro_ease
    jmp intro_swap_known
intro_swap_held:
    movw $INTRO_EASE_FULL, %ax
    cmpw $INTRO_RETURN_START_FRAME, %bx
    jb intro_swap_known
    xorw %ax, %ax
    cmpw $INTRO_RETURN_START_FRAME + INTRO_SWAP_FRAMES, %bx
    jae intro_swap_known
    subw $INTRO_RETURN_START_FRAME, %bx
    call intro_ease
    negw %ax
    addw $INTRO_EASE_FULL, %ax
intro_swap_known:
    movw %ax, %bp
    movw $INTRO_LOGO_BOTTOM_Y - INTRO_LOGO_TOP_Y, %cx
    mulw %cx
    shrw $INTRO_EASE_SHIFT, %ax
    addw $INTRO_LOGO_TOP_Y, %ax
    movw %ax, intro_logo_y
    movw %bp, %ax
    movw $INTRO_SCROLL_NORMAL_Y - INTRO_SCROLL_RAISED_Y, %cx
    mulw %cx
    shrw $INTRO_EASE_SHIFT, %ax
    negw %ax
    addw $INTRO_SCROLL_NORMAL_Y, %ax
    movw %ax, intro_scroll_y
    movw intro_frame_number, %bx
    subw $INTRO_BOB_START_FRAME, %bx
    jb intro_layout_done
    shrw $INTRO_BOB_PHASE_SHIFT, %bx
    andw $INTRO_BOB_PHASE_MASK, %bx
    movb intro_bob_offsets(%bx), %al
    cbw
    addw %ax, intro_logo_y
intro_layout_done:
    popa
    ret

intro_ease:
    movw %bx, %ax
    movw $INTRO_EASE_STEPS, %cx
    mulw %cx
    movw $INTRO_SWAP_FRAMES, %cx
    divw %cx
    shlw $1, %ax
    movw %ax, %si
    movw intro_ease_curve(%si), %ax
    ret

intro_draw_logo:
    pusha
    movw $intro_logo, %si
    movw intro_logo_y, %ax
    movw $SCREEN_WIDTH, %dx
    mulw %dx
    addw $INTRO_LOGO_X, %ax
    movw %ax, %di
    movw $INTRO_LOGO_HEIGHT, %dx
intro_logo_row:
    pushw %di
    movw $INTRO_LOGO_WIDTH / INTRO_PIXELS_PER_LOGO_BYTE, %bx
intro_logo_byte:
    lodsb
    movb %al, %ah
    movw $INTRO_PIXELS_PER_LOGO_BYTE, %cx
intro_logo_pixel:
    rolb $2, %ah
    movb %ah, %al
    andb $INTRO_LOGO_PIXEL_MASK, %al
    stosb
    loop intro_logo_pixel
    decw %bx
    jnz intro_logo_byte
    popw %di
    addw $SCREEN_WIDTH, %di
    decw %dx
    jnz intro_logo_row
    popa
    ret

intro_draw_frame_lines:
    pusha
    movb $LIGHT_RED, draw_color
    xorw %ax, %ax
    movw intro_scroll_y, %bx
    subw $INTRO_TOP_LINE_ABOVE_SCROLL, %bx
    movw $SCREEN_WIDTH, %cx
    movw $INTRO_LINE_HEIGHT, %dx
    call fill_rect
    movb $LIGHT_CYAN, draw_color
    movw intro_scroll_y, %bx
    addw $INTRO_BOTTOM_LINE_BELOW_SCROLL, %bx
    call fill_rect
    popa
    ret

intro_draw_scroller:
    pusha
    movw intro_scroll_position, %ax
    subw $SCREEN_WIDTH, %ax
    movw %ax, intro_scroll_base
    movw intro_scroll_y, %ax
    movw $SCREEN_WIDTH, %dx
    mulw %dx
    movw %ax, intro_scroll_row_offset
    xorw %bx, %bx
intro_scroll_column:
    movw intro_scroll_row_offset, %di
    addw %bx, %di
    movw intro_scroll_base, %ax
    addw %bx, %ax
    js intro_blank_column
    movw %ax, %dx
    shrw $INTRO_CHAR_COLUMNS_SHIFT, %ax
    cmpw intro_scroll_text_length, %ax
    jae intro_blank_column
    movw %ax, %si
    movb intro_scroll_text(%si), %al
    xorb %ah, %ah
    shlw $3, %ax
    addw $font_copy, %ax
    movw %ax, %si
    movw %dx, %cx
    shrw $INTRO_SCALE_SHIFT, %cx
    andw $INTRO_GLYPH_COLUMN_MASK, %cx
    movb $INTRO_LEFT_GLYPH_BIT, %dl
    shrb %cl, %dl
    pushw %bx
    movw $intro_scroll_row_colors, %bx
    movw $GLYPH_SIZE, %cx
intro_glyph_row:
    lodsb
    testb %dl, %al
    movb $0, %al
    jz intro_pixel_known
    movb (%bx), %al
intro_pixel_known:
    movb %al, %es:(%di)
    movb %al, %es:SCREEN_WIDTH(%di)
    addw $2 * SCREEN_WIDTH, %di
    incw %bx
    loop intro_glyph_row
    popw %bx
    jmp intro_column_done
intro_blank_column:
    movw $GLYPH_SIZE * 2, %cx
intro_blank_pixel:
    movb $0, %es:(%di)
    addw $SCREEN_WIDTH, %di
    loop intro_blank_pixel
intro_column_done:
    incw %bx
    cmpw $SCREEN_WIDTH, %bx
    jb intro_scroll_column
    popa
    ret

intro_draw_art:
    pusha
    movw intro_end_frames, %ax
    xorw %dx, %dx
    movw $INTRO_ART_BLINK_FRAMES, %cx
    divw %cx
    xorw %dx, %dx
    movw $INTRO_ART_COLOR_COUNT, %cx
    divw %cx
    movw %dx, %bx
    movb intro_art_colors(%bx), %dl
    movw $intro_art, %si
    movw $INTRO_ART_Y * SCREEN_WIDTH + INTRO_ART_X, %bx
    movw $INTRO_ART_HEIGHT, %bp
intro_art_row:
    movw %bx, %di
    movw $INTRO_ART_ROW_BYTES, %cx
intro_art_byte:
    lodsb
    movb $INTRO_ART_LEFT_BIT, %ah
intro_art_pixel:
    testb %ah, %al
    jz intro_art_pixel_done
    movb %dl, %es:(%di)
intro_art_pixel_done:
    incw %di
    shrb $1, %ah
    jnz intro_art_pixel
    loop intro_art_byte
    addw $SCREEN_WIDTH, %bx
    decw %bp
    jnz intro_art_row
    popa
    ret

intro_update_pacmen:
    cmpw $INTRO_PACMEN_START_FRAME, intro_frame_number
    jb intro_pacmen_done
    pusha
    movw $intro_pacmen, %si
    movw $INTRO_PACMAN_COUNT, %bp
intro_next_pacman:
    movw INTRO_PACMAN_STEP(%si), %ax
    addw %ax, INTRO_PACMAN_X(%si)
    testw %ax, %ax
    js intro_pacman_moves_left
    cmpw $SCREEN_WIDTH, INTRO_PACMAN_X(%si)
    jl intro_pacman_moved
    movw $-INTRO_PACMAN_SIZE, INTRO_PACMAN_X(%si)
    jmp intro_pacman_moved
intro_pacman_moves_left:
    cmpw $-INTRO_PACMAN_SIZE, INTRO_PACMAN_X(%si)
    jg intro_pacman_moved
    movw $SCREEN_WIDTH, INTRO_PACMAN_X(%si)
intro_pacman_moved:
    call intro_draw_pacman
    addw $INTRO_PACMAN_RECORD_BYTES, %si
    decw %bp
    jnz intro_next_pacman
    popa
intro_pacmen_done:
    ret

intro_draw_pacman:
    pusha
    movw INTRO_PACMAN_X(%si), %ax
    movw %ax, intro_pacman_x
    movb INTRO_PACMAN_COLOR(%si), %al
    movb %al, intro_pacman_color
    movw INTRO_PACMAN_STEP(%si), %dx
    movw INTRO_PACMAN_Y(%si), %ax
    movw $SCREEN_WIDTH, %cx
    pushw %dx
    mulw %cx
    popw %dx
    movw %ax, %bx
    movw $intro_pacman_open, %si
    testw $INTRO_PACMAN_CHOMP_BIT, intro_frame_number
    jz intro_pacman_sprite_known
    movw $intro_pacman_closed, %si
intro_pacman_sprite_known:
    movw $INTRO_PACMAN_SIZE, %bp
intro_pacman_row:
    lodsw
    xorw %cx, %cx
intro_pacman_column:
    shlw $1, %ax
    jnc intro_pacman_pixel_done
    movw %cx, %di
    testw %dx, %dx
    jns intro_pacman_facing_known
    negw %di
    addw $INTRO_PACMAN_SIZE - 1, %di
intro_pacman_facing_known:
    addw intro_pacman_x, %di
    cmpw $SCREEN_WIDTH, %di
    jae intro_pacman_pixel_done
    pushw %ax
    movb intro_pacman_color, %al
    movb %al, %es:(%bx,%di)
    popw %ax
intro_pacman_pixel_done:
    incw %cx
    cmpw $INTRO_PACMAN_SIZE, %cx
    jb intro_pacman_column
    addw $SCREEN_WIDTH, %bx
    decw %bp
    jnz intro_pacman_row
    popa
    ret

intro_play_music:
    pusha
    cmpw $0, intro_note_frames
    je intro_next_note
    decw intro_note_frames
    cmpw $INTRO_NOTE_GAP_FRAMES, intro_note_frames
    jne intro_music_done
    call intro_speaker_off
    jmp intro_music_done
intro_next_note:
    movw intro_note_index, %si
    cmpw $0, intro_notes + 2(%si)
    jne intro_note_known
    xorw %si, %si
intro_note_known:
    movw intro_notes + 2(%si), %ax
    movw $INTRO_SIXTEENTH_FRAMES, %cx
    mulw %cx
    decw %ax
    movw %ax, intro_note_frames
    movw intro_notes(%si), %ax
    addw $INTRO_NOTE_BYTES, %si
    movw %si, intro_note_index
    testw %ax, %ax
    jz intro_rest
    call intro_speaker_on
    jmp intro_music_done
intro_rest:
    call intro_speaker_off
intro_music_done:
    popa
    ret

intro_speaker_on:
    pusha
    movw %ax, %bx
    movb $INTRO_PIT_SQUARE_WAVE, %al
    outb %al, $INTRO_PIT_COMMAND_PORT
    movb %bl, %al
    outb %al, $INTRO_PIT_SPEAKER_PORT
    movb %bh, %al
    outb %al, $INTRO_PIT_SPEAKER_PORT
    inb $INTRO_SPEAKER_PORT, %al
    orb $INTRO_SPEAKER_ENABLE_BITS, %al
    outb %al, $INTRO_SPEAKER_PORT
    popa
    ret

intro_speaker_off:
    pushw %ax
    inb $INTRO_SPEAKER_PORT, %al
    andb $~INTRO_SPEAKER_ENABLE_BITS, %al
    outb %al, $INTRO_SPEAKER_PORT
    popw %ax
    ret

intro_scroll_text:
    .ascii "K&A+ presents you an untypical production - a bootable IBM PC floppy. "
    .ascii "Play few classical games, watch some of our pictures, play with simple paint app. "
    .asciz "But don't miss the most important - our C64 emulator. ENJOY!"
intro_scroll_row_colors:
    .byte INTRO_CYAN, INTRO_CYAN, INTRO_WHITE, INTRO_WHITE, INTRO_WHITE, INTRO_WHITE, INTRO_MAGENTA, INTRO_MAGENTA

.p2align 1
intro_bob_offsets:
    .byte 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 5, 5, 5, 4, 4, 3, 3, 2, 2, 1, 1
    .byte 0, -1, -1, -2, -2, -3, -3, -4, -4, -5, -5, -5, -6, -6, -6, -6, -6, -6, -6, -6, -6, -5, -5, -5, -4, -4, -3, -3, -2, -2, -1, -1
intro_pacman_color:         .byte 0
intro_skipped:              .byte 0
intro_art_colors:           .byte INTRO_CYAN, INTRO_MAGENTA, INTRO_WHITE

.p2align 1
intro_ease_curve:
    .word 0, 0, 1, 1, 2, 4, 6, 7, 10, 12, 15, 18, 22, 25, 29, 33, 37, 42, 47, 52, 57, 62, 68, 73, 79, 85, 91, 97, 103, 109, 115, 122
    .word 128, 134, 141, 147, 153, 159, 165, 171, 177, 183, 188, 194, 199, 204, 209, 214, 219, 223, 227, 231, 234, 238, 241, 244, 246, 249, 250, 252, 254, 255, 255, 256, 256
intro_pacman_open:
    .word 0x0FC0, 0x1FE0, 0x3FF0, 0x7FE0, 0x7FC0, 0x7F80, 0xFF00, 0xFF00, 0x7F80, 0x7FC0, 0x7FE0, 0x3FF0, 0x1FE0, 0x0FC0
intro_pacman_closed:
    .word 0x0FC0, 0x1FE0, 0x3FF0, 0x7FF8, 0x7FF8, 0x7FF8, 0xFFFC, 0xFFFC, 0x7FF8, 0x7FF8, 0x7FF8, 0x3FF0, 0x1FE0, 0x0FC0
intro_pacmen:
    .word -INTRO_PACMAN_SIZE, 100, 1, INTRO_WHITE
    .word SCREEN_WIDTH + 40, 116, -2, INTRO_CYAN
    .word -120, 168, 2, INTRO_MAGENTA
    .word SCREEN_WIDTH + 160, 184, -1, INTRO_WHITE
    .word -200, 100, 1, INTRO_CYAN
intro_frame_number:         .word 0
intro_tunnel_half_widths:   .space INTRO_TUNNEL_SLOTS * 2
intro_logo_y:               .word INTRO_LOGO_TOP_Y
intro_scroll_y:             .word INTRO_SCROLL_NORMAL_Y
intro_scroll_row_offset:    .word 0
intro_pacman_x:             .word 0
intro_scroll_position:      .word 0
intro_scroll_length:        .word 0
intro_scroll_base:          .word 0
intro_scroll_text_length:   .word 0
intro_end_frames:           .word 0
intro_note_index:           .word 0
intro_note_frames:          .word 0
intro_notes:
    .word NOTE_E5, 1, NOTE_DS5, 1
    .word NOTE_E5, 1, NOTE_DS5, 1, NOTE_E5, 1, NOTE_B4, 1, NOTE_D5, 1, NOTE_C5, 1
    .word NOTE_A4, 2, NOTE_REST, 1, NOTE_C4, 1, NOTE_E4, 1, NOTE_A4, 1
    .word NOTE_B4, 2, NOTE_REST, 1, NOTE_E4, 1, NOTE_GS4, 1, NOTE_B4, 1
    .word NOTE_C5, 2, NOTE_REST, 1, NOTE_E4, 1, NOTE_E5, 1, NOTE_DS5, 1
    .word NOTE_E5, 1, NOTE_DS5, 1, NOTE_E5, 1, NOTE_B4, 1, NOTE_D5, 1, NOTE_C5, 1
    .word NOTE_A4, 2, NOTE_REST, 1, NOTE_C4, 1, NOTE_E4, 1, NOTE_A4, 1
    .word NOTE_B4, 2, NOTE_REST, 1, NOTE_E4, 1, NOTE_C5, 1, NOTE_B4, 1
    .word NOTE_A4, 2, NOTE_REST, 1, NOTE_B4, 1, NOTE_C5, 1, NOTE_D5, 1
    .word NOTE_E5, 3, NOTE_G4, 1, NOTE_F5, 1, NOTE_E5, 1
    .word NOTE_D5, 3, NOTE_F4, 1, NOTE_E5, 1, NOTE_D5, 1
    .word NOTE_C5, 3, NOTE_E4, 1, NOTE_D5, 1, NOTE_C5, 1
    .word NOTE_B4, 2, NOTE_REST, 1, NOTE_E4, 1, NOTE_E5, 1, NOTE_REST, 1
    .word NOTE_REST, 1, NOTE_E5, 1, NOTE_E6, 1, NOTE_REST, 1, NOTE_REST, 1, NOTE_DS5, 1
    .word NOTE_E5, 1, NOTE_REST, 1, NOTE_REST, 1, NOTE_DS5, 1, NOTE_E5, 1, NOTE_DS5, 1
    .word NOTE_E5, 1, NOTE_DS5, 1, NOTE_E5, 1, NOTE_B4, 1, NOTE_D5, 1, NOTE_C5, 1
    .word NOTE_A4, 2, NOTE_REST, 1, NOTE_C4, 1, NOTE_E4, 1, NOTE_A4, 1
    .word NOTE_B4, 2, NOTE_REST, 1, NOTE_E4, 1, NOTE_GS4, 1, NOTE_B4, 1
    .word NOTE_C5, 2, NOTE_REST, 1, NOTE_E4, 1, NOTE_E5, 1, NOTE_DS5, 1
    .word NOTE_E5, 1, NOTE_DS5, 1, NOTE_E5, 1, NOTE_B4, 1, NOTE_D5, 1, NOTE_C5, 1
    .word NOTE_A4, 2, NOTE_REST, 1, NOTE_C4, 1, NOTE_E4, 1, NOTE_A4, 1
    .word NOTE_B4, 2, NOTE_REST, 1, NOTE_E4, 1, NOTE_C5, 1, NOTE_B4, 1
    .word NOTE_A4, 3, NOTE_REST, 3
    .word 0, 0

.include "build/intro_logo.s"
.include "build/intro_art.s"
