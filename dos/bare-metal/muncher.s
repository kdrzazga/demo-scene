.equ MUN_COLUMNS, 40
.equ MUN_ROWS, 41
.equ MUN_TILE_COUNT, MUN_COLUMNS * MUN_ROWS
.equ MUN_TILE_SHIFT, 3
.equ MUN_TILE_SIZE, 8
.equ MUN_TILE_MASK, 7
.equ MUN_HALF_TILE, 4
.equ MUN_MAZE_WIDTH, MUN_COLUMNS * MUN_TILE_SIZE
.equ MUN_MAZE_HEIGHT, MUN_ROWS * MUN_TILE_SIZE
.equ MUN_VIEW_TOP, 16
.equ MUN_VIEW_HEIGHT, SCREEN_HEIGHT - MUN_VIEW_TOP
.equ MUN_CAMERA_MAX, MUN_MAZE_HEIGHT - MUN_VIEW_HEIGHT
.equ MUN_SPRITE_ROWS, 8
.equ MUN_SPRITE_SHIFT, 3

.equ MUN_WALL, 0x23
.equ MUN_DOOR, 0x2D
.equ MUN_DOT, 0x2E
.equ MUN_PELLET, 0x6F
.equ MUN_EMPTY, 0x20

.equ MUN_UP, 0
.equ MUN_LEFT, 1
.equ MUN_DOWN, 2
.equ MUN_RIGHT, 3
.equ MUN_DIRECTION_COUNT, 4
.equ MUN_REVERSE, 2

.equ MUN_RUSH, 0
.equ MUN_SCOUT, 1
.equ MUN_WEDGE, 2
.equ MUN_DRIFT, 3
.equ MUN_GHOST_COUNT, 4

.equ MUN_START_LIVES, 100
.equ MUN_DOT_POINTS, 1
.equ MUN_GHOST_POINTS, 10
.equ MUN_PLAYER_START_X, 19 * MUN_TILE_SIZE
.equ MUN_PLAYER_START_Y, 29 * MUN_TILE_SIZE
.equ MUN_GHOST_EXIT_X, 19 * MUN_TILE_SIZE
.equ MUN_GHOST_EXIT_Y, 17 * MUN_TILE_SIZE
.equ MUN_HOUSE_Y, 19 * MUN_TILE_SIZE

.equ MUN_SPEED_SHIFT, 3
.equ MUN_SPEED_FRACTION_MASK, 7
.equ MUN_PLAYER_SPEED, 6
.equ MUN_GHOST_SPEED, 4
.equ MUN_FRIGHTENED_SPEED, 2
.equ MUN_FRIGHT_FRAMES, 420
.equ MUN_FRIGHT_WARNING_FRAMES, 140
.equ MUN_EATEN_WAIT_FRAMES, 210
.equ MUN_CAUGHT_PAUSE_FRAMES, 70
.equ MUN_CATCH_DISTANCE, 6

.equ MUN_SCOUT_LEAD_SHIFT, 2
.equ MUN_WEDGE_LEAD_SHIFT, 1
.equ MUN_DRIFT_SHY_DISTANCE_SQUARED, 64
.equ MUN_DRIFT_CORNER_COLUMN, 1
.equ MUN_DRIFT_CORNER_ROW, 39
.equ MUN_TARGET_MIN, -40
.equ MUN_TARGET_MAX, 80
.equ MUN_FAR_AWAY, 0xFFFF
.equ MUN_DISTANCE_LIMIT, 0xFFFE

.equ MUN_MOUTH_BIT, 8
.equ MUN_SKIRT_BIT, 8
.equ MUN_FLASH_BIT, 16
.equ MUN_PELLET_BLINK_BIT, 16

.equ MUN_WALL_COLOR, BLUE
.equ MUN_DOT_COLOR, GREY
.equ MUN_PELLET_COLOR, WHITE
.equ MUN_DOOR_COLOR, BROWN
.equ MUN_PLAYER_COLOR, YELLOW
.equ MUN_FRIGHTENED_COLOR, 9
.equ MUN_FLASH_COLOR, WHITE
.equ MUN_FLASH_FACE_COLOR, LIGHT_RED
.equ MUN_EYE_COLOR, WHITE
.equ MUN_PUPIL_COLOR, BLUE

.equ MUN_SCORE_LABEL_X, 8
.equ MUN_SCORE_X, 56
.equ MUN_LIVES_LABEL_X, 112
.equ MUN_LIVES_X, 160
.equ MUN_WELCOME_SPRITE_X, 12
.equ MUN_WELCOME_NAME_X, 28
.equ MUN_WELCOME_TEXT_X, 80
.equ MUN_WELCOME_FIRST_GHOST_Y, 50
.equ MUN_WELCOME_GHOST_SPACING, 22
.equ MUN_WELCOME_LINE_SPACING, 9

muncher_game:
muncher_title:
    call flush_key_presses
muncher_title_loop:
    call muncher_draw_welcome
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je muncher_exit
    cmpb $ACTION_START, %al
    jne muncher_title_loop

    call muncher_new_game
    call flush_key_presses
muncher_play_loop:
    call muncher_handle_keys
    jc muncher_exit
    call muncher_update
    call muncher_draw_scene
    call present_frame
    cmpw $0, muncher_lives
    je muncher_lost
    cmpw $0, muncher_dots_left
    je muncher_won
    jmp muncher_play_loop
muncher_lost:
    call flush_key_presses
muncher_lost_loop:
    call muncher_draw_scene
    call draw_game_over_banner
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je muncher_exit
    cmpb $ACTION_START, %al
    jne muncher_lost_loop
    jmp muncher_title
muncher_won:
    call flush_key_presses
