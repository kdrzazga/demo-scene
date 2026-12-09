.equ SNAKE_CELL_SHIFT, 3
.equ SNAKE_BODY_SIZE, 7
.equ SNAKE_COLUMNS, 38
.equ SNAKE_ROWS, 21
.equ SNAKE_FIELD_X, 8
.equ SNAKE_FIELD_Y, 24
.equ SNAKE_WALL_LEFT, 4
.equ SNAKE_WALL_TOP, 20
.equ SNAKE_WALL_THICKNESS, 4
.equ SNAKE_WALL_RIGHT, SNAKE_FIELD_X + (SNAKE_COLUMNS << SNAKE_CELL_SHIFT)
.equ SNAKE_WALL_BOTTOM, SNAKE_FIELD_Y + (SNAKE_ROWS << SNAKE_CELL_SHIFT)
.equ SNAKE_WALL_SPAN_X, SNAKE_WALL_RIGHT + SNAKE_WALL_THICKNESS - SNAKE_WALL_LEFT
.equ SNAKE_WALL_SPAN_Y, SNAKE_WALL_BOTTOM + SNAKE_WALL_THICKNESS - SNAKE_WALL_TOP
.equ SNAKE_START_LENGTH, 3
.equ SNAKE_START_COLUMN, 17
.equ SNAKE_START_ROW, 10
.equ SNAKE_RING_MASK, 1023
.equ SNAKE_START_DELAY, 12
.equ SNAKE_MIN_DELAY, 3
.equ SNAKE_FOOD_PER_SPEEDUP, 5
.equ SNAKE_TOADSTOOL_SHRINK, 3
.equ SNAKE_SHORTEST, 1
.equ SNAKE_MAX_ITEMS, 10
.equ SNAKE_MIN_ITEMS, 4
.equ SNAKE_TOADSTOOL_ODDS, 8
.equ SNAKE_EXTRA_ITEM_ODDS, 25
.equ SNAKE_APPLE, 0
.equ SNAKE_TOADSTOOL, 1
.equ SNAKE_TOADSTOOL_LIFETIME, 90
.equ SNAKE_NOWHERE, 0xFFFF

snake_game:
snake_title:
    call flush_key_presses
snake_title_loop:
    call clear_back_buffer
    movw $28, %bx
    movb $YELLOW, %cl
    movw $5, %dx
    movw $snake_title_text, %si
    call print_centered
    movw $90, %bx
    movb $LIGHT_GREEN, %cl
    movw $1, %dx
    movw $snake_controls_text, %si
    call print_centered
    movw $106, %bx
    movb $LIGHT_RED, %cl
    movw $snake_food_text, %si
    call print_centered
    movw $122, %bx
    movb $LIGHT_MAGENTA, %cl
    movw $snake_toadstool_text, %si
    call print_centered
    movw $138, %bx
    movb $LIGHT_CYAN, %cl
    movw $snake_speedup_text, %si
    call print_centered
    movw $154, %bx
    movb $GREY, %cl
    movw $snake_deadly_text, %si
    call print_centered
    movw $176, %bx
    call draw_start_prompt
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je snake_exit
    cmpb $ACTION_START, %al
    jne snake_title_loop

    call snake_reset
    call flush_key_presses
snake_play_loop:
    call snake_handle_keys
    jc snake_exit
    decw snake_step_timer
    jnz snake_frame
    movw snake_step_delay, %ax
    movw %ax, snake_step_timer
    call snake_step
    jc snake_died
snake_frame:
    call snake_draw_scene
    call present_frame
    jmp snake_play_loop
snake_died:
    call flush_key_presses
snake_game_over_loop:
    call snake_draw_scene
    call draw_game_over_banner
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je snake_exit
    cmpb $ACTION_START, %al
    jne snake_game_over_loop
    jmp snake_title
snake_exit:
    ret

snake_reset:
    movw $SNAKE_START_LENGTH, snake_length
    movw $SNAKE_START_LENGTH - 1, snake_head
    xorw %bx, %bx
    movw $SNAKE_START_COLUMN | (SNAKE_START_ROW << 8), %ax
snake_lay_body:
    movw %ax, snake_positions(%bx)
    incb %al
    addw $2, %bx
    cmpw $SNAKE_START_LENGTH * 2, %bx
    jb snake_lay_body
    movw $1, snake_direction_x
    movw $0, snake_direction_y
    movw $1, snake_next_direction_x
    movw $0, snake_next_direction_y
    movw $0, snake_grow_pending
    movw $0, snake_food_eaten
    movw $SNAKE_START_DELAY, snake_step_delay
    movw $SNAKE_START_DELAY, snake_step_timer
    xorw %bx, %bx
