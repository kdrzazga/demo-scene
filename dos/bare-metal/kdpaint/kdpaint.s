.equ KDP_CANVAS_SEGMENT, 0x8000
.equ KDP_CANVAS_HEIGHT, 180
.equ KDP_CANVAS_BYTES, SCREEN_WIDTH * KDP_CANVAS_HEIGHT
.equ KDP_CANVAS_WORDS, KDP_CANVAS_BYTES / 2
.equ KDP_BAR_HEIGHT, SCREEN_HEIGHT - KDP_CANVAS_HEIGHT
.equ KDP_CANVAS_SCREEN_OFFSET, KDP_BAR_HEIGHT * SCREEN_WIDTH

.equ KDP_PAINT_COLORS, 9
.equ KDP_FIRST_PAINT_COLOR, 1
.equ KDP_START_COLOR, 1
.equ KDP_BACKGROUND_COLOR, 3
.equ KDP_DAC_INDEX_PORT, 0x3C8
.equ KDP_DAC_DATA_PORT, 0x3C9
.equ KDP_RGB_COMPONENTS, 3

.equ KDP_BAR_COLOR, 20
.equ KDP_BUTTON_COLOR, 24
.equ KDP_BUTTON_TEXT_COLOR, WHITE
.equ KDP_SELECTION_COLOR, WHITE
.equ KDP_MESSAGE_COLOR, YELLOW
.equ KDP_MESSAGE_BOX_COLOR, BLACK
.equ KDP_POINTER_OUTLINE_COLOR, BLACK
.equ KDP_POINTER_FILL_COLOR, WHITE

.equ KDP_SWATCH_X, 4
.equ KDP_SWATCH_Y, 4
.equ KDP_SWATCH_WIDTH, 12
.equ KDP_SWATCH_HEIGHT, 12
.equ KDP_SWATCH_SPACING, 16
.equ KDP_SWATCHES_WIDTH, KDP_PAINT_COLORS * KDP_SWATCH_SPACING
.equ KDP_SELECTION_BORDER, 2
.equ KDP_BUTTON_Y, 4
.equ KDP_BUTTON_HEIGHT, 12
.equ KDP_BUTTON_PADDING, 2
.equ KDP_BUTTON_TEXT_Y, 6
.equ KDP_SAVE_BUTTON_X, 154
.equ KDP_LOAD_BUTTON_X, 192
.equ KDP_CLEAR_BUTTON_X, 230
.equ KDP_BUTTON_COUNT, 3

.equ KDP_MESSAGE_FRAMES, 140
.equ KDP_MESSAGE_Y, 100
.equ KDP_MESSAGE_PADDING, 4

.equ KDP_POINTER_ROWS, 10
.equ KDP_POINTER_SHIFT, 1
.equ KDP_POINTER_FINE_WIDTH, SCREEN_WIDTH << KDP_POINTER_SHIFT
.equ KDP_POINTER_FINE_HEIGHT, SCREEN_HEIGHT << KDP_POINTER_SHIFT
.equ KDP_KEY_STEP, 2 << KDP_POINTER_SHIFT

.equ KDP_LEFT_BUTTON, 1
.equ KDP_RIGHT_BUTTON, 2

kdpaint_game:
    call kdp_set_palette
    cmpb $0, kdp_canvas_ready
    jne kdp_canvas_kept
    call kdp_clear_canvas
    movb $1, kdp_canvas_ready
kdp_canvas_kept:
    movw $KDP_POINTER_FINE_WIDTH / 2, kdp_pointer_fine_x
    movw $KDP_POINTER_FINE_HEIGHT / 2, kdp_pointer_fine_y
    movw $0, kdp_stroke_active
    movw $0, kdp_previous_buttons
    movw $0, kdp_message_timer
    call kdp_mouse_start
    cmpb $0, kdp_mouse_ready
    jne kdp_mouse_found
    movw $kdp_no_mouse_text, %si
    call kdp_show_message
kdp_mouse_found:
    call flush_key_presses
kdp_loop:
    call kdp_handle_keys
    jc kdp_leave
    call kdp_move_pointer
    call kdp_handle_buttons
    call kdp_draw_screen
    call present_frame
    jmp kdp_loop
kdp_leave:
    call kdp_mouse_stop
    ret