muncher_won_loop:
    call muncher_draw_scene
    movw $70, %bx
    movb $YELLOW, %cl
    movw $3, %dx
    movw $muncher_won_text, %si
    call print_centered
    movw $130, %bx
    call draw_start_prompt
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je muncher_exit
    cmpb $ACTION_START, %al
    jne muncher_won_loop
    jmp muncher_title
muncher_exit:
    ret

muncher_draw_welcome:
    call clear_back_buffer
    movw $6, %bx
    movb $YELLOW, %cl
    movw $3, %dx
    movw $muncher_title_text, %si
    call print_centered
    movw $36, %bx
    movb $GREY, %cl
    movw $1, %dx
    movw $muncher_intro_text, %si
    call print_centered
    xorw %bp, %bp
    movw $MUN_WELCOME_FIRST_GHOST_Y, %bx
muncher_welcome_ghost:
    pushw %bx
    movw $MUN_WELCOME_SPRITE_X, %ax
    movb muncher_ghost_colors(%bp), %cl
    movw $1, %dx
    movw $muncher_ghost_body, %si
    movw $MUN_SPRITE_ROWS, %di
    call draw_bitmap
    movb $MUN_EYE_COLOR, %cl
    movw $muncher_ghost_eyes, %si
    call draw_bitmap
    movb $MUN_PUPIL_COLOR, %cl
    movw $muncher_pupils + MUN_RIGHT * MUN_SPRITE_ROWS, %si
    call draw_bitmap
    movw $MUN_WELCOME_NAME_X, %ax
    movb muncher_ghost_colors(%bp), %cl
    movw muncher_ghost_names(%bp), %si
    call print_at
    movw $MUN_WELCOME_TEXT_X, %ax
    movb $WHITE, %cl
    movw muncher_ghost_first_lines(%bp), %si
    call print_at
    addw $MUN_WELCOME_LINE_SPACING, %bx
    movb $GREY, %cl
    movw muncher_ghost_second_lines(%bp), %si
    call print_at
    popw %bx
    addw $MUN_WELCOME_GHOST_SPACING, %bx
    addw $2, %bp
    cmpw $MUN_GHOST_COUNT * 2, %bp
    jb muncher_welcome_ghost
    movw $142, %bx
    movb $WHITE, %cl
    movw $muncher_points_text, %si
    call print_centered
    movw $154, %bx
    movb $LIGHT_CYAN, %cl
    movw $muncher_pellet_text, %si
    call print_centered
    movw $166, %bx
    movb $GREY, %cl
    movw $muncher_controls_text, %si
    call print_centered
    movw $184, %bx
    call draw_start_prompt
    ret

muncher_new_game:
    pushw %es
    pushw %ds
    popw %es
    movw $muncher_maze, %si
    movw $muncher_tiles, %di
    movw $MUN_TILE_COUNT, %cx
    rep movsb
    popw %es
    xorw %cx, %cx
    xorw %bx, %bx
muncher_count_dot:
    movb muncher_tiles(%bx), %al
    cmpb $MUN_DOT, %al
    je muncher_dot_counted
    cmpb $MUN_PELLET, %al
    jne muncher_next_count
muncher_dot_counted:
    incw %cx
muncher_next_count:
    incw %bx
    cmpw $MUN_TILE_COUNT, %bx
    jb muncher_count_dot
    movw %cx, muncher_dots_left
    movw $0, muncher_score
    movw $MUN_START_LIVES, muncher_lives
    call muncher_reset_positions
    ret

muncher_reset_positions:
    movw $MUN_PLAYER_START_X, muncher_player_x
    movw $MUN_PLAYER_START_Y, muncher_player_y
    movw $MUN_LEFT, muncher_player_direction
    movw $MUN_LEFT, muncher_player_wanted
    movw $0, muncher_player_moving
    movw $0, muncher_player_fraction
    movw $0, muncher_fright_timer
    movw $0, muncher_pause_timer
    xorw %bp, %bp
muncher_reset_ghost:
    movw muncher_ghost_start_waits(%bp), %ax
    call muncher_put_ghost_in_house
    addw $2, %bp
    cmpw $MUN_GHOST_COUNT * 2, %bp
    jb muncher_reset_ghost
    ret

muncher_put_ghost_in_house:
    movw $1, muncher_ghost_home(%bp)
    movw %ax, muncher_ghost_wait(%bp)
    movw muncher_ghost_house_x(%bp), %ax
    movw %ax, muncher_ghost_x(%bp)
    movw $MUN_HOUSE_Y, muncher_ghost_y(%bp)
    movw $MUN_LEFT, muncher_ghost_direction(%bp)
    movw $0, muncher_ghost_fraction(%bp)
    movw $0, muncher_ghost_frightened(%bp)
    ret

muncher_release_ghost:
    movw $0, muncher_ghost_home(%bp)
    movw $MUN_GHOST_EXIT_X, muncher_ghost_x(%bp)
    movw $MUN_GHOST_EXIT_Y, muncher_ghost_y(%bp)
    movw $MUN_LEFT, muncher_ghost_direction(%bp)
    movw $0, muncher_ghost_fraction(%bp)
    movw $0, muncher_ghost_frightened(%bp)
    ret

muncher_handle_keys:
    call read_key_press
    jz muncher_keys_done
    cmpb $SCAN_ESC, %al
    je muncher_escape
    movw $MUN_UP, %dx
    cmpb $SCAN_UP, %al
    je muncher_want_direction
    cmpb $SCAN_W, %al
    je muncher_want_direction
    movw $MUN_LEFT, %dx
    cmpb $SCAN_LEFT, %al
    je muncher_want_direction
    cmpb $SCAN_A, %al
    je muncher_want_direction
    movw $MUN_DOWN, %dx
    cmpb $SCAN_DOWN, %al
    je muncher_want_direction
    cmpb $SCAN_S, %al
    je muncher_want_direction
    movw $MUN_RIGHT, %dx
    cmpb $SCAN_RIGHT, %al
    je muncher_want_direction
    cmpb $SCAN_D, %al
    jne muncher_handle_keys