snake_clear_item:
    movw $SNAKE_NOWHERE, snake_item_positions(%bx)
    addw $2, %bx
    cmpw $SNAKE_MAX_ITEMS * 2, %bx
    jb snake_clear_item
    movw $SNAKE_MAX_ITEMS - SNAKE_MIN_ITEMS + 1, %ax
    call random_below
    addw $SNAKE_MIN_ITEMS, %ax
    movw %ax, %cx
snake_initial_item:
    call snake_spawn_item
    loop snake_initial_item
    ret

snake_handle_keys:
    call read_key_press
    jz snake_keys_done
    cmpb $SCAN_ESC, %al
    je snake_escape
    cmpb $SCAN_UP, %al
    je snake_key_up
    cmpb $SCAN_W, %al
    je snake_key_up
    cmpb $SCAN_DOWN, %al
    je snake_key_down
    cmpb $SCAN_S, %al
    je snake_key_down
    cmpb $SCAN_LEFT, %al
    je snake_key_left
    cmpb $SCAN_A, %al
    je snake_key_left
    cmpb $SCAN_RIGHT, %al
    je snake_key_right
    cmpb $SCAN_D, %al
    je snake_key_right
    jmp snake_handle_keys
snake_key_up:
    xorw %ax, %ax
    movw $-1, %bx
    jmp snake_try_direction
snake_key_down:
    xorw %ax, %ax
    movw $1, %bx
    jmp snake_try_direction
snake_key_left:
    movw $-1, %ax
    xorw %bx, %bx
    jmp snake_try_direction
snake_key_right:
    movw $1, %ax
    xorw %bx, %bx
snake_try_direction:
    movw snake_direction_x, %cx
    addw %ax, %cx
    jnz snake_accept_direction
    movw snake_direction_y, %cx
    addw %bx, %cx
    jz snake_handle_keys
snake_accept_direction:
    movw %ax, snake_next_direction_x
    movw %bx, snake_next_direction_y
    jmp snake_handle_keys
snake_keys_done:
    clc
    ret
snake_escape:
    stc
    ret

snake_step:
    movw snake_next_direction_x, %ax
    movw %ax, snake_direction_x
    movw snake_next_direction_y, %ax
    movw %ax, snake_direction_y
    movw snake_head, %bx
    andw $SNAKE_RING_MASK, %bx
    shlw $1, %bx
    movw snake_positions(%bx), %ax
    addb snake_direction_x, %al
    addb snake_direction_y, %ah
    cmpb $SNAKE_COLUMNS, %al
    jae snake_crashed
    cmpb $SNAKE_ROWS, %ah
    jae snake_crashed
    movw snake_length, %cx
    cmpw $0, snake_grow_pending
    jne snake_check_self
    decw %cx
snake_check_self:
    call snake_body_contains
    jc snake_crashed
    incw snake_head
    movw snake_head, %bx
    andw $SNAKE_RING_MASK, %bx
    shlw $1, %bx
    movw %ax, snake_positions(%bx)
    cmpw $0, snake_grow_pending
    je snake_growth_done
    decw snake_grow_pending
    incw snake_length
snake_growth_done:
    call snake_eat_item_at
    call snake_update_items
    clc
    ret
snake_crashed:
    stc
    ret

snake_body_contains:
    pushw %bx
    pushw %cx
    pushw %dx
    movw snake_head, %dx
    jcxz snake_not_in_body
snake_check_segment:
    movw %dx, %bx
    andw $SNAKE_RING_MASK, %bx
    shlw $1, %bx
    cmpw snake_positions(%bx), %ax
    je snake_in_body
    decw %dx
    loop snake_check_segment
snake_not_in_body:
    popw %dx
    popw %cx
    popw %bx
    clc
    ret
snake_in_body:
    popw %dx
    popw %cx
    popw %bx
    stc
    ret

snake_random_free_cell:
    pushw %bx
    pushw %cx
snake_pick_cell:
    movw $SNAKE_ROWS, %ax
    call random_below
    movb %al, %bh
    movw $SNAKE_COLUMNS, %ax
    call random_below
    movb %bh, %ah
    movw snake_length, %cx
    call snake_body_contains
    jc snake_pick_cell
    xorw %bx, %bx
