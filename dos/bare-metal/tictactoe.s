.equ TTT_CELL_SHIFT, 5
.equ TTT_CELL_INNER, 30
.equ TTT_MARK_INSET, 3
.equ TTT_MARK_SCALE, 3
.equ TTT_AREA_TOP, 24
.equ TTT_AREA_HEIGHT, 168
.equ TTT_EMPTY, 0
.equ TTT_PLAYER, 1
.equ TTT_COMPUTER, 2
.equ TTT_OUTSIDE, 0xFF
.equ TTT_BOARD_CHOICES, 5
.equ TTT_LEVEL_CHOICES, 2
.equ TTT_LEVEL_EASY, 0
.equ TTT_MAX_CELLS, 25
.equ TTT_IN_PLAY, 0
.equ TTT_PLAYER_WON, 1
.equ TTT_COMPUTER_WON, 2
.equ TTT_DRAW, 3
.equ TTT_COMPUTER_DELAY, 25
.equ TTT_LINE_LENGTH, 3
.equ TTT_CORNER_COUNT, 4
.equ TTT_CORNERS_WANTED, 3
.equ TTT_OPTION_LABEL_X, 88
.equ TTT_OPTION_VALUE_X, 184
.equ TTT_OPTION_BOARD_Y, 92
.equ TTT_OPTION_LEVEL_Y, 108

tictactoe_game:
ttt_options:
    call flush_key_presses
ttt_options_loop:
    call clear_back_buffer
    movw $28, %bx
    movb $YELLOW, %cl
    movw $3, %dx
    movw $ttt_title_text, %si
    call print_centered
    movw $TTT_OPTION_BOARD_Y, %bx
    movw $ttt_board_label_text, %si
    xorw %bp, %bp
    movw ttt_board_choice, %di
    shlw $1, %di
    movw ttt_board_names(%di), %di
    call ttt_draw_option
    movw $TTT_OPTION_LEVEL_Y, %bx
    movw $ttt_level_label_text, %si
    movw $1, %bp
    movw ttt_level_choice, %di
    shlw $1, %di
    movw ttt_level_names(%di), %di
    call ttt_draw_option
    movw $136, %bx
    movb $LIGHT_CYAN, %cl
    movw $1, %dx
    movw $ttt_rule_text, %si
    call print_centered
    movw $150, %bx
    movb $LIGHT_GREEN, %cl
    movw $ttt_controls_text, %si
    call print_centered
    movw $164, %bx
    movb $GREY, %cl
    movw $ttt_options_help_text, %si
    call print_centered
    movw $182, %bx
    call draw_start_prompt
    call present_frame
    call read_key_press
    jz ttt_options_loop
    cmpb $SCAN_ESC, %al
    je ttt_exit
    cmpb $SCAN_SPACE, %al
    je ttt_new_game
    cmpb $SCAN_ENTER, %al
    je ttt_new_game
    call ttt_change_option
    jmp ttt_options_loop

ttt_new_game:
    movw ttt_board_choice, %bx
    movb ttt_board_columns(%bx), %al
    xorb %ah, %ah
    movw %ax, ttt_columns
    movb ttt_board_rows(%bx), %al
    movw %ax, ttt_rows
    imulw ttt_columns, %ax
    movw %ax, ttt_cell_count
    movw ttt_columns, %ax
    shlw $TTT_CELL_SHIFT, %ax
    negw %ax
    addw $SCREEN_WIDTH, %ax
    sarw $1, %ax
    movw %ax, ttt_origin_x
    movw ttt_rows, %ax
    shlw $TTT_CELL_SHIFT, %ax
    negw %ax
    addw $TTT_AREA_HEIGHT, %ax
    sarw $1, %ax
    addw $TTT_AREA_TOP, %ax
    movw %ax, ttt_origin_y
    movw $0, ttt_corner_cells
    movw ttt_columns, %ax
    decw %ax
    movw %ax, ttt_corner_cells + 2
    movw ttt_cell_count, %ax
    subw ttt_columns, %ax
    movw %ax, ttt_corner_cells + 4
    movw ttt_cell_count, %ax
    decw %ax
    movw %ax, ttt_corner_cells + 6
    xorw %bx, %bx