muncher_want_direction:
    movw %dx, muncher_player_wanted
    jmp muncher_handle_keys
muncher_keys_done:
    clc
    ret
muncher_escape:
    stc
    ret

muncher_update:
    cmpw $0, muncher_pause_timer
    je muncher_update_running
    decw muncher_pause_timer
    jnz muncher_updated
    call muncher_reset_positions
    ret
muncher_update_running:
    call muncher_move_player
    call muncher_check_collisions
    call muncher_move_ghosts
    call muncher_check_collisions
    call muncher_count_down_fright
    cmpw $0, muncher_player_moving
    je muncher_updated
    incw muncher_mouth_timer
muncher_updated:
    ret

muncher_tile_offset:
    cmpw $MUN_ROWS, %bx
    jae muncher_tile_outside
    pushw %ax
    pushw %dx
    testw %ax, %ax
    jns muncher_column_not_negative
    addw $MUN_COLUMNS, %ax
muncher_column_not_negative:
    cmpw $MUN_COLUMNS, %ax
    jb muncher_column_inside
    subw $MUN_COLUMNS, %ax
muncher_column_inside:
    pushw %ax
    movw %bx, %ax
    movw $MUN_COLUMNS, %dx
    mulw %dx
    popw %bx
    addw %ax, %bx
    popw %dx
    popw %ax
    clc
    ret
muncher_tile_outside:
    stc
    ret

muncher_tile_at:
    pushw %bx
    call muncher_tile_offset
    jc muncher_tile_is_wall
    movb muncher_tiles(%bx), %al
    jmp muncher_tile_read
muncher_tile_is_wall:
    movb $MUN_WALL, %al
muncher_tile_read:
    xorb %ah, %ah
    popw %bx
    ret

muncher_passable:
    pushw %ax
    call muncher_tile_at
    cmpb $MUN_WALL, %al
    je muncher_blocked
    cmpb $MUN_DOOR, %al
    je muncher_blocked
    popw %ax
    clc
    ret
muncher_blocked:
    popw %ax
    stc
    ret

muncher_step_passable:
    pushw %ax
    pushw %bx
    pushw %si
    movw %dx, %si
    shlw $1, %si
    addw muncher_direction_dx(%si), %ax
    addw muncher_direction_dy(%si), %bx
    call muncher_passable
    popw %si
    popw %bx
    popw %ax
    ret

muncher_wrapped_x:
    testw %ax, %ax
    jns muncher_x_not_negative
    addw $MUN_MAZE_WIDTH, %ax
    ret
muncher_x_not_negative:
    cmpw $MUN_MAZE_WIDTH, %ax
    jb muncher_x_wrapped
    subw $MUN_MAZE_WIDTH, %ax
muncher_x_wrapped:
    ret

muncher_absolute:
    testw %ax, %ax
    jns muncher_absolute_done
    negw %ax
muncher_absolute_done:
    ret

muncher_distance_squared:
    pushw %bx
    pushw %cx
    pushw %dx
    call muncher_absolute
    mulw %ax
    movw %ax, %cx
    movw %bx, %ax
    call muncher_absolute
    mulw %ax
    addw %cx, %ax
    jnc muncher_distance_fits
    movw $MUN_DISTANCE_LIMIT, %ax
muncher_distance_fits:
    popw %dx
    popw %cx
    popw %bx
    ret

muncher_clamped_target:
    cmpw $MUN_TARGET_MIN, %ax
    jge muncher_target_above_min
    movw $MUN_TARGET_MIN, %ax
muncher_target_above_min:
    cmpw $MUN_TARGET_MAX, %ax
    jle muncher_target_below_max
    movw $MUN_TARGET_MAX, %ax
muncher_target_below_max:
    ret

muncher_tile_of_pixel:
    addw $MUN_HALF_TILE, %ax
    shrw $MUN_TILE_SHIFT, %ax
    ret

muncher_move_player:
    movw muncher_player_fraction, %cx
    addw $MUN_PLAYER_SPEED, %cx
    movw %cx, %ax
    andw $MUN_SPEED_FRACTION_MASK, %ax
    movw %ax, muncher_player_fraction
    shrw $MUN_SPEED_SHIFT, %cx
    jcxz muncher_player_moved
muncher_player_pixel:
    pushw %cx
    call muncher_player_step
    popw %cx
    loop muncher_player_pixel
muncher_player_moved:
    ret

muncher_player_step:
    movw muncher_player_x, %ax
    movw muncher_player_y, %bx
    movw %ax, %cx
    orw %bx, %cx
    testw $MUN_TILE_MASK, %cx
    jnz muncher_player_between_tiles
    shrw $MUN_TILE_SHIFT, %ax
    shrw $MUN_TILE_SHIFT, %bx
    call muncher_eat_tile_at
    movw muncher_player_wanted, %dx
    call muncher_step_passable
    jc muncher_player_keeps_direction
    movw %dx, muncher_player_direction
muncher_player_keeps_direction:
    movw muncher_player_direction, %dx
    call muncher_step_passable
    jnc muncher_player_advance
    movw $0, muncher_player_moving
    ret
muncher_player_between_tiles:
    movw muncher_player_direction, %dx
    xorw $MUN_REVERSE, %dx
    cmpw muncher_player_wanted, %dx
    jne muncher_player_advance
    movw %dx, muncher_player_direction