snake_check_item_cell:
    cmpw snake_item_positions(%bx), %ax
    je snake_pick_cell
    addw $2, %bx
    cmpw $SNAKE_MAX_ITEMS * 2, %bx
    jb snake_check_item_cell
    popw %cx
    popw %bx
    ret

snake_eat_food:
    pusha
    incw snake_grow_pending
    incw snake_food_eaten
    movw snake_food_eaten, %ax
    xorw %dx, %dx
    movw $SNAKE_FOOD_PER_SPEEDUP, %bx
    divw %bx
    testw %dx, %dx
    jnz snake_speed_kept
    cmpw $SNAKE_MIN_DELAY, snake_step_delay
    jbe snake_speed_kept
    decw snake_step_delay
snake_speed_kept:
    popa
    ret

snake_eat_toadstool:
    pusha
    movw snake_length, %ax
    subw $SNAKE_TOADSTOOL_SHRINK, %ax
    cmpw $SNAKE_SHORTEST, %ax
    jge snake_shrunk
    movw $SNAKE_SHORTEST, %ax
snake_shrunk:
    movw %ax, snake_length
    popa
    ret

snake_eat_item_at:
    pusha
    xorw %bx, %bx
snake_find_eaten_item:
    cmpw snake_item_positions(%bx), %ax
    jne snake_next_eaten_item
    movw $SNAKE_NOWHERE, snake_item_positions(%bx)
    cmpw $SNAKE_APPLE, snake_item_kinds(%bx)
    jne snake_eaten_toadstool
    call snake_eat_food
    jmp snake_item_eaten
snake_eaten_toadstool:
    call snake_eat_toadstool
    jmp snake_item_eaten
snake_next_eaten_item:
    addw $2, %bx
    cmpw $SNAKE_MAX_ITEMS * 2, %bx
    jb snake_find_eaten_item
snake_item_eaten:
    popa
    ret

snake_update_items:
    xorw %bx, %bx
snake_age_item:
    cmpw $SNAKE_NOWHERE, snake_item_positions(%bx)
    je snake_item_aged
    cmpw $SNAKE_TOADSTOOL, snake_item_kinds(%bx)
    jne snake_item_aged
    incw snake_item_ages(%bx)
    cmpw $SNAKE_TOADSTOOL_LIFETIME, snake_item_ages(%bx)
    jb snake_item_aged
    movw $SNAKE_NOWHERE, snake_item_positions(%bx)
snake_item_aged:
    addw $2, %bx
    cmpw $SNAKE_MAX_ITEMS * 2, %bx
    jb snake_age_item
snake_refill_items:
    call snake_count_items
    cmpw $SNAKE_MIN_ITEMS, %cx
    jae snake_maybe_extra_item
    call snake_spawn_item
    jmp snake_refill_items
snake_maybe_extra_item:
    movw $SNAKE_EXTRA_ITEM_ODDS, %ax
    call random_below
    testw %ax, %ax
    jnz snake_items_updated
    call snake_spawn_item
snake_items_updated:
    ret

snake_count_items:
    xorw %cx, %cx
    xorw %bx, %bx
snake_count_item:
    cmpw $SNAKE_NOWHERE, snake_item_positions(%bx)
    je snake_item_counted
    incw %cx
snake_item_counted:
    addw $2, %bx
    cmpw $SNAKE_MAX_ITEMS * 2, %bx
    jb snake_count_item
    ret

snake_spawn_item:
    pusha
    xorw %bx, %bx
snake_find_empty_slot:
    cmpw $SNAKE_NOWHERE, snake_item_positions(%bx)
    je snake_empty_slot_found
    addw $2, %bx
    cmpw $SNAKE_MAX_ITEMS * 2, %bx
    jb snake_find_empty_slot
    popa
    ret
snake_empty_slot_found:
    call snake_random_free_cell
    movw %ax, snake_item_positions(%bx)
    movw $0, snake_item_ages(%bx)
    movw $SNAKE_APPLE, snake_item_kinds(%bx)
    movw $SNAKE_TOADSTOOL_ODDS, %ax
    call random_below
    testw %ax, %ax
    jnz snake_item_spawned
    movw $SNAKE_TOADSTOOL, snake_item_kinds(%bx)
snake_item_spawned:
    popa
    ret