ttt_clear_cell:
    movb $TTT_EMPTY, ttt_cells(%bx)
    incw %bx
    cmpw $TTT_MAX_CELLS, %bx
    jb ttt_clear_cell
    movw $0, ttt_cursor_row
    movw $0, ttt_cursor_column
    movw $0, ttt_moves_made
    movw $TTT_IN_PLAY, ttt_result
    movw $0, ttt_computer_wait
    movw $0, ttt_computer_corners
    call flush_key_presses

ttt_play_loop:
    call ttt_draw_scene
    call present_frame
    cmpw $TTT_IN_PLAY, ttt_result
    jne ttt_finished_input
    cmpw $0, ttt_computer_wait
    je ttt_player_input
    call read_key_press
    cmpb $SCAN_ESC, %al
    je ttt_exit
    decw ttt_computer_wait
    jnz ttt_play_loop
    call ttt_choose_computer_cell
    movb $TTT_COMPUTER, %dl
    movw $TTT_COMPUTER_WON, %cx
    call ttt_place_mark
    jmp ttt_play_loop
ttt_player_input:
    call read_key_press
    jz ttt_play_loop
    cmpb $SCAN_ESC, %al
    je ttt_exit
    cmpb $SCAN_SPACE, %al
    je ttt_player_place
    cmpb $SCAN_ENTER, %al
    je ttt_player_place
    call ttt_move_cursor
    jmp ttt_play_loop
ttt_player_place:
    movw ttt_cursor_row, %si
    imulw ttt_columns, %si
    addw ttt_cursor_column, %si
    cmpb $TTT_EMPTY, ttt_cells(%si)
    jne ttt_play_loop
    movb $TTT_PLAYER, %dl
    movw $TTT_PLAYER_WON, %cx
    call ttt_place_mark
    cmpw $TTT_IN_PLAY, ttt_result
    jne ttt_play_loop
    movw $TTT_COMPUTER_DELAY, ttt_computer_wait
    jmp ttt_play_loop
ttt_finished_input:
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je ttt_exit
    cmpb $ACTION_START, %al
    jne ttt_play_loop
    jmp ttt_options
ttt_exit:
    ret

ttt_draw_option:
    movw $1, %dx
    movb $GREY, %cl
    cmpw ttt_option_row, %bp
    jne ttt_option_label_color_set
    movb $WHITE, %cl
ttt_option_label_color_set:
    movw $TTT_OPTION_LABEL_X, %ax
    call print_at
    movw %di, %si
    movw $TTT_OPTION_VALUE_X, %ax
    movb $YELLOW, %cl
    call print_at
    cmpw ttt_option_row, %bp
    jne ttt_option_drawn
    movb $WHITE, %cl
    movw $TTT_OPTION_VALUE_X - 16, %ax
    movw $ttt_left_arrow_text, %si
    call print_at
    movw $TTT_OPTION_VALUE_X + 56, %ax
    movw $ttt_right_arrow_text, %si
    call print_at
ttt_option_drawn:
    ret

ttt_change_option:
    cmpb $SCAN_UP, %al
    je ttt_switch_option_row
    cmpb $SCAN_W, %al
    je ttt_switch_option_row
    cmpb $SCAN_DOWN, %al
    je ttt_switch_option_row
    cmpb $SCAN_S, %al
    je ttt_switch_option_row
    movw $1, %dx
    cmpb $SCAN_RIGHT, %al
    je ttt_step_option
    cmpb $SCAN_D, %al
    je ttt_step_option
    movw $-1, %dx
    cmpb $SCAN_LEFT, %al
    je ttt_step_option
    cmpb $SCAN_A, %al
    je ttt_step_option
    ret
ttt_switch_option_row:
    xorw $1, ttt_option_row
    ret
ttt_step_option:
    cmpw $0, ttt_option_row
    jne ttt_step_level
    movw $ttt_board_choice, %si
    movw $TTT_BOARD_CHOICES, %cx
    jmp ttt_step_choice