muncher_player_advance:
    movw $1, muncher_player_moving
    movw muncher_player_direction, %si
    shlw $1, %si
    movw muncher_player_x, %ax
    addw muncher_direction_dx(%si), %ax
    call muncher_wrapped_x
    movw %ax, muncher_player_x
    movw muncher_direction_dy(%si), %ax
    addw %ax, muncher_player_y
    ret

muncher_eat_tile_at:
    pusha
    call muncher_tile_offset
    jc muncher_nothing_eaten
    movb muncher_tiles(%bx), %al
    cmpb $MUN_DOT, %al
    je muncher_eat_dot
    cmpb $MUN_PELLET, %al
    jne muncher_nothing_eaten
    call muncher_frighten_ghosts
muncher_eat_dot:
    movb $MUN_EMPTY, muncher_tiles(%bx)
    addw $MUN_DOT_POINTS, muncher_score
    decw muncher_dots_left
muncher_nothing_eaten:
    popa
    ret

muncher_frighten_ghosts:
    pusha
    movw $muncher_big_pill_sound, %si
    call sound_play
    movw $MUN_FRIGHT_FRAMES, muncher_fright_timer
    xorw %bp, %bp
muncher_frighten_ghost:
    cmpw $0, muncher_ghost_home(%bp)
    jne muncher_ghost_not_frightened
    movw $1, muncher_ghost_frightened(%bp)
    xorw $MUN_REVERSE, muncher_ghost_direction(%bp)
muncher_ghost_not_frightened:
    addw $2, %bp
    cmpw $MUN_GHOST_COUNT * 2, %bp
    jb muncher_frighten_ghost
    popa
    ret

muncher_count_down_fright:
    cmpw $0, muncher_fright_timer
    je muncher_fright_over
    decw muncher_fright_timer
    jnz muncher_fright_over
    xorw %bp, %bp
muncher_calm_ghost:
    movw $0, muncher_ghost_frightened(%bp)
    addw $2, %bp
    cmpw $MUN_GHOST_COUNT * 2, %bp
    jb muncher_calm_ghost
muncher_fright_over:
    ret

muncher_move_ghosts:
    xorw %bp, %bp
muncher_move_ghost:
    cmpw $0, muncher_ghost_home(%bp)
    je muncher_ghost_roams
    decw muncher_ghost_wait(%bp)
    jnz muncher_ghost_moved
    call muncher_release_ghost
    jmp muncher_ghost_moved
muncher_ghost_roams:
    movw $MUN_GHOST_SPEED, %cx
    cmpw $0, muncher_ghost_frightened(%bp)
    je muncher_ghost_speed_known
    movw $MUN_FRIGHTENED_SPEED, %cx
muncher_ghost_speed_known:
    addw muncher_ghost_fraction(%bp), %cx
    movw %cx, %ax
    andw $MUN_SPEED_FRACTION_MASK, %ax
    movw %ax, muncher_ghost_fraction(%bp)
    shrw $MUN_SPEED_SHIFT, %cx
    jcxz muncher_ghost_moved
muncher_ghost_pixel:
    pushw %cx
    call muncher_ghost_step
    popw %cx
    loop muncher_ghost_pixel
muncher_ghost_moved:
    addw $2, %bp
    cmpw $MUN_GHOST_COUNT * 2, %bp
    jb muncher_move_ghost
    ret

muncher_ghost_step:
    movw muncher_ghost_x(%bp), %ax
    movw muncher_ghost_y(%bp), %bx
    movw %ax, %cx
    orw %bx, %cx
    testw $MUN_TILE_MASK, %cx
    jnz muncher_ghost_advance
    shrw $MUN_TILE_SHIFT, %ax
    shrw $MUN_TILE_SHIFT, %bx
    call muncher_choose_ghost_direction
muncher_ghost_advance:
    movw muncher_ghost_direction(%bp), %si
    shlw $1, %si
    movw muncher_ghost_x(%bp), %ax
    addw muncher_direction_dx(%si), %ax
    call muncher_wrapped_x
    movw %ax, muncher_ghost_x(%bp)
    movw muncher_direction_dy(%si), %ax
    addw %ax, muncher_ghost_y(%bp)
    ret

muncher_choose_ghost_direction:
    pusha
    movw %ax, muncher_choice_column
    movw %bx, muncher_choice_row
    call muncher_ghost_target
    movw $MUN_FAR_AWAY, muncher_best_distance
    movw $0, muncher_best_direction
    movw $0, muncher_option_count
    xorw %dx, %dx
muncher_try_direction:
    movw muncher_ghost_direction(%bp), %ax
    xorw $MUN_REVERSE, %ax
    cmpw %ax, %dx
    je muncher_direction_rejected
    movw muncher_choice_column, %ax
    movw muncher_choice_row, %bx
    call muncher_step_passable
    jc muncher_direction_rejected
    movw muncher_option_count, %si
    shlw $1, %si
    movw %dx, muncher_options(%si)
    incw muncher_option_count
    movw %dx, %si
    shlw $1, %si
    addw muncher_direction_dx(%si), %ax
    subw muncher_target_column, %ax
    addw muncher_direction_dy(%si), %bx
    subw muncher_target_row, %bx
    call muncher_distance_squared
    cmpw muncher_best_distance, %ax
    jae muncher_direction_rejected
    movw %ax, muncher_best_distance
    movw %dx, muncher_best_direction
muncher_direction_rejected:
    incw %dx
    cmpw $MUN_DIRECTION_COUNT, %dx
    jb muncher_try_direction
    cmpw $0, muncher_option_count
    jne muncher_has_options
    xorw $MUN_REVERSE, muncher_ghost_direction(%bp)
    jmp muncher_direction_chosen