kdp_set_palette:
    pusha
    movw $kdp_palette, %si
    movw $KDP_DAC_INDEX_PORT, %dx
    movb $KDP_FIRST_PAINT_COLOR, %al
    outb %al, %dx
    movw $KDP_DAC_DATA_PORT, %dx
    movw $KDP_PAINT_COLORS * KDP_RGB_COMPONENTS, %cx
kdp_next_component:
    lodsb
    outb %al, %dx
    loop kdp_next_component
    popa
    ret

kdp_clear_canvas:
    pusha
    pushw %es
    movw $KDP_CANVAS_SEGMENT, %ax
    movw %ax, %es
    xorw %di, %di
    movb $KDP_BACKGROUND_COLOR, %al
    movb %al, %ah
    movw $KDP_CANVAS_WORDS, %cx
    rep stosw
    popw %es
    popa
    ret

kdp_show_message:
    movw %si, kdp_message_text
    movw $KDP_MESSAGE_FRAMES, kdp_message_timer
    ret

kdp_handle_keys:
    call read_key_press
    jz kdp_keys_done
    cmpb $SCAN_ESC, %al
    je kdp_escape
    cmpb $SCAN_1, %al
    jb kdp_not_color_key
    cmpb $SCAN_9, %al
    ja kdp_not_color_key
    subb $SCAN_1 - KDP_FIRST_PAINT_COLOR, %al
    movb %al, kdp_current_color
    jmp kdp_handle_keys
kdp_not_color_key:
    cmpb $SCAN_S, %al
    jne kdp_not_save_key
    call kdp_save
    jmp kdp_handle_keys
kdp_not_save_key:
    cmpb $SCAN_L, %al
    jne kdp_not_load_key
    call kdp_load
    jmp kdp_handle_keys
kdp_not_load_key:
    cmpb $SCAN_C, %al
    jne kdp_handle_keys
    call kdp_clear_canvas
    jmp kdp_handle_keys
kdp_keys_done:
    clc
    ret
kdp_escape:
    stc
    ret

kdp_move_pointer:
    cli
    movw kdp_mouse_delta_x, %ax
    movw kdp_mouse_delta_y, %bx
    movw $0, kdp_mouse_delta_x
    movw $0, kdp_mouse_delta_y
    movb kdp_mouse_buttons, %cl
    sti
    xorb %ch, %ch
    cmpb $0, key_state + SCAN_LEFT
    je kdp_left_key_up
    subw $KDP_KEY_STEP, %ax
kdp_left_key_up:
    cmpb $0, key_state + SCAN_RIGHT
    je kdp_right_key_up
    addw $KDP_KEY_STEP, %ax
kdp_right_key_up:
    cmpb $0, key_state + SCAN_UP
    je kdp_up_key_up
    subw $KDP_KEY_STEP, %bx
kdp_up_key_up:
    cmpb $0, key_state + SCAN_DOWN
    je kdp_down_key_up
    addw $KDP_KEY_STEP, %bx
kdp_down_key_up:
    cmpb $0, key_state + SCAN_SPACE
    je kdp_space_up
    orw $KDP_LEFT_BUTTON, %cx
kdp_space_up:
    cmpb $0, key_state + SCAN_ENTER
    je kdp_enter_up
    orw $KDP_RIGHT_BUTTON, %cx
kdp_enter_up:
    movw %cx, kdp_buttons
    addw kdp_pointer_fine_x, %ax
    movw $KDP_POINTER_FINE_WIDTH - 1, %dx
    call kdp_clamp
    movw %ax, kdp_pointer_fine_x
    shrw $KDP_POINTER_SHIFT, %ax
    movw %ax, kdp_pointer_x
    movw %bx, %ax
    addw kdp_pointer_fine_y, %ax
    movw $KDP_POINTER_FINE_HEIGHT - 1, %dx
    call kdp_clamp
    movw %ax, kdp_pointer_fine_y
    shrw $KDP_POINTER_SHIFT, %ax
    movw %ax, kdp_pointer_y
    ret

kdp_clamp:
    testw %ax, %ax
    jns kdp_clamp_not_negative
    xorw %ax, %ax
    ret
kdp_clamp_not_negative:
    cmpw %dx, %ax
    jle kdp_clamped
    movw %dx, %ax