ttt_step_level:
    movw $ttt_level_choice, %si
    movw $TTT_LEVEL_CHOICES, %cx
ttt_step_choice:
    movw (%si), %ax
    addw %dx, %ax
    addw %cx, %ax
    xorw %dx, %dx
    divw %cx
    movw %dx, (%si)
    ret

ttt_move_cursor:
    cmpb $SCAN_UP, %al
    je ttt_cursor_up
    cmpb $SCAN_W, %al
    je ttt_cursor_up
    cmpb $SCAN_DOWN, %al
    je ttt_cursor_down
    cmpb $SCAN_S, %al
    je ttt_cursor_down
    cmpb $SCAN_LEFT, %al
    je ttt_cursor_left
    cmpb $SCAN_A, %al
    je ttt_cursor_left
    cmpb $SCAN_RIGHT, %al
    je ttt_cursor_right
    cmpb $SCAN_D, %al
    je ttt_cursor_right
    ret
ttt_cursor_up:
    cmpw $0, ttt_cursor_row
    je ttt_cursor_moved
    decw ttt_cursor_row
    ret
ttt_cursor_down:
    movw ttt_cursor_row, %ax
    incw %ax
    cmpw ttt_rows, %ax
    jae ttt_cursor_moved
    movw %ax, ttt_cursor_row
    ret
ttt_cursor_left:
    cmpw $0, ttt_cursor_column
    je ttt_cursor_moved
    decw ttt_cursor_column
    ret
ttt_cursor_right:
    movw ttt_cursor_column, %ax
    incw %ax
    cmpw ttt_columns, %ax
    jae ttt_cursor_moved
    movw %ax, ttt_cursor_column
ttt_cursor_moved:
    ret

ttt_place_mark:
    movb %dl, ttt_cells(%si)
    incw ttt_moves_made
    call ttt_has_three
    jnc ttt_check_full_board
    movw %cx, ttt_result
    pushw %si
    movw $ttt_player_win_sound, %si
    cmpw $TTT_PLAYER_WON, %cx
    je ttt_result_sound_known
    movw $ttt_computer_win_sound, %si
ttt_result_sound_known:
    call sound_play
    popw %si
    call flush_key_presses
    ret
ttt_check_full_board:
    movw ttt_moves_made, %ax
    cmpw ttt_cell_count, %ax
    jb ttt_mark_placed
    movw $TTT_DRAW, ttt_result
    call flush_key_presses
ttt_mark_placed:
    ret

ttt_choose_computer_cell:
    cmpw $TTT_LEVEL_EASY, ttt_level_choice
    je ttt_first_free_cell
    xorw %si, %si
    movb $TTT_COMPUTER, %dl
ttt_try_winning_cell:
    cmpb $TTT_EMPTY, ttt_cells(%si)
    jne ttt_next_winning_cell
    movb %dl, ttt_cells(%si)
    call ttt_has_three
    movb $TTT_EMPTY, ttt_cells(%si)
    jc ttt_cell_chosen
ttt_next_winning_cell:
    incw %si
    cmpw ttt_cell_count, %si
    jb ttt_try_winning_cell
    cmpw $TTT_CORNERS_WANTED, ttt_computer_corners
    jae ttt_first_free_cell
    xorw %bx, %bx
ttt_try_corner:
    movw ttt_corner_cells(%bx), %si
    cmpb $TTT_EMPTY, ttt_cells(%si)
    je ttt_corner_chosen
    addw $2, %bx
    cmpw $TTT_CORNER_COUNT * 2, %bx
    jb ttt_try_corner
ttt_first_free_cell:
    xorw %si, %si
ttt_find_free_cell:
    cmpb $TTT_EMPTY, ttt_cells(%si)
    je ttt_cell_chosen
    incw %si
    jmp ttt_find_free_cell
ttt_corner_chosen:
    incw ttt_computer_corners
ttt_cell_chosen:
    ret