muncher_has_options:
    cmpw $0, muncher_ghost_frightened(%bp)
    je muncher_take_best_direction
    movw muncher_option_count, %ax
    call random_below
    movw %ax, %si
    shlw $1, %si
    movw muncher_options(%si), %ax
    movw %ax, muncher_ghost_direction(%bp)
    jmp muncher_direction_chosen
muncher_take_best_direction:
    movw muncher_best_direction, %ax
    movw %ax, muncher_ghost_direction(%bp)
muncher_direction_chosen:
    popa
    ret

muncher_ghost_target:
    pusha
    movw muncher_player_x, %ax
    call muncher_tile_of_pixel
    movw %ax, %cx
    movw muncher_player_y, %ax
    call muncher_tile_of_pixel
    movw %ax, %dx
    movw muncher_player_direction, %si
    shlw $1, %si
    cmpw $MUN_SCOUT * 2, %bp
    je muncher_scout_target
    cmpw $MUN_WEDGE * 2, %bp
    je muncher_wedge_target
    cmpw $MUN_DRIFT * 2, %bp
    je muncher_drift_target
    jmp muncher_target_known
muncher_scout_target:
    movw muncher_direction_dx(%si), %ax
    shlw $MUN_SCOUT_LEAD_SHIFT, %ax
    addw %ax, %cx
    movw muncher_direction_dy(%si), %ax
    shlw $MUN_SCOUT_LEAD_SHIFT, %ax
    addw %ax, %dx
    jmp muncher_target_known
muncher_wedge_target:
    movw muncher_direction_dx(%si), %ax
    shlw $MUN_WEDGE_LEAD_SHIFT, %ax
    addw %ax, %cx
    movw muncher_direction_dy(%si), %ax
    shlw $MUN_WEDGE_LEAD_SHIFT, %ax
    addw %ax, %dx
    shlw $1, %cx
    shlw $1, %dx
    movw muncher_ghost_x + MUN_RUSH * 2, %ax
    call muncher_tile_of_pixel
    subw %ax, %cx
    movw muncher_ghost_y + MUN_RUSH * 2, %ax
    call muncher_tile_of_pixel
    subw %ax, %dx
    jmp muncher_target_known
muncher_drift_target:
    movw muncher_ghost_y(%bp), %ax
    call muncher_tile_of_pixel
    subw %dx, %ax
    movw %ax, %bx
    movw muncher_ghost_x(%bp), %ax
    call muncher_tile_of_pixel
    subw %cx, %ax
    call muncher_distance_squared
    cmpw $MUN_DRIFT_SHY_DISTANCE_SQUARED, %ax
    ja muncher_target_known
    movw $MUN_DRIFT_CORNER_COLUMN, %cx
    movw $MUN_DRIFT_CORNER_ROW, %dx
muncher_target_known:
    movw %cx, %ax
    call muncher_clamped_target
    movw %ax, muncher_target_column
    movw %dx, %ax
    call muncher_clamped_target
    movw %ax, muncher_target_row
    popa
    ret

muncher_check_collisions:
    cmpw $0, muncher_pause_timer
    jne muncher_collisions_checked
    xorw %bp, %bp
muncher_check_ghost:
    cmpw $0, muncher_ghost_home(%bp)
    jne muncher_ghost_missed
    movw muncher_ghost_x(%bp), %ax
    subw muncher_player_x, %ax
    call muncher_absolute
    cmpw $MUN_CATCH_DISTANCE, %ax
    jae muncher_ghost_missed
    movw muncher_ghost_y(%bp), %ax
    subw muncher_player_y, %ax
    call muncher_absolute
    cmpw $MUN_CATCH_DISTANCE, %ax
    jae muncher_ghost_missed
    cmpw $0, muncher_ghost_frightened(%bp)
    je muncher_player_caught
    movw $MUN_EATEN_WAIT_FRAMES, %ax
    call muncher_put_ghost_in_house
    addw $MUN_GHOST_POINTS, muncher_score
    pushw %si
    movw $muncher_ghost_kill_sound, %si
    call sound_play
    popw %si
muncher_ghost_missed:
    addw $2, %bp
    cmpw $MUN_GHOST_COUNT * 2, %bp
    jb muncher_check_ghost
muncher_collisions_checked:
    ret
muncher_player_caught:
    decw muncher_lives
    movw $MUN_CAUGHT_PAUSE_FRAMES, muncher_pause_timer
    ret

muncher_update_camera:
    movw muncher_player_y, %ax
    addw $MUN_HALF_TILE - MUN_VIEW_HEIGHT / 2, %ax
    jns muncher_camera_not_above
    xorw %ax, %ax
muncher_camera_not_above:
    cmpw $MUN_CAMERA_MAX, %ax
    jbe muncher_camera_not_below
    movw $MUN_CAMERA_MAX, %ax
muncher_camera_not_below:
    movw %ax, muncher_camera_y
    ret

muncher_fill_view:
    pusha
    subw muncher_camera_y, %bx
    addw $MUN_VIEW_TOP, %bx
    cmpw $MUN_VIEW_TOP, %bx
    jge muncher_fill_top_inside
    movw $MUN_VIEW_TOP, %si
    subw %bx, %si
    subw %si, %dx
    movw $MUN_VIEW_TOP, %bx
muncher_fill_top_inside:
    testw %dx, %dx
    jle muncher_fill_hidden
    movw %bx, %si
    addw %dx, %si
    cmpw $SCREEN_HEIGHT, %si
    jle muncher_fill_bottom_inside
    movw $SCREEN_HEIGHT, %dx
    subw %bx, %dx