kdp_clamped:
    ret

kdp_handle_buttons:
    movw kdp_buttons, %cx
    movw kdp_previous_buttons, %dx
    movw %cx, kdp_previous_buttons
    cmpw $KDP_BAR_HEIGHT, kdp_pointer_y
    jae kdp_pointer_on_canvas
    movw $0, kdp_stroke_active
    testw $KDP_LEFT_BUTTON, %cx
    jz kdp_buttons_handled
    testw $KDP_LEFT_BUTTON, %dx
    jnz kdp_buttons_handled
    call kdp_click_bar
    ret
kdp_pointer_on_canvas:
    movb kdp_current_color, %al
    testw $KDP_LEFT_BUTTON, %cx
    jnz kdp_stroke_color_known
    movb $KDP_BACKGROUND_COLOR, %al
    testw $KDP_RIGHT_BUTTON, %cx
    jnz kdp_stroke_color_known
    movw $0, kdp_stroke_active
    ret
kdp_stroke_color_known:
    movb %al, kdp_stroke_color
    movw kdp_pointer_x, %ax
    movw kdp_pointer_y, %bx
    subw $KDP_BAR_HEIGHT, %bx
    cmpw $0, kdp_stroke_active
    jne kdp_continue_stroke
    movw %ax, kdp_last_x
    movw %bx, kdp_last_y
kdp_continue_stroke:
    call kdp_draw_line
    movw %ax, kdp_last_x
    movw %bx, kdp_last_y
    movw $1, kdp_stroke_active
kdp_buttons_handled:
    ret

kdp_click_bar:
    movw kdp_pointer_y, %bx
    subw $KDP_SWATCH_Y, %bx
    cmpw $KDP_SWATCH_HEIGHT, %bx
    jae kdp_swatch_missed
    movw kdp_pointer_x, %ax
    subw $KDP_SWATCH_X, %ax
    cmpw $KDP_SWATCHES_WIDTH, %ax
    jae kdp_swatch_missed
    xorw %dx, %dx
    movw $KDP_SWATCH_SPACING, %cx
    divw %cx
    cmpw $KDP_SWATCH_WIDTH, %dx
    jae kdp_swatch_missed
    addb $KDP_FIRST_PAINT_COLOR, %al
    movb %al, kdp_current_color
    ret
kdp_swatch_missed:
    xorw %si, %si
kdp_try_button:
    movw kdp_pointer_y, %bx
    subw $KDP_BUTTON_Y, %bx
    cmpw $KDP_BUTTON_HEIGHT, %bx
    jae kdp_bar_missed
    movw kdp_pointer_x, %ax
    subw kdp_button_x(%si), %ax
    addw $KDP_BUTTON_PADDING, %ax
    movw kdp_button_width(%si), %cx
    addw $KDP_BUTTON_PADDING * 2, %cx
    cmpw %cx, %ax
    jae kdp_button_missed
    call *kdp_button_actions(%si)
    ret
kdp_button_missed:
    addw $2, %si
    cmpw $KDP_BUTTON_COUNT * 2, %si
    jb kdp_try_button
kdp_bar_missed:
    ret

kdp_plot:
    cmpw $SCREEN_WIDTH, %ax
    jae kdp_plot_outside
    cmpw $KDP_CANVAS_HEIGHT, %bx
    jae kdp_plot_outside
    pusha
    pushw %es
    movw %bx, %di
    shlw $8, %di
    shlw $6, %bx
    addw %bx, %di
    addw %ax, %di
    movw $KDP_CANVAS_SEGMENT, %ax
    movw %ax, %es
    movb kdp_stroke_color, %al
    movb %al, %es:(%di)
    popw %es
    popa
kdp_plot_outside:
    ret

kdp_draw_line:
    pusha
    movw %ax, kdp_line_end_x
    movw %bx, kdp_line_end_y
    movw kdp_last_x, %cx
    movw kdp_last_y, %dx
    subw %cx, %ax
    movw $1, %si
    jns kdp_line_x_step_known
    negw %ax
    movw $-1, %si
kdp_line_x_step_known:
    movw %ax, kdp_line_width
    movw %si, kdp_line_step_x
    movw kdp_line_end_y, %ax
    subw %dx, %ax
    movw $1, %si
    jns kdp_line_y_step_known
    negw %ax
    movw $-1, %si