ttt_cell_at:
    cmpw $0, %ax
    jl ttt_cell_outside
    cmpw ttt_rows, %ax
    jge ttt_cell_outside
    cmpw $0, %bx
    jl ttt_cell_outside
    cmpw ttt_columns, %bx
    jge ttt_cell_outside
    pushw %si
    movw %ax, %si
    imulw ttt_columns, %si
    addw %bx, %si
    movb ttt_cells(%si), %al
    popw %si
    ret
ttt_cell_outside:
    movb $TTT_OUTSIDE, %al
    ret

ttt_has_three:
    pusha
    movw $0, ttt_scan_row
ttt_scan_rows:
    movw $0, ttt_scan_column
ttt_scan_columns:
    movw $ttt_directions, %si
ttt_scan_directions:
    movw ttt_scan_row, %di
    movw ttt_scan_column, %bp
    movw $TTT_LINE_LENGTH, %cx
ttt_scan_line:
    movw %di, %ax
    movw %bp, %bx
    call ttt_cell_at
    cmpb %dl, %al
    jne ttt_next_direction
    addw (%si), %di
    addw 2(%si), %bp
    loop ttt_scan_line
    popa
    stc
    ret
ttt_next_direction:
    addw $4, %si
    cmpw $ttt_directions_end, %si
    jb ttt_scan_directions
    incw ttt_scan_column
    movw ttt_scan_column, %ax
    cmpw ttt_columns, %ax
    jb ttt_scan_columns
    incw ttt_scan_row
    movw ttt_scan_row, %ax
    cmpw ttt_rows, %ax
    jb ttt_scan_rows
    popa
    clc
    ret

ttt_draw_scene:
    call clear_back_buffer
    movw $8, %ax
    movw $HUD_TEXT_Y, %bx
    movb $LIGHT_GREEN, %cl
    movw $1, %dx
    movw $ttt_you_text, %si
    call print_at
    movw $72, %ax
    movb $LIGHT_RED, %cl
    movw $ttt_computer_text, %si
    call print_at
    movw ttt_level_choice, %si
    shlw $1, %si
    movw ttt_level_names(%si), %si
    movw $152, %ax
    movb $GREY, %cl
    call print_at
    movw $0, ttt_draw_row
ttt_draw_rows:
    movw $0, ttt_draw_column
ttt_draw_columns:
    movw ttt_draw_row, %ax
    movw ttt_draw_column, %bx
    call ttt_cell_at
    movb %al, ttt_draw_mark
    movb $DARK_GREY, draw_color
    cmpw $TTT_IN_PLAY, ttt_result
    jne ttt_cell_color_set
    movw ttt_draw_row, %ax
    cmpw ttt_cursor_row, %ax
    jne ttt_cell_color_set
    movw ttt_draw_column, %ax
    cmpw ttt_cursor_column, %ax
    jne ttt_cell_color_set
    movb $BLUE, draw_color
ttt_cell_color_set:
    movw ttt_draw_column, %ax
    shlw $TTT_CELL_SHIFT, %ax
    addw ttt_origin_x, %ax
    incw %ax
    movw ttt_draw_row, %bx
    shlw $TTT_CELL_SHIFT, %bx
    addw ttt_origin_y, %bx
    incw %bx
    movw $TTT_CELL_INNER, %cx
    movw %cx, %dx
    call fill_rect
    addw $TTT_MARK_INSET, %ax
    addw $TTT_MARK_INSET, %bx
    movw $TTT_MARK_SCALE, %dx
    movw $GLYPH_SIZE, %di
    cmpb $TTT_PLAYER, ttt_draw_mark
    jne ttt_not_cross
    movb $LIGHT_GREEN, %cl
    movw $ttt_cross_bitmap, %si
    call draw_bitmap
    jmp ttt_cell_drawn
ttt_not_cross:
    cmpb $TTT_COMPUTER, ttt_draw_mark
    jne ttt_cell_drawn
    movb $LIGHT_RED, %cl
    movw $ttt_nought_bitmap, %si
    call draw_bitmap