muncher_fill_bottom_inside:
    testw %dx, %dx
    jle muncher_fill_hidden
    call fill_rect
muncher_fill_hidden:
    popa
    ret

muncher_draw_sprite:
    pusha
    subw muncher_camera_y, %bx
    addw $MUN_VIEW_TOP, %bx
    movw $MUN_SPRITE_ROWS, %bp
muncher_sprite_row:
    cmpw $MUN_VIEW_TOP, %bx
    jl muncher_sprite_row_done
    cmpw $SCREEN_HEIGHT, %bx
    jge muncher_sprite_row_done
    movb (%si), %ch
    movw %bx, %di
    shlw $8, %di
    movw %bx, %dx
    shlw $6, %dx
    addw %dx, %di
    movw %ax, %dx
muncher_sprite_pixel:
    testb %ch, %ch
    jz muncher_sprite_row_done
    shlb $1, %ch
    jnc muncher_sprite_pixel_skipped
    pushw %di
    addw %dx, %di
    movb %cl, %es:(%di)
    popw %di
muncher_sprite_pixel_skipped:
    incw %dx
    cmpw $MUN_MAZE_WIDTH, %dx
    jb muncher_sprite_pixel
    xorw %dx, %dx
    jmp muncher_sprite_pixel
muncher_sprite_row_done:
    incw %si
    incw %bx
    decw %bp
    jnz muncher_sprite_row
    popa
    ret

muncher_draw_scene:
    call clear_back_buffer
    call muncher_update_camera
    call muncher_draw_maze
    call muncher_draw_ghosts
    call muncher_draw_player
    movw $MUN_SCORE_LABEL_X, %ax
    movw $HUD_TEXT_Y, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $score_label_text, %si
    call print_at
    movw muncher_score, %ax
    call format_number
    movw $MUN_SCORE_X, %ax
    movb $YELLOW, %cl
    call print_at
    movw $MUN_LIVES_LABEL_X, %ax
    movb $WHITE, %cl
    movw $muncher_lives_label_text, %si
    call print_at
    movw muncher_lives, %ax
    call format_number
    movw $MUN_LIVES_X, %ax
    movb $YELLOW, %cl
    call print_at
    ret

muncher_draw_maze:
    movw muncher_camera_y, %bx
    shrw $MUN_TILE_SHIFT, %bx
    movw muncher_camera_y, %dx
    addw $MUN_VIEW_HEIGHT - 1, %dx
    shrw $MUN_TILE_SHIFT, %dx
    cmpw $MUN_ROWS, %dx
    jb muncher_last_row_known
    movw $MUN_ROWS - 1, %dx
muncher_last_row_known:
    movw %dx, muncher_last_drawn_row
muncher_draw_row:
    xorw %ax, %ax
muncher_draw_column:
    call muncher_draw_tile
    incw %ax
    cmpw $MUN_COLUMNS, %ax
    jb muncher_draw_column
    incw %bx
    cmpw muncher_last_drawn_row, %bx
    jbe muncher_draw_row
    ret

muncher_draw_tile:
    pusha
    movw %ax, %si
    movw %bx, %di
    call muncher_tile_at
    movw %si, %dx
    shlw $MUN_TILE_SHIFT, %dx
    movw %dx, muncher_tile_x
    movw %di, %dx
    shlw $MUN_TILE_SHIFT, %dx
    movw %dx, muncher_tile_y
    cmpb $MUN_WALL, %al
    je muncher_draw_wall
    cmpb $MUN_DOT, %al
    je muncher_draw_dot
    cmpb $MUN_PELLET, %al
    je muncher_draw_pellet
    cmpb $MUN_DOOR, %al
    je muncher_draw_door
    jmp muncher_tile_drawn
muncher_draw_dot:
    movb $MUN_DOT_COLOR, draw_color
    movw $3, %ax
    movw $3, %bx
    movw $2, %cx
    movw $2, %dx
    call muncher_fill_tile_part
    jmp muncher_tile_drawn
muncher_draw_pellet:
    testw $MUN_PELLET_BLINK_BIT, frame_count
    jnz muncher_tile_drawn
    movb $MUN_PELLET_COLOR, draw_color
    movw $1, %ax
    movw $1, %bx
    movw $6, %cx
    movw $6, %dx
    call muncher_fill_tile_part
    jmp muncher_tile_drawn
muncher_draw_door:
    movb $MUN_DOOR_COLOR, draw_color
    xorw %ax, %ax
    movw $3, %bx
    movw $MUN_TILE_SIZE, %cx
    movw $2, %dx
    call muncher_fill_tile_part
    jmp muncher_tile_drawn
muncher_draw_wall:
    movb $MUN_WALL_COLOR, draw_color
    movw $1, %ax
    movw $1, %bx
    movw $6, %cx
    movw $6, %dx
    call muncher_fill_tile_part
    movw $0, muncher_wall_continues_right
    cmpw $MUN_COLUMNS - 1, %si
    jae muncher_wall_right_done
    movw %si, %ax
    incw %ax
    movw %di, %bx
    call muncher_tile_at
    cmpb $MUN_WALL, %al
    jne muncher_wall_right_done
    movw $1, muncher_wall_continues_right
    movw $7, %ax
    movw $1, %bx
    movw $2, %cx
    movw $6, %dx
    call muncher_fill_tile_part