kdp_line_y_step_known:
    negw %ax
    movw %ax, kdp_line_negative_height
    movw %si, kdp_line_step_y
    movw kdp_line_width, %bp
    addw kdp_line_negative_height, %bp
kdp_line_point:
    movw %cx, %ax
    movw %dx, %bx
    call kdp_plot
    cmpw kdp_line_end_x, %cx
    jne kdp_line_continues
    cmpw kdp_line_end_y, %dx
    je kdp_line_done
kdp_line_continues:
    movw %bp, %di
    shlw $1, %di
    cmpw kdp_line_negative_height, %di
    jl kdp_line_x_kept
    addw kdp_line_negative_height, %bp
    addw kdp_line_step_x, %cx
kdp_line_x_kept:
    cmpw kdp_line_width, %di
    jg kdp_line_point
    addw kdp_line_width, %bp
    addw kdp_line_step_y, %dx
    jmp kdp_line_point
kdp_line_done:
    popa
    ret

kdp_draw_screen:
    pushw %ds
    movw $KDP_CANVAS_SEGMENT, %ax
    movw %ax, %ds
    xorw %si, %si
    movw $KDP_CANVAS_SCREEN_OFFSET, %di
    movw $KDP_CANVAS_WORDS, %cx
    rep movsw
    popw %ds
    call kdp_draw_bar
    call kdp_draw_message
    call kdp_draw_pointer
    ret

kdp_draw_bar:
    movb $KDP_BAR_COLOR, draw_color
    xorw %ax, %ax
    xorw %bx, %bx
    movw $SCREEN_WIDTH, %cx
    movw $KDP_BAR_HEIGHT, %dx
    call fill_rect
    movb $KDP_FIRST_PAINT_COLOR, %bl
    movw $KDP_SWATCH_X, %ax
kdp_draw_swatch:
    pushw %bx
    cmpb kdp_current_color, %bl
    jne kdp_swatch_unselected
    movb $KDP_SELECTION_COLOR, draw_color
    pushw %ax
    subw $KDP_SELECTION_BORDER, %ax
    movw $KDP_SWATCH_Y - KDP_SELECTION_BORDER, %bx
    movw $KDP_SWATCH_WIDTH + 2 * KDP_SELECTION_BORDER, %cx
    movw $KDP_SWATCH_HEIGHT + 2 * KDP_SELECTION_BORDER, %dx
    call fill_rect
    popw %ax
    popw %bx
    pushw %bx
kdp_swatch_unselected:
    movb %bl, draw_color
    movw $KDP_SWATCH_Y, %bx
    movw $KDP_SWATCH_WIDTH, %cx
    movw $KDP_SWATCH_HEIGHT, %dx
    call fill_rect
    popw %bx
    addw $KDP_SWATCH_SPACING, %ax
    incb %bl
    cmpb $KDP_FIRST_PAINT_COLOR + KDP_PAINT_COLORS, %bl
    jb kdp_draw_swatch
    xorw %si, %si
kdp_draw_button:
    movb $KDP_BUTTON_COLOR, draw_color
    movw kdp_button_x(%si), %ax
    subw $KDP_BUTTON_PADDING, %ax
    movw $KDP_BUTTON_Y, %bx
    movw kdp_button_width(%si), %cx
    addw $KDP_BUTTON_PADDING * 2, %cx
    movw $KDP_BUTTON_HEIGHT, %dx
    call fill_rect
    pushw %si
    movw kdp_button_x(%si), %ax
    movw $KDP_BUTTON_TEXT_Y, %bx
    movb $KDP_BUTTON_TEXT_COLOR, %cl
    movw $1, %dx
    movw kdp_button_labels(%si), %si
    call print_at
    popw %si
    addw $2, %si
    cmpw $KDP_BUTTON_COUNT * 2, %si
    jb kdp_draw_button
    ret