snake_cell_origin:
    movb %ah, %bl
    xorb %bh, %bh
    shlw $SNAKE_CELL_SHIFT, %bx
    addw $SNAKE_FIELD_Y, %bx
    xorb %ah, %ah
    shlw $SNAKE_CELL_SHIFT, %ax
    addw $SNAKE_FIELD_X, %ax
    ret

snake_draw_item:
    cmpw $SNAKE_NOWHERE, %ax
    je snake_item_drawn
    call snake_cell_origin
    movw $1, %dx
    movw $GLYPH_SIZE, %di
    call draw_bitmap
snake_item_drawn:
    ret

snake_draw_scene:
    call clear_back_buffer
    movw $8, %ax
    movw $HUD_TEXT_Y, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $snake_length_label_text, %si
    call print_at
    movw snake_length, %ax
    call format_number
    movw $64, %ax
    movb $YELLOW, %cl
    call print_at
    movw $128, %ax
    movb $WHITE, %cl
    movw $snake_speed_label_text, %si
    call print_at
    movw $SNAKE_START_DELAY + 1, %ax
    subw snake_step_delay, %ax
    call format_number
    addw $3, %si
    movw $176, %ax
    movb $YELLOW, %cl
    call print_at
    movb $GREY, draw_color
    movw $SNAKE_WALL_LEFT, %ax
    movw $SNAKE_WALL_TOP, %bx
    movw $SNAKE_WALL_SPAN_X, %cx
    movw $SNAKE_WALL_THICKNESS, %dx
    call fill_rect
    movw $SNAKE_WALL_BOTTOM, %bx
    call fill_rect
    movw $SNAKE_WALL_TOP, %bx
    movw $SNAKE_WALL_THICKNESS, %cx
    movw $SNAKE_WALL_SPAN_Y, %dx
    call fill_rect
    movw $SNAKE_WALL_RIGHT, %ax
    call fill_rect
    xorw %bp, %bp
snake_draw_items:
    movw snake_item_positions(%bp), %ax
    movb $LIGHT_RED, %cl
    movw $snake_apple_bitmap, %si
    cmpw $SNAKE_TOADSTOOL, snake_item_kinds(%bp)
    jne snake_item_look_known
    movb $LIGHT_MAGENTA, %cl
    movw $snake_toadstool_bitmap, %si
snake_item_look_known:
    call snake_draw_item
    addw $2, %bp
    cmpw $SNAKE_MAX_ITEMS * 2, %bp
    jb snake_draw_items
    movw snake_length, %cx
    movw snake_head, %bp
    movb $YELLOW, draw_color
snake_draw_segment:
    movw %bp, %bx
    andw $SNAKE_RING_MASK, %bx
    shlw $1, %bx
    movw snake_positions(%bx), %ax
    pushw %cx
    call snake_cell_origin
    movw $SNAKE_BODY_SIZE, %cx
    movw %cx, %dx
    call fill_rect
    popw %cx
    movb $LIGHT_GREEN, draw_color
    decw %bp
    loop snake_draw_segment
    ret

snake_title_text:           .asciz "SNAKE"
snake_controls_text:        .asciz "ARROWS/WASD STEER"
snake_food_text:            .asciz "APPLE: +1 LENGTH"
snake_toadstool_text:       .asciz "TOADSTOOL (RARE): -3 LENGTH"
snake_speedup_text:         .asciz "FASTER EVERY 5 APPLES"
snake_deadly_text:          .asciz "WALLS AND TAIL ARE DEADLY"
snake_length_label_text:    .asciz "LENGTH"
snake_speed_label_text:     .asciz "SPEED"
snake_apple_bitmap:         .byte 0x08, 0x10, 0x6C, 0xFE, 0xFE, 0xFE, 0x7C, 0x28
snake_toadstool_bitmap:     .byte 0x3C, 0x7E, 0xDB, 0xFF, 0x18, 0x18, 0x3C, 0x00

.p2align 1
snake_head:                 .word 0
snake_length:               .word 0
snake_grow_pending:         .word 0
snake_direction_x:          .word 0
snake_direction_y:          .word 0
snake_next_direction_x:     .word 0
snake_next_direction_y:     .word 0
snake_step_delay:           .word 0
snake_step_timer:           .word 0
snake_food_eaten:           .word 0
snake_item_positions:       .space SNAKE_MAX_ITEMS * 2
snake_item_kinds:           .space SNAKE_MAX_ITEMS * 2
snake_item_ages:            .space SNAKE_MAX_ITEMS * 2
snake_positions:            .space (SNAKE_RING_MASK + 1) * 2