muncher_wall_right_done:
    movw %si, %ax
    movw %di, %bx
    incw %bx
    call muncher_tile_at
    cmpb $MUN_WALL, %al
    jne muncher_tile_drawn
    movw $1, %ax
    movw $7, %bx
    movw $6, %cx
    movw $2, %dx
    call muncher_fill_tile_part
    cmpw $0, muncher_wall_continues_right
    je muncher_tile_drawn
    movw %si, %ax
    incw %ax
    movw %di, %bx
    incw %bx
    call muncher_tile_at
    cmpb $MUN_WALL, %al
    jne muncher_tile_drawn
    movw $7, %ax
    movw $7, %bx
    movw $2, %cx
    movw $2, %dx
    call muncher_fill_tile_part
muncher_tile_drawn:
    popa
    ret

muncher_fill_tile_part:
    addw muncher_tile_x, %ax
    addw muncher_tile_y, %bx
    call muncher_fill_view
    ret

muncher_draw_ghosts:
    xorw %bp, %bp
muncher_draw_ghost:
    movw muncher_ghost_x(%bp), %ax
    movw muncher_ghost_y(%bp), %bx
    movb muncher_ghost_colors(%bp), %cl
    movw $muncher_ghost_body, %si
    testw $MUN_SKIRT_BIT, frame_count
    jz muncher_skirt_known
    movw $muncher_ghost_body_wiggle, %si
muncher_skirt_known:
    cmpw $0, muncher_ghost_frightened(%bp)
    jne muncher_draw_frightened_ghost
    call muncher_draw_sprite
    movb $MUN_EYE_COLOR, %cl
    movw $muncher_ghost_eyes, %si
    call muncher_draw_sprite
    movb $MUN_PUPIL_COLOR, %cl
    movw muncher_ghost_direction(%bp), %si
    shlw $MUN_SPRITE_SHIFT, %si
    addw $muncher_pupils, %si
    call muncher_draw_sprite
    jmp muncher_ghost_drawn
muncher_draw_frightened_ghost:
    movb $MUN_FRIGHTENED_COLOR, %cl
    movb $MUN_EYE_COLOR, %ch
    cmpw $MUN_FRIGHT_WARNING_FRAMES, muncher_fright_timer
    jae muncher_fright_colors_known
    testw $MUN_FLASH_BIT, frame_count
    jz muncher_fright_colors_known
    movb $MUN_FLASH_COLOR, %cl
    movb $MUN_FLASH_FACE_COLOR, %ch
muncher_fright_colors_known:
    call muncher_draw_sprite
    movb %ch, %cl
    movw $muncher_frightened_face, %si
    call muncher_draw_sprite
muncher_ghost_drawn:
    addw $2, %bp
    cmpw $MUN_GHOST_COUNT * 2, %bp
    jb muncher_draw_ghost
    ret

muncher_draw_player:
    movw muncher_player_x, %ax
    movw muncher_player_y, %bx
    movb $MUN_PLAYER_COLOR, %cl
    movw $muncher_player_closed, %si
    cmpw $0, muncher_player_moving
    je muncher_mouth_known
    testw $MUN_MOUTH_BIT, muncher_mouth_timer
    jz muncher_mouth_known
    movw muncher_player_direction, %si
    shlw $MUN_SPRITE_SHIFT, %si
    addw $muncher_player_open, %si
muncher_mouth_known:
    call muncher_draw_sprite
    ret

muncher_title_text:         .asciz "PACMAN"
muncher_intro_text:         .asciz "FOUR GHOSTS HUNT YOU, EACH ITS OWN WAY"
muncher_rush_name:          .asciz "BLINKY"
muncher_scout_name:         .asciz "CLYDE"
muncher_wedge_name:         .asciz "INKY"
muncher_drift_name:         .asciz "PINKY"
muncher_rush_first_line:    .asciz "HEADS STRAIGHT FOR YOU"
muncher_rush_second_line:   .asciz "TARGET: YOUR TILE"
muncher_scout_first_line:   .asciz "AMBUSHES FROM THE FRONT"
muncher_scout_second_line:  .asciz "TARGET: 4 TILES AHEAD OF YOU"
muncher_wedge_first_line:   .asciz "CUTS YOU OFF WITH RUSH"
muncher_wedge_second_line:  .asciz "MIRRORS RUSH 2 TILES AHEAD"
muncher_drift_first_line:   .asciz "CHASES YOU FROM AFAR"
muncher_drift_second_line:  .asciz "WITHIN 8 TILES: OFF TO CORNER"
muncher_points_text:        .asciz "DOT 1 POINT    GHOST 10 POINTS"
muncher_pellet_text:        .asciz "BIG DOT: GHOSTS TURN BLUE - EAT THEM"
muncher_controls_text:      .asciz "100 LIVES  ARROWS/WASD  ESC QUITS"
muncher_lives_label_text:   .asciz "LIVES"
muncher_won_text:           .asciz "YOU WIN"

muncher_player_closed:      .byte 0x3C, 0x7E, 0xFF, 0xFF, 0xFF, 0xFF, 0x7E, 0x3C
muncher_player_open:        .byte 0x42, 0xC3, 0xE7, 0xE7, 0xFF, 0xFF, 0x7E, 0x3C
                            .byte 0x3C, 0x7E, 0x3F, 0x0F, 0x0F, 0x3F, 0x7E, 0x3C
                            .byte 0x3C, 0x7E, 0xFF, 0xFF, 0xE7, 0xE7, 0xC3, 0x42
                            .byte 0x3C, 0x7E, 0xFC, 0xF0, 0xF0, 0xFC, 0x7E, 0x3C