kdp_draw_message:
    cmpw $0, kdp_message_timer
    je kdp_message_drawn
    decw kdp_message_timer
    movw kdp_message_text, %si
    call string_length
    shlw $3, %cx
    addw $KDP_MESSAGE_PADDING * 2, %cx
    movw $SCREEN_WIDTH, %ax
    subw %cx, %ax
    shrw $1, %ax
    movw $KDP_MESSAGE_Y - KDP_MESSAGE_PADDING, %bx
    movw $GLYPH_SIZE + KDP_MESSAGE_PADDING * 2, %dx
    movb $KDP_MESSAGE_BOX_COLOR, draw_color
    call fill_rect
    movw $KDP_MESSAGE_Y, %bx
    movb $KDP_MESSAGE_COLOR, %cl
    movw $1, %dx
    call print_centered
kdp_message_drawn:
    ret

kdp_draw_pointer:
    movw kdp_pointer_x, %ax
    movw kdp_pointer_y, %bx
    movb $KDP_POINTER_OUTLINE_COLOR, %cl
    movw $kdp_pointer_outline, %si
    call kdp_draw_pointer_bits
    movb $KDP_POINTER_FILL_COLOR, %cl
    movw $kdp_pointer_fill, %si
    call kdp_draw_pointer_bits
    ret

kdp_draw_pointer_bits:
    pusha
    movw $KDP_POINTER_ROWS, %bp
kdp_pointer_row:
    cmpw $SCREEN_HEIGHT, %bx
    jae kdp_pointer_done
    movb (%si), %ch
    movw %bx, %di
    shlw $8, %di
    movw %bx, %dx
    shlw $6, %dx
    addw %dx, %di
    addw %ax, %di
    movw %ax, %dx
kdp_pointer_pixel:
    testb %ch, %ch
    jz kdp_pointer_row_done
    cmpw $SCREEN_WIDTH, %dx
    jae kdp_pointer_row_done
    shlb $1, %ch
    jnc kdp_pointer_pixel_skipped
    movb %cl, %es:(%di)
kdp_pointer_pixel_skipped:
    incw %di
    incw %dx
    jmp kdp_pointer_pixel
kdp_pointer_row_done:
    incw %si
    incw %bx
    decw %bp
    jnz kdp_pointer_row
kdp_pointer_done:
    popa
    ret

.include "kdpaint/mouse.s"
.include "kdpaint/disk.s"

kdp_save_label:             .asciz "SAVE"
kdp_load_label:             .asciz "LOAD"
kdp_clear_label:            .asciz "CLR"
kdp_no_mouse_text:          .asciz "NO PS/2 MOUSE: ARROWS + SPACE"
kdp_palette:                .byte 63, 2, 2
                            .byte 2, 2, 63
                            .byte 0, 0, 0
                            .byte 63, 63, 63
                            .byte 63, 0, 63
                            .byte 0, 63, 0
                            .byte 63, 63, 0
                            .byte 0, 63, 63
                            .byte 32, 32, 32
kdp_pointer_outline:        .byte 0x80, 0xC0, 0xA0, 0x90, 0x88, 0x84, 0x9E, 0xA0, 0xC0, 0x80
kdp_pointer_fill:           .byte 0x00, 0x00, 0x40, 0x60, 0x70, 0x78, 0x60, 0x40, 0x00, 0x00
kdp_current_color:          .byte KDP_START_COLOR
kdp_stroke_color:           .byte 0
kdp_canvas_ready:           .byte 0

.p2align 1
kdp_button_x:               .word KDP_SAVE_BUTTON_X, KDP_LOAD_BUTTON_X, KDP_CLEAR_BUTTON_X
kdp_button_width:           .word 32, 32, 24
kdp_button_labels:          .word kdp_save_label, kdp_load_label, kdp_clear_label
kdp_button_actions:         .word kdp_save, kdp_load, kdp_clear_canvas
kdp_pointer_fine_x:         .word 0
kdp_pointer_fine_y:         .word 0
kdp_pointer_x:              .word 0
kdp_pointer_y:              .word 0
kdp_buttons:                .word 0
kdp_previous_buttons:       .word 0
kdp_stroke_active:          .word 0
kdp_last_x:                 .word 0
kdp_last_y:                 .word 0
kdp_line_end_x:             .word 0
kdp_line_end_y:             .word 0
kdp_line_width:             .word 0
kdp_line_negative_height:   .word 0
kdp_line_step_x:            .word 0
kdp_line_step_y:            .word 0
kdp_message_text:           .word 0
kdp_message_timer:          .word 0