ttt_cell_drawn:
    incw ttt_draw_column
    movw ttt_draw_column, %ax
    cmpw ttt_columns, %ax
    jb ttt_draw_columns
    incw ttt_draw_row
    movw ttt_draw_row, %ax
    cmpw ttt_rows, %ax
    jb ttt_draw_rows
    cmpw $TTT_IN_PLAY, ttt_result
    je ttt_scene_drawn
    movb $BLUE, draw_color
    movw $40, %ax
    movw $80, %bx
    movw $240, %cx
    movw $56, %dx
    call fill_rect
    movw ttt_result, %si
    shlw $1, %si
    movw ttt_result_texts(%si), %si
    movw $88, %bx
    movb $YELLOW, %cl
    movw $2, %dx
    call print_centered
    movw $116, %bx
    call draw_start_prompt
ttt_scene_drawn:
    ret

ttt_title_text:         .asciz "TIC TAC TOE"
ttt_board_label_text:   .asciz "BOARD"
ttt_level_label_text:   .asciz "LEVEL"
ttt_left_arrow_text:    .asciz "<"
ttt_right_arrow_text:   .asciz ">"
ttt_rule_text:          .asciz "3 IN A ROW OR DIAGONAL WINS"
ttt_controls_text:      .asciz "ARROWS/WASD MOVE - SPACE PLACES X"
ttt_options_help_text:  .asciz "UP/DOWN PICK - LEFT/RIGHT CHANGE"
ttt_you_text:           .asciz "YOU X"
ttt_computer_text:      .asciz "CPU O"
ttt_you_win_text:       .asciz "YOU WIN!"
ttt_computer_wins_text: .asciz "COMPUTER WINS"
ttt_draw_text:          .asciz "DRAW"
ttt_3x3_text:           .asciz "3X3"
ttt_4x4_text:           .asciz "4X4"
ttt_5x5_text:           .asciz "5X5"
ttt_5x3_text:           .asciz "5X3"
ttt_4x5_text:           .asciz "4X5"
ttt_easy_text:          .asciz "EASY"
ttt_normal_text:        .asciz "NORMAL"
ttt_board_columns:      .byte 3, 4, 5, 5, 4
ttt_board_rows:         .byte 3, 4, 5, 3, 5
ttt_cross_bitmap:       .byte 0xC3, 0xE7, 0x7E, 0x3C, 0x3C, 0x7E, 0xE7, 0xC3
ttt_nought_bitmap:      .byte 0x3C, 0x7E, 0xE7, 0xC3, 0xC3, 0xE7, 0x7E, 0x3C
ttt_draw_mark:          .byte 0
ttt_cells:              .space TTT_MAX_CELLS

.p2align 1
ttt_board_names:        .word ttt_3x3_text, ttt_4x4_text, ttt_5x5_text, ttt_5x3_text, ttt_4x5_text
ttt_level_names:        .word ttt_easy_text, ttt_normal_text
ttt_result_texts:       .word 0, ttt_you_win_text, ttt_computer_wins_text, ttt_draw_text
ttt_directions:         .word 0, 1, 1, 0, 1, 1, 1, -1
ttt_directions_end:
ttt_corner_cells:       .word 0, 0, 0, 0
ttt_board_choice:       .word 0
ttt_level_choice:       .word 1
ttt_option_row:         .word 0
ttt_columns:            .word 3
ttt_rows:               .word 3
ttt_cell_count:         .word 9
ttt_origin_x:           .word 0
ttt_origin_y:           .word 0
ttt_cursor_row:         .word 0
ttt_cursor_column:      .word 0
ttt_moves_made:         .word 0
ttt_result:             .word 0
ttt_player_win_sound:   .word 2280, 8, 1810, 8, 1522, 8, 1140, 18, 0, 0
ttt_computer_win_sound: .word 3044, 10, 3620, 10, 4560, 10, 9121, 26, 0, 0
ttt_computer_wait:      .word 0
ttt_computer_corners:   .word 0
ttt_scan_row:           .word 0
ttt_scan_column:        .word 0
ttt_draw_row:           .word 0
ttt_draw_column:        .word 0