muncher_ghost_body:         .byte 0x3C, 0x7E, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xDB
muncher_ghost_body_wiggle:  .byte 0x3C, 0x7E, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x6D
muncher_ghost_eyes:         .byte 0x00, 0x00, 0x66, 0x66, 0x66, 0x00, 0x00, 0x00
muncher_pupils:             .byte 0x00, 0x00, 0x66, 0x00, 0x00, 0x00, 0x00, 0x00
                            .byte 0x00, 0x00, 0x00, 0x44, 0x44, 0x00, 0x00, 0x00
                            .byte 0x00, 0x00, 0x00, 0x00, 0x66, 0x00, 0x00, 0x00
                            .byte 0x00, 0x00, 0x00, 0x22, 0x22, 0x00, 0x00, 0x00
muncher_frightened_face:    .byte 0x00, 0x00, 0x24, 0x24, 0x00, 0x5A, 0xA5, 0x00

muncher_maze:
    .ascii "########################################"
    .ascii "#......................................#"
    .ascii "#.####.###########.##.###########.####.#"
    .ascii "#o.....###########.##.###########.....o#"
    .ascii "#.####.###########.##.###########.####.#"
    .ascii "#..........####..........####..........#"
    .ascii "#.####.###.####.########.####.###.####.#"
    .ascii "#.####.###.####.########.####.###.####.#"
    .ascii "#.####.###.####.########.####.###.####.#"
    .ascii "#.####..........########..........####.#"
    .ascii "#.########.####.########.####.########.#"
    .ascii "#.########.####.########.####.########.#"
    .ascii "#.########.####.########.####.########.#"
    .ascii "#......................................#"
    .ascii "#.####.###.####.########.####.###.####.#"
    .ascii "#.####.###.####.########.####.###.####.#"
    .ascii "#.####.###.#### ######## ####.###.####.#"
    .ascii "#..........                  ..........#"
    .ascii "#.####.###.#### ###--### ####.###.####.#"
    .ascii "      .....     #      #     .....      "
    .ascii "#.####.###.#### ######## ####.###.####.#"
    .ascii "#..........                  ..........#"
    .ascii "#.########.#### ######## ####.########.#"
    .ascii "#.########.####.########.####.########.#"
    .ascii "#.########.####.########.####.########.#"
    .ascii "#......###....................###......#"
    .ascii "#.####.###.####.##.##.##.####.###.####.#"
    .ascii "#.####.###.####.##.##.##.####.###.####.#"
    .ascii "#.####.###.####.##.##.##.####.###.####.#"
    .ascii "#..................  ..................#"
    .ascii "#.########.####.########.####.########.#"
    .ascii "#.########......########......########.#"
    .ascii "#.########.####.########.####.########.#"
    .ascii "#..........####..........####..........#"
    .ascii "#o####.###.####.##.##.##.####.###.####o#"
    .ascii "#.####.###.####.##.##.##.####.###.####.#"
    .ascii "#.####.....####.##.##.##.####.....####.#"
    .ascii "#.####.########.##.##.##.########.####.#"
    .ascii "#.####.########.##.##.##.########.####.#"
    .ascii "#......................................#"
    .ascii "########################################"

.p2align 1
muncher_direction_dx:       .word 0, -1, 0, 1
muncher_direction_dy:       .word -1, 0, 1, 0
muncher_ghost_colors:       .word LIGHT_RED, LIGHT_GREEN, LIGHT_CYAN, LIGHT_MAGENTA
muncher_ghost_names:        .word muncher_rush_name, muncher_scout_name, muncher_wedge_name, muncher_drift_name
muncher_ghost_first_lines:  .word muncher_rush_first_line, muncher_scout_first_line, muncher_wedge_first_line, muncher_drift_first_line
muncher_ghost_second_lines: .word muncher_rush_second_line, muncher_scout_second_line, muncher_wedge_second_line, muncher_drift_second_line
muncher_ghost_start_waits:  .word 1, 140, 350, 560
muncher_ghost_house_x:      .word 17 * MUN_TILE_SIZE, 18 * MUN_TILE_SIZE, 21 * MUN_TILE_SIZE, 22 * MUN_TILE_SIZE
muncher_score:              .word 0
muncher_big_pill_sound:     .word 2983, 3, 2386, 3, 1894, 3, 1491, 3, 1193, 5, 0, 0
muncher_ghost_kill_sound:   .word 746, 2, 994, 2, 1326, 2, 1705, 2, 2386, 2, 3409, 2, 4773, 3, 0, 0
muncher_lives:              .word 0
muncher_dots_left:          .word 0
muncher_fright_timer:       .word 0
muncher_pause_timer:        .word 0
muncher_camera_y:           .word 0
muncher_mouth_timer:        .word 0
muncher_player_x:           .word 0
muncher_player_y:           .word 0
muncher_player_direction:   .word 0
muncher_player_wanted:      .word 0
muncher_player_moving:      .word 0
muncher_player_fraction:    .word 0
muncher_ghost_x:            .space MUN_GHOST_COUNT * 2
muncher_ghost_y:            .space MUN_GHOST_COUNT * 2
muncher_ghost_direction:    .space MUN_GHOST_COUNT * 2
muncher_ghost_fraction:     .space MUN_GHOST_COUNT * 2
muncher_ghost_home:         .space MUN_GHOST_COUNT * 2
muncher_ghost_wait:         .space MUN_GHOST_COUNT * 2
muncher_ghost_frightened:   .space MUN_GHOST_COUNT * 2
muncher_choice_column:      .word 0
muncher_choice_row:         .word 0
muncher_target_column:      .word 0
muncher_target_row:         .word 0
muncher_best_distance:      .word 0
muncher_best_direction:     .word 0
muncher_option_count:       .word 0
muncher_options:            .space MUN_DIRECTION_COUNT * 2
muncher_tile_x:             .word 0
muncher_tile_y:             .word 0
muncher_last_drawn_row:     .word 0
muncher_wall_continues_right: .word 0
muncher_tiles:              .space MUN_TILE_COUNT
