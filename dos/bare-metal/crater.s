.equ CR_GROUND_Y, 168
.equ CR_GROUND_HEIGHT, SCREEN_HEIGHT - CR_GROUND_Y
.equ CR_SKY_TOP, 16
.equ CR_BUGGY_X, 56
.equ CR_BUGGY_WIDTH, 32
.equ CR_BUGGY_HEIGHT, 16
.equ CR_BUGGY_MARGIN, 4
.equ CR_WHEELS_LEFT, 10
.equ CR_WHEELS_RIGHT, 22
.equ CR_WHEEL_TOP, 10
.equ CR_FORWARD_GUN_Y, 7
.equ CR_UP_GUN_X, 15
.equ CR_UP_GUN_Y, -4

.equ CR_SPEED_MIN, 12
.equ CR_SPEED_START, 16
.equ CR_SPEED_MAX, 24
.equ CR_SPEED_SHIFT, 3
.equ CR_SPEED_FRACTION_MASK, 7
.equ CR_SPEED_CHANGE_MASK, 1
.equ CR_HEIGHT_SHIFT, 4
.equ CR_JUMP_VELOCITY, 40
.equ CR_GRAVITY, 2

.equ CR_STAGE_SHIFT, 10
.equ CR_STAGE_COUNT, 26
.equ CR_COURSE_LENGTH, CR_STAGE_COUNT << CR_STAGE_SHIFT
.equ CR_FIRST_LETTER, 0x41
.equ CR_STAGE_LETTER_OFFSET, 6
.equ CR_START_LIVES, 5
.equ CR_CRASH_FRAMES, 90
.equ CR_BANNER_FRAMES, 120

.equ CR_FIRST_SPAWN_GAP, 200
.equ CR_SPAWN_GAP_START, 260
.equ CR_SPAWN_GAP_MIN, 110
.equ CR_SPAWN_GAP_PER_STAGE, 6
.equ CR_SPAWN_GAP_RANDOM, 120
.equ CR_KIND_NONE, 0
.equ CR_KIND_CRATER, 1
.equ CR_KIND_BOULDER, 2
.equ CR_FIRST_STAGE_CRATER_SIZES, 2
.equ CR_CRATER_SIZES, 3
.equ CR_CRATER_MIN_WIDTH, 20
.equ CR_CRATER_WIDTH_STEP, 8
.equ CR_CRATER_ROWS, 6
.equ CR_CRATER_ROW_HEIGHT, 2
.equ CR_CRATER_EDGE, 4
.equ CR_BOULDER_WIDTH, 12
.equ CR_BOULDER_HEIGHT, 10
.equ CR_BOULDER_TOP_ROWS, 2
.equ CR_BOULDER_TOP_INSET, 2

.equ CR_GROUND_SLOTS, 6
.equ CR_DRONE_SLOTS, 3
.equ CR_BOMB_SLOTS, 4
.equ CR_BLAST_SLOTS, 6

.equ CR_DRONE_WIDTH, 16
.equ CR_DRONE_HEIGHT, 8
.equ CR_DRONE_FIRST_STAGE, 2
.equ CR_DRONE_TOP, 28
.equ CR_DRONE_RANGE_Y, 48
.equ CR_DRONE_HOVER_LEFT, 40
.equ CR_DRONE_HOVER_RANGE, 240
.equ CR_DRONE_LIFE, 420
.equ CR_DRONE_LIFE_RANDOM, 240
.equ CR_DRONE_EXIT_SPEED, 2
.equ CR_DRONE_SPAWN_START, 300
.equ CR_DRONE_SPAWN_MIN, 60
.equ CR_DRONE_SPAWN_PER_STAGE, 10
.equ CR_DRONE_SPAWN_RANDOM, 120
.equ CR_BOMB_DELAY_START, 120
.equ CR_BOMB_DELAY_MIN, 40
.equ CR_BOMB_DELAY_PER_STAGE, 3
.equ CR_BOMB_DELAY_RANDOM, 60
.equ CR_BOMB_WIDTH, 3
.equ CR_BOMB_HEIGHT, 4
.equ CR_BOMB_SPEED, 2
.equ CR_BOMB_HIT_START, CR_BUGGY_X + CR_BUGGY_MARGIN - CR_BOMB_WIDTH + 1
.equ CR_BOMB_HIT_SPAN, CR_BUGGY_WIDTH - 2 * CR_BUGGY_MARGIN + CR_BOMB_WIDTH - 1

.equ CR_SHOT_SPEED, 4
.equ CR_SHOT_LENGTH, 4
.equ CR_FORWARD_LIMIT, 248
.equ CR_SHOT_BOMB_SLACK, 2

.equ CR_BLAST_FRAMES, 24
.equ CR_BLAST_GROWTH, 4
.equ CR_BLAST_SPARKS, 8
.equ CR_BLAST_COLOR_BIT, 4
.equ CR_CRASH_BLAST_SPACING, 10

.equ CR_BOULDER_POINTS, 10
.equ CR_DRONE_POINTS, 20
.equ CR_BOMB_POINTS, 5
.equ CR_STAGE_POINTS, 50

.equ CR_STAR_COUNT, 32
.equ CR_STAR_RANGE_Y, 100
.equ CR_STAR_SCROLL_SHIFT, 3
.equ CR_RIDGE_SIZE, 256
.equ CR_RIDGE_HALF, 128
.equ CR_RIDGE_MASK, 255
.equ CR_RIDGE_TURN_CHANCE, 8
.equ CR_RIDGE_SLOPES, 3
.equ CR_FAR_RIDGE_BASE, 140
.equ CR_FAR_RIDGE_MIN, 8
.equ CR_FAR_RIDGE_MAX, 56
.equ CR_FAR_SCROLL_SHIFT, 2
.equ CR_NEAR_RIDGE_BASE, 162
.equ CR_NEAR_RIDGE_MIN, 2
.equ CR_NEAR_RIDGE_MAX, 26
.equ CR_NEAR_SCROLL_SHIFT, 1
.equ CR_PEBBLE_SPACING, 32
.equ CR_PEBBLE_MASK, 31
.equ CR_BUMP_SHIFT, 2
.equ CR_BUMP_MASK, 15
.equ CR_LIGHT_BLINK_BIT, 16

.equ CR_FAR_RIDGE_COLOR, DARK_GREY
.equ CR_NEAR_RIDGE_COLOR, 3
.equ CR_GROUND_COLOR, BROWN
.equ CR_SURFACE_COLOR, GREY
.equ CR_PEBBLE_COLOR, DARK_GREY
.equ CR_HOLE_COLOR, BLACK
.equ CR_STAR_COLOR, GREY
.equ CR_BRIGHT_STAR_COLOR, WHITE
.equ CR_BOULDER_VGA_COLOR, 42
.equ CR_BOULDER_CGA_COLOR, YELLOW
.equ CR_BOULDER_DITHER_COLOR, BLACK
.equ CR_BUGGY_COLOR, LIGHT_GREEN
.equ CR_WINDOW_COLOR, LIGHT_CYAN
.equ CR_STRIPE_COLOR, YELLOW
.equ CR_ANTENNA_COLOR, WHITE
.equ CR_WHEEL_COLOR, GREY
.equ CR_HUB_COLOR, DARK_GREY
.equ CR_DRONE_COLOR, LIGHT_MAGENTA
.equ CR_DOME_COLOR, LIGHT_CYAN
.equ CR_LIGHT_COLOR, LIGHT_RED
.equ CR_BOMB_COLOR, LIGHT_RED
.equ CR_FORWARD_SHOT_COLOR, BLACK
.equ CR_UP_SHOT_COLOR, LIGHT_RED
.equ CR_RIDGE_DITHER_COLOR, BLACK
.equ CR_EVEN_ROW_MASK, 0xFFFE
.equ CR_BLAST_COLOR, YELLOW
.equ CR_BLAST_FLASH_COLOR, LIGHT_RED

.equ CR_SCORE_LABEL_X, 4
.equ CR_SCORE_X, 48
.equ CR_LIVES_LABEL_X, 96
.equ CR_LIVES_X, 140
.equ CR_STAGE_X, 192
.equ CR_BANNER_Y, 60
.equ CR_WELCOME_GROUND_Y, 60
.equ CR_WELCOME_BUGGY_X, 144
.equ CR_WELCOME_ICON_X, 16
.equ CR_WELCOME_TEXT_X, 48
.equ CR_OUTLINE_OFFSETS, 8
.equ CR_OUTLINE_COLOR, BLACK

crater_game:
crater_title:
    call flush_key_presses
crater_title_loop:
    call crater_draw_welcome
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je crater_exit
    cmpb $ACTION_START, %al
    jne crater_title_loop

    call crater_new_game
    call flush_key_presses
crater_play_loop:
    call crater_handle_keys
    jc crater_exit
    call crater_update
    call crater_draw_scene
    call present_frame
    cmpw $CR_COURSE_LENGTH, crater_distance
    jae crater_won
    cmpw $0, crater_crash_timer
    jne crater_play_loop
    cmpw $0, crater_lives
    jne crater_play_loop
    call flush_key_presses
crater_lost_loop:
    call crater_draw_scene
    call draw_game_over_banner
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je crater_exit
    cmpb $ACTION_START, %al
    jne crater_lost_loop
    jmp crater_title
crater_won:
    call flush_key_presses
crater_won_loop:
    call crater_draw_scene
    movw $70, %bx
    movb $YELLOW, %cl
    movw $2, %dx
    movw $crater_won_text, %si
    call print_centered
    movw $130, %bx
    call draw_start_prompt
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je crater_exit
    cmpb $ACTION_START, %al
    jne crater_won_loop
    jmp crater_title
crater_exit:
    ret

crater_draw_welcome:
    call clear_back_buffer
    movw $8, %bx
    movb $YELLOW, %cl
    movw $3, %dx
    movw $crater_title_text, %si
    call print_centered
    movb $CR_GROUND_COLOR, draw_color
    xorw %ax, %ax
    movw $CR_WELCOME_GROUND_Y, %bx
    movw $SCREEN_WIDTH, %cx
    movw $3, %dx
    call fill_rect
    movw $CR_WELCOME_BUGGY_X, %ax
    movw $CR_WELCOME_GROUND_Y - CR_BUGGY_HEIGHT, %bx
    call crater_draw_buggy
    movw $70, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $crater_intro_text, %si
    call print_centered
    movw $82, %bx
    movb $GREY, %cl
    movw $crater_stages_text, %si
    call print_centered

    movb $CR_GROUND_COLOR, draw_color
    movw $CR_WELCOME_ICON_X - 4, %ax
    movw $96, %bx
    movw $28, %cx
    movw $12, %dx
    call fill_rect
    movw $CR_WELCOME_ICON_X, %ax
    movw $96, %bx
    movw $20, %cx
    call crater_draw_hole
    movw $CR_WELCOME_TEXT_X, %ax
    movw $99, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $crater_crater_text, %si
    call print_at

    movw $CR_WELCOME_ICON_X + 4, %ax
    movw $126, %bx
    call crater_draw_boulder
    movw $CR_WELCOME_TEXT_X, %ax
    movw $117, %bx
    movb $WHITE, %cl
    movw $crater_boulder_text, %si
    call print_at

    movw $CR_WELCOME_ICON_X + 2, %ax
    movw $133, %bx
    call crater_draw_drone
    movw $CR_WELCOME_TEXT_X, %ax
    movw $135, %bx
    movb $WHITE, %cl
    movw $crater_drone_text, %si
    call print_at

    movw $152, %bx
    movb $YELLOW, %cl
    movw $crater_points_text, %si
    call print_centered
    movw $164, %bx
    movb $LIGHT_CYAN, %cl
    movw $crater_controls_text, %si
    call print_centered
    movw $175, %bx
    movb $GREY, %cl
    movw $crater_escape_text, %si
    call print_centered
    movw $188, %bx
    call draw_start_prompt
    ret

crater_new_game:
    movw $0, crater_score
    movw $CR_START_LIVES, crater_lives
    movw $0, crater_stage
    movw $crater_far_ridge, %di
    movw $CR_FAR_RIDGE_MIN, %bx
    movw $CR_FAR_RIDGE_MAX, %dx
    call crater_make_ridge
    movw $crater_near_ridge, %di
    movw $CR_NEAR_RIDGE_MIN, %bx
    movw $CR_NEAR_RIDGE_MAX, %dx
    call crater_make_ridge
    call crater_place_stars
    call crater_restart_stage
    ret

crater_make_ridge:
    pusha
    movw %bx, %cx
    addw %dx, %cx
    shrw $1, %cx
    xorw %bp, %bp
    xorw %si, %si
crater_ridge_step:
    movw $CR_RIDGE_TURN_CHANCE, %ax
    call random_below
    testw %ax, %ax
    jnz crater_slope_kept
    movw $CR_RIDGE_SLOPES, %ax
    call random_below
    decw %ax
    movw %ax, %bp
crater_slope_kept:
    addw %bp, %cx
    cmpw %bx, %cx
    jge crater_ridge_above_min
    movw %bx, %cx
    movw $1, %bp
crater_ridge_above_min:
    cmpw %dx, %cx
    jle crater_ridge_below_max
    movw %dx, %cx
    movw $-1, %bp
crater_ridge_below_max:
    pushw %di
    addw %si, %di
    movb %cl, (%di)
    popw %di
    pushw %di
    addw $CR_RIDGE_SIZE - 1, %di
    subw %si, %di
    movb %cl, (%di)
    popw %di
    incw %si
    cmpw $CR_RIDGE_HALF, %si
    jb crater_ridge_step
    popa
    ret

crater_place_stars:
    xorw %bx, %bx
crater_place_star:
    movw $SCREEN_WIDTH, %ax
    call random_below
    movw %ax, crater_star_x(%bx)
    movw $CR_STAR_RANGE_Y, %ax
    call random_below
    addw $CR_SKY_TOP, %ax
    movw %ax, crater_star_y(%bx)
    addw $2, %bx
    cmpw $CR_STAR_COUNT * 2, %bx
    jb crater_place_star
    ret

crater_restart_stage:
    pushw %es
    pushw %ds
    popw %es
    movw $crater_objects_start, %di
    movw $crater_objects_end - crater_objects_start, %cx
    xorb %al, %al
    rep stosb
    popw %es
    movw crater_stage, %ax
    movb $CR_STAGE_SHIFT, %cl
    shlw %cl, %ax
    movw %ax, crater_distance
    addw $CR_FIRST_SPAWN_GAP, %ax
    movw %ax, crater_next_spawn
    movw $CR_SPEED_START, crater_speed
    movw $CR_DRONE_SPAWN_START, crater_drone_spawn_timer
    movw $CR_BANNER_FRAMES, crater_banner_timer
    call crater_update_stage_text
    ret

crater_update_stage_text:
    movb crater_stage, %al
    addb $CR_FIRST_LETTER, %al
    movb %al, crater_stage_text + CR_STAGE_LETTER_OFFSET
    ret

crater_handle_keys:
    call read_key_press
    jz crater_keys_done
    cmpb $SCAN_ESC, %al
    je crater_escape
    cmpb $SCAN_SPACE, %al
    je crater_fire_key
    cmpb $SCAN_ENTER, %al
    jne crater_handle_keys
crater_fire_key:
    call crater_fire
    jmp crater_handle_keys
crater_keys_done:
    clc
    ret
crater_escape:
    stc
    ret

crater_buggy_top:
    pushw %ax
    movw crater_height, %ax
    sarw $CR_HEIGHT_SHIFT, %ax
    movw $CR_GROUND_Y - CR_BUGGY_HEIGHT, %bx
    subw %ax, %bx
    popw %ax
    ret

crater_fire:
    cmpw $0, crater_crash_timer
    jne crater_fire_done
    cmpw $0, crater_lives
    je crater_fire_done
    call crater_buggy_top
    cmpw $0, crater_forward_active
    jne crater_forward_busy
    movw $1, crater_forward_active
    pushw %si
    movw $crater_shot_sound, %si
    call sound_play
    popw %si
    movw $CR_BUGGY_X + CR_BUGGY_WIDTH, crater_forward_x
    leaw CR_FORWARD_GUN_Y(%bx), %ax
    movw %ax, crater_forward_y
crater_forward_busy:
    cmpw $0, crater_up_active
    jne crater_fire_done
    movw $1, crater_up_active
    pushw %si
    movw $crater_shot_sound, %si
    call sound_play
    popw %si
    movw $CR_BUGGY_X + CR_UP_GUN_X, crater_up_x
    leaw CR_UP_GUN_Y(%bx), %ax
    movw %ax, crater_up_y
crater_fire_done:
    ret

crater_update:
    call crater_update_blasts
    cmpw $0, crater_crash_timer
    je crater_driving
    decw crater_crash_timer
    jnz crater_update_done
    cmpw $0, crater_lives
    je crater_update_done
    call crater_restart_stage
crater_update_done:
    ret
crater_driving:
    cmpw $0, crater_banner_timer
    je crater_banner_gone
    decw crater_banner_timer
crater_banner_gone:
    call crater_adjust_speed
    call crater_scroll_course
    call crater_jump
    call crater_spawn_ground
    call crater_move_shots
    call crater_move_drones
    call crater_move_bombs
    call crater_check_buggy
    call crater_check_stage
    ret

crater_update_blasts:
    xorw %bx, %bx
crater_age_blast:
    cmpw $0, crater_blast_timer(%bx)
    je crater_blast_aged
    decw crater_blast_timer(%bx)
crater_blast_aged:
    addw $2, %bx
    cmpw $CR_BLAST_SLOTS * 2, %bx
    jb crater_age_blast
    ret

crater_adjust_speed:
    testw $CR_SPEED_CHANGE_MASK, frame_count
    jnz crater_speed_adjusted
    movb key_state + SCAN_RIGHT, %al
    orb key_state + SCAN_D, %al
    jz crater_not_faster
    cmpw $CR_SPEED_MAX, crater_speed
    jae crater_not_faster
    incw crater_speed
crater_not_faster:
    movb key_state + SCAN_LEFT, %al
    orb key_state + SCAN_A, %al
    jz crater_speed_adjusted
    cmpw $CR_SPEED_MIN, crater_speed
    jbe crater_speed_adjusted
    decw crater_speed
crater_speed_adjusted:
    ret

crater_scroll_course:
    movw crater_scroll_fraction, %ax
    addw crater_speed, %ax
    movw %ax, %cx
    andw $CR_SPEED_FRACTION_MASK, %ax
    movw %ax, crater_scroll_fraction
    shrw $CR_SPEED_SHIFT, %cx
    addw %cx, crater_distance
    xorw %bx, %bx
crater_shift_ground:
    cmpw $CR_KIND_NONE, crater_ground_kind(%bx)
    je crater_ground_shifted
    subw %cx, crater_ground_x(%bx)
    movw crater_ground_x(%bx), %ax
    addw crater_ground_width(%bx), %ax
    jg crater_ground_shifted
    movw $CR_KIND_NONE, crater_ground_kind(%bx)
crater_ground_shifted:
    addw $2, %bx
    cmpw $CR_GROUND_SLOTS * 2, %bx
    jb crater_shift_ground
    ret

crater_jump:
    cmpw $0, crater_height
    jne crater_in_air
    cmpw $0, crater_velocity
    jne crater_in_air
    movb key_state + SCAN_UP, %al
    orb key_state + SCAN_W, %al
    jz crater_jump_done
    movw $CR_JUMP_VELOCITY, crater_velocity
crater_in_air:
    movw crater_velocity, %ax
    addw %ax, crater_height
    subw $CR_GRAVITY, crater_velocity
    cmpw $0, crater_height
    jg crater_jump_done
    movw $0, crater_height
    movw $0, crater_velocity
crater_jump_done:
    ret

crater_spawn_ground:
    movw crater_distance, %ax
    cmpw crater_next_spawn, %ax
    jb crater_spawn_done
    xorw %bx, %bx
crater_find_ground_slot:
    cmpw $CR_KIND_NONE, crater_ground_kind(%bx)
    je crater_ground_slot_found
    addw $2, %bx
    cmpw $CR_GROUND_SLOTS * 2, %bx
    jb crater_find_ground_slot
    jmp crater_schedule_spawn
crater_ground_slot_found:
    movw $SCREEN_WIDTH, crater_ground_x(%bx)
    movw $CR_KIND_CRATER, crater_ground_kind(%bx)
    movw $CR_FIRST_STAGE_CRATER_SIZES, %ax
    cmpw $0, crater_stage
    je crater_crater_sizes_known
    movw $2, %ax
    call random_below
    testw %ax, %ax
    jz crater_make_crater
    movw $CR_KIND_BOULDER, crater_ground_kind(%bx)
    movw $CR_BOULDER_WIDTH, crater_ground_width(%bx)
    jmp crater_schedule_spawn
crater_make_crater:
    movw $CR_CRATER_SIZES, %ax
crater_crater_sizes_known:
    call random_below
    movw $CR_CRATER_WIDTH_STEP, %dx
    mulw %dx
    addw $CR_CRATER_MIN_WIDTH, %ax
    movw %ax, crater_ground_width(%bx)
crater_schedule_spawn:
    movw crater_stage, %ax
    movw $CR_SPAWN_GAP_PER_STAGE, %dx
    mulw %dx
    movw $CR_SPAWN_GAP_START, %cx
    subw %ax, %cx
    cmpw $CR_SPAWN_GAP_MIN, %cx
    jge crater_gap_known
    movw $CR_SPAWN_GAP_MIN, %cx
crater_gap_known:
    movw $CR_SPAWN_GAP_RANDOM, %ax
    call random_below
    addw %cx, %ax
    addw crater_distance, %ax
    movw %ax, crater_next_spawn
crater_spawn_done:
    ret

crater_start_blast:
    pushw %si
    movw $crater_explosion_sound, %si
    call sound_play
    popw %si
    pusha
    xorw %si, %si
crater_find_blast:
    cmpw $0, crater_blast_timer(%si)
    je crater_blast_slot_found
    addw $2, %si
    cmpw $CR_BLAST_SLOTS * 2, %si
    jb crater_find_blast
    xorw %si, %si
crater_blast_slot_found:
    movw $CR_BLAST_FRAMES, crater_blast_timer(%si)
    movw %ax, crater_blast_x(%si)
    movw %bx, crater_blast_y(%si)
    popa
    ret

crater_move_shots:
    cmpw $0, crater_forward_active
    je crater_forward_done
    addw $CR_SHOT_SPEED, crater_forward_x
    cmpw $CR_FORWARD_LIMIT, crater_forward_x
    jl crater_forward_hits
    movw $0, crater_forward_active
    jmp crater_forward_done
crater_forward_hits:
    cmpw $CR_GROUND_Y - CR_BOULDER_HEIGHT, crater_forward_y
    jl crater_forward_done
    xorw %bx, %bx
crater_forward_check:
    cmpw $CR_KIND_BOULDER, crater_ground_kind(%bx)
    jne crater_forward_next
    movw crater_forward_x, %ax
    addw $CR_SHOT_LENGTH, %ax
    cmpw crater_ground_x(%bx), %ax
    jl crater_forward_next
    movw crater_ground_x(%bx), %ax
    addw $CR_BOULDER_WIDTH, %ax
    cmpw crater_forward_x, %ax
    jle crater_forward_next
    movw $CR_KIND_NONE, crater_ground_kind(%bx)
    movw $0, crater_forward_active
    addw $CR_BOULDER_POINTS, crater_score
    movw crater_ground_x(%bx), %ax
    addw $CR_BOULDER_WIDTH / 2, %ax
    movw $CR_GROUND_Y - CR_BOULDER_HEIGHT / 2, %bx
    call crater_start_blast
    jmp crater_forward_done
crater_forward_next:
    addw $2, %bx
    cmpw $CR_GROUND_SLOTS * 2, %bx
    jb crater_forward_check
crater_forward_done:
    cmpw $0, crater_up_active
    je crater_shots_done
    subw $CR_SHOT_SPEED, crater_up_y
    cmpw $CR_SKY_TOP, crater_up_y
    jge crater_up_hits
    movw $0, crater_up_active
    ret
crater_up_hits:
    xorw %bx, %bx
crater_up_check_drone:
    cmpw $0, crater_drone_active(%bx)
    je crater_up_next_drone
    movw crater_up_x, %ax
    subw crater_drone_x(%bx), %ax
    cmpw $CR_DRONE_WIDTH, %ax
    jae crater_up_next_drone
    movw crater_up_y, %ax
    subw crater_drone_y(%bx), %ax
    addw $CR_SHOT_LENGTH - 1, %ax
    cmpw $CR_DRONE_HEIGHT + CR_SHOT_LENGTH - 1, %ax
    jae crater_up_next_drone
    movw $0, crater_drone_active(%bx)
    movw $0, crater_up_active
    addw $CR_DRONE_POINTS, crater_score
    movw crater_drone_x(%bx), %ax
    addw $CR_DRONE_WIDTH / 2, %ax
    movw crater_drone_y(%bx), %bx
    addw $CR_DRONE_HEIGHT / 2, %bx
    call crater_start_blast
    ret
crater_up_next_drone:
    addw $2, %bx
    cmpw $CR_DRONE_SLOTS * 2, %bx
    jb crater_up_check_drone
    xorw %bx, %bx
crater_up_check_bomb:
    cmpw $0, crater_bomb_active(%bx)
    je crater_up_next_bomb
    movw crater_up_x, %ax
    subw crater_bomb_x(%bx), %ax
    addw $CR_SHOT_BOMB_SLACK, %ax
    cmpw $CR_BOMB_WIDTH + 2 * CR_SHOT_BOMB_SLACK, %ax
    jae crater_up_next_bomb
    movw crater_up_y, %ax
    subw crater_bomb_y(%bx), %ax
    addw $CR_SHOT_LENGTH - 1, %ax
    cmpw $CR_BOMB_HEIGHT + CR_SHOT_LENGTH - 1, %ax
    jae crater_up_next_bomb
    movw $0, crater_bomb_active(%bx)
    movw $0, crater_up_active
    addw $CR_BOMB_POINTS, crater_score
    movw crater_bomb_x(%bx), %ax
    movw crater_bomb_y(%bx), %bx
    call crater_start_blast
    ret
crater_up_next_bomb:
    addw $2, %bx
    cmpw $CR_BOMB_SLOTS * 2, %bx
    jb crater_up_check_bomb
crater_shots_done:
    ret

crater_move_drones:
    cmpw $CR_DRONE_FIRST_STAGE, crater_stage
    jb crater_drones_spawned
    decw crater_drone_spawn_timer
    jnz crater_drones_spawned
    call crater_spawn_drone
crater_drones_spawned:
    xorw %bx, %bx
crater_move_drone:
    cmpw $0, crater_drone_active(%bx)
    je crater_drone_moved
    cmpw $0, crater_drone_life(%bx)
    je crater_drone_leaves
    decw crater_drone_life(%bx)
    movw crater_drone_hover(%bx), %ax
    cmpw crater_drone_x(%bx), %ax
    je crater_drone_new_hover
    jl crater_drone_left
    incw crater_drone_x(%bx)
    jmp crater_drone_bombing
crater_drone_left:
    decw crater_drone_x(%bx)
    jmp crater_drone_bombing
crater_drone_new_hover:
    call crater_pick_hover
crater_drone_bombing:
    decw crater_drone_bomb_timer(%bx)
    jnz crater_drone_moved
    call crater_drop_bomb
    jmp crater_drone_moved
crater_drone_leaves:
    subw $CR_DRONE_EXIT_SPEED, crater_drone_x(%bx)
    cmpw $-CR_DRONE_WIDTH, crater_drone_x(%bx)
    jg crater_drone_moved
    movw $0, crater_drone_active(%bx)
crater_drone_moved:
    addw $2, %bx
    cmpw $CR_DRONE_SLOTS * 2, %bx
    jb crater_move_drone
    ret

crater_pick_hover:
    pushw %ax
    movw $CR_DRONE_HOVER_RANGE, %ax
    call random_below
    addw $CR_DRONE_HOVER_LEFT, %ax
    movw %ax, crater_drone_hover(%bx)
    popw %ax
    ret

crater_spawn_drone:
    pusha
    xorw %bx, %bx
crater_find_drone_slot:
    cmpw $0, crater_drone_active(%bx)
    je crater_drone_slot_found
    addw $2, %bx
    cmpw $CR_DRONE_SLOTS * 2, %bx
    jb crater_find_drone_slot
    jmp crater_schedule_drone
crater_drone_slot_found:
    movw $1, crater_drone_active(%bx)
    movw $SCREEN_WIDTH, crater_drone_x(%bx)
    movw $CR_DRONE_RANGE_Y, %ax
    call random_below
    addw $CR_DRONE_TOP, %ax
    movw %ax, crater_drone_y(%bx)
    movw $CR_DRONE_LIFE_RANDOM, %ax
    call random_below
    addw $CR_DRONE_LIFE, %ax
    movw %ax, crater_drone_life(%bx)
    call crater_pick_hover
    call crater_reset_bomb_timer
crater_schedule_drone:
    movw crater_stage, %ax
    movw $CR_DRONE_SPAWN_PER_STAGE, %dx
    mulw %dx
    movw $CR_DRONE_SPAWN_START, %cx
    subw %ax, %cx
    cmpw $CR_DRONE_SPAWN_MIN, %cx
    jge crater_drone_delay_known
    movw $CR_DRONE_SPAWN_MIN, %cx
crater_drone_delay_known:
    movw $CR_DRONE_SPAWN_RANDOM, %ax
    call random_below
    addw %cx, %ax
    movw %ax, crater_drone_spawn_timer
    popa
    ret

crater_reset_bomb_timer:
    pusha
    movw crater_stage, %ax
    movw $CR_BOMB_DELAY_PER_STAGE, %dx
    mulw %dx
    movw $CR_BOMB_DELAY_START, %cx
    subw %ax, %cx
    cmpw $CR_BOMB_DELAY_MIN, %cx
    jge crater_bomb_delay_known
    movw $CR_BOMB_DELAY_MIN, %cx
crater_bomb_delay_known:
    movw $CR_BOMB_DELAY_RANDOM, %ax
    call random_below
    addw %cx, %ax
    movw %ax, crater_drone_bomb_timer(%bx)
    popa
    ret

crater_drop_bomb:
    pusha
    call crater_reset_bomb_timer
    movw crater_drone_x(%bx), %ax
    addw $CR_DRONE_WIDTH / 2 - 1, %ax
    cmpw $SCREEN_WIDTH - CR_BOMB_WIDTH, %ax
    jae crater_bomb_dropped
    movw crater_drone_y(%bx), %dx
    addw $CR_DRONE_HEIGHT, %dx
    xorw %si, %si
crater_find_bomb_slot:
    cmpw $0, crater_bomb_active(%si)
    je crater_bomb_slot_found
    addw $2, %si
    cmpw $CR_BOMB_SLOTS * 2, %si
    jb crater_find_bomb_slot
    jmp crater_bomb_dropped
crater_bomb_slot_found:
    movw $1, crater_bomb_active(%si)
    movw %ax, crater_bomb_x(%si)
    movw %dx, crater_bomb_y(%si)
crater_bomb_dropped:
    popa
    ret

crater_move_bombs:
    xorw %bx, %bx
crater_move_bomb:
    cmpw $0, crater_bomb_active(%bx)
    je crater_bomb_moved
    addw $CR_BOMB_SPEED, crater_bomb_y(%bx)
    cmpw $CR_GROUND_Y - CR_BOMB_HEIGHT, crater_bomb_y(%bx)
    jl crater_bomb_moved
    movw $0, crater_bomb_active(%bx)
    pushw %bx
    movw crater_bomb_x(%bx), %ax
    movw $CR_GROUND_Y - 2, %bx
    call crater_start_blast
    popw %bx
crater_bomb_moved:
    addw $2, %bx
    cmpw $CR_BOMB_SLOTS * 2, %bx
    jb crater_move_bomb
    ret

crater_check_buggy:
    call crater_buggy_top
    movw %bx, %dx
    xorw %bx, %bx
crater_check_ground:
    movw crater_ground_kind(%bx), %ax
    cmpw $CR_KIND_CRATER, %ax
    je crater_check_crater
    cmpw $CR_KIND_BOULDER, %ax
    jne crater_ground_safe
    movw crater_height, %ax
    sarw $CR_HEIGHT_SHIFT, %ax
    cmpw $CR_BOULDER_HEIGHT, %ax
    jge crater_ground_safe
    movw crater_ground_x(%bx), %ax
    cmpw $CR_BUGGY_X + CR_BUGGY_WIDTH - CR_BUGGY_MARGIN, %ax
    jge crater_ground_safe
    addw $CR_BOULDER_WIDTH, %ax
    cmpw $CR_BUGGY_X + CR_BUGGY_MARGIN, %ax
    jle crater_ground_safe
    jmp crater_crash
crater_check_crater:
    cmpw $0, crater_height
    jne crater_ground_safe
    movw crater_ground_x(%bx), %ax
    addw $CR_CRATER_EDGE, %ax
    cmpw $CR_BUGGY_X + CR_WHEELS_RIGHT, %ax
    jge crater_ground_safe
    movw crater_ground_x(%bx), %ax
    addw crater_ground_width(%bx), %ax
    subw $CR_CRATER_EDGE, %ax
    cmpw $CR_BUGGY_X + CR_WHEELS_LEFT, %ax
    jle crater_ground_safe
    jmp crater_crash
crater_ground_safe:
    addw $2, %bx
    cmpw $CR_GROUND_SLOTS * 2, %bx
    jb crater_check_ground
    xorw %bx, %bx
crater_check_bomb:
    cmpw $0, crater_bomb_active(%bx)
    je crater_bomb_safe
    movw crater_bomb_x(%bx), %ax
    subw $CR_BOMB_HIT_START, %ax
    cmpw $CR_BOMB_HIT_SPAN, %ax
    jae crater_bomb_safe
    movw crater_bomb_y(%bx), %ax
    addw $CR_BOMB_HEIGHT, %ax
    cmpw %dx, %ax
    jle crater_bomb_safe
    movw $0, crater_bomb_active(%bx)
    jmp crater_crash
crater_bomb_safe:
    addw $2, %bx
    cmpw $CR_BOMB_SLOTS * 2, %bx
    jb crater_check_bomb
    ret

crater_crash:
    movw $CR_CRASH_FRAMES, crater_crash_timer
    decw crater_lives
    movw $0, crater_forward_active
    movw $0, crater_up_active
    call crater_buggy_top
    addw $CR_BUGGY_HEIGHT / 2, %bx
    movw $CR_BUGGY_X + CR_BUGGY_MARGIN, %ax
    call crater_start_blast
    addw $CR_CRASH_BLAST_SPACING, %ax
    call crater_start_blast
    addw $CR_CRASH_BLAST_SPACING, %ax
    call crater_start_blast
    ret

crater_check_stage:
    movw crater_distance, %ax
    movb $CR_STAGE_SHIFT, %cl
    shrw %cl, %ax
    cmpw $CR_STAGE_COUNT, %ax
    jae crater_stage_checked
    cmpw crater_stage, %ax
    jbe crater_stage_checked
    movw %ax, crater_stage
    addw $CR_STAGE_POINTS, crater_score
    movw $CR_BANNER_FRAMES, crater_banner_timer
    call crater_update_stage_text
crater_stage_checked:
    ret

crater_screen_color:
    cmpb $0, cga_active
    je crater_color_ready
    pushw %bx
    movw $cga_colors, %bx
    xlat
    popw %bx
crater_color_ready:
    ret

crater_fill:
    pusha
    testw %ax, %ax
    jns crater_fill_left_inside
    addw %ax, %cx
    xorw %ax, %ax
crater_fill_left_inside:
    movw %ax, %si
    addw %cx, %si
    cmpw $SCREEN_WIDTH, %si
    jle crater_fill_right_inside
    movw $SCREEN_WIDTH, %cx
    subw %ax, %cx
crater_fill_right_inside:
    testw %cx, %cx
    jle crater_fill_hidden
    call fill_rect
crater_fill_hidden:
    popa
    ret

crater_fill_part:
    cmpb $0, crater_outline_active
    je crater_part_color_kept
    movb $CR_OUTLINE_COLOR, draw_color
crater_part_color_kept:
    addw crater_part_x, %ax
    addw crater_part_y, %bx
    call crater_fill
    ret

crater_draw_scene:
    call clear_back_buffer
    call crater_draw_stars
    movw $crater_far_ridge, %si
    movw $CR_FAR_RIDGE_BASE, %bx
    movw crater_distance, %dx
    shrw $CR_FAR_SCROLL_SHIFT, %dx
    movb $CR_FAR_RIDGE_COLOR, %cl
    movb $1, crater_ridge_dithered
    call crater_draw_ridge
    movb $0, crater_ridge_dithered
    movw $crater_near_ridge, %si
    movw $CR_NEAR_RIDGE_BASE, %bx
    movw crater_distance, %dx
    shrw $CR_NEAR_SCROLL_SHIFT, %dx
    movb $CR_NEAR_RIDGE_COLOR, %cl
    call crater_draw_ridge
    movb $CR_GROUND_COLOR, draw_color
    xorw %ax, %ax
    movw $CR_GROUND_Y, %bx
    movw $SCREEN_WIDTH, %cx
    movw $CR_GROUND_HEIGHT, %dx
    call fill_rect
    movb $CR_SURFACE_COLOR, draw_color
    movw $1, %dx
    call fill_rect
    call crater_draw_pebbles
    call crater_draw_ground_objects
    call crater_draw_bombs
    call crater_draw_drones
    call crater_draw_shots
    cmpw $0, crater_crash_timer
    jne crater_buggy_hidden
    cmpw $0, crater_lives
    je crater_buggy_hidden
    call crater_buggy_top
    movw $CR_BUGGY_X, %ax
    call crater_draw_buggy
crater_buggy_hidden:
    call crater_draw_blasts
    call crater_draw_hud
    ret

crater_draw_stars:
    pusha
    movw crater_distance, %ax
    shrw $CR_STAR_SCROLL_SHIFT, %ax
    xorw %dx, %dx
    movw $SCREEN_WIDTH, %cx
    divw %cx
    movw %dx, %bp
    xorw %si, %si
crater_draw_star:
    movw crater_star_x(%si), %ax
    subw %bp, %ax
    jns crater_star_x_known
    addw $SCREEN_WIDTH, %ax
crater_star_x_known:
    movw crater_star_y(%si), %di
    movw %di, %bx
    shlw $8, %di
    shlw $6, %bx
    addw %bx, %di
    addw %ax, %di
    movb $CR_STAR_COLOR, %al
    testw $2, %si
    jz crater_star_color_known
    movb $CR_BRIGHT_STAR_COLOR, %al
crater_star_color_known:
    call crater_screen_color
    movb %al, %es:(%di)
    addw $2, %si
    cmpw $CR_STAR_COUNT * 2, %si
    jb crater_draw_star
    popa
    ret

crater_draw_ridge:
    pusha
    movw %bx, crater_ridge_base
    movb %cl, %al
    call crater_screen_color
    movb %al, crater_ridge_color
    xorw %cx, %cx
crater_ridge_column:
    movw %cx, %bx
    addw %dx, %bx
    andw $CR_RIDGE_MASK, %bx
    movb (%bx,%si), %al
    xorb %ah, %ah
    movw crater_ridge_base, %bx
    subw %ax, %bx
    movw %bx, crater_ridge_top
    movw $CR_GROUND_Y, %bp
    subw %bx, %bp
    movw %bx, %di
    shlw $8, %di
    shlw $6, %bx
    addw %bx, %di
    addw %cx, %di
    movb crater_ridge_color, %al
crater_ridge_pixel:
    movb %al, %es:(%di)
    addw $SCREEN_WIDTH, %di
    decw %bp
    jnz crater_ridge_pixel
    cmpb $0, crater_ridge_dithered
    je crater_ridge_column_done
    movw %cx, %bx
    addw %dx, %bx
    testw $1, %bx
    jnz crater_ridge_column_done
    movw crater_ridge_top, %bx
    incw %bx
    andw $CR_EVEN_ROW_MASK, %bx
    movw $CR_GROUND_Y, %bp
    subw %bx, %bp
    shrw $1, %bp
    jz crater_ridge_column_done
    movw %bx, %di
    shlw $8, %di
    shlw $6, %bx
    addw %bx, %di
    addw %cx, %di
crater_ridge_dither_pixel:
    movb $CR_RIDGE_DITHER_COLOR, %es:(%di)
    addw $2 * SCREEN_WIDTH, %di
    decw %bp
    jnz crater_ridge_dither_pixel
crater_ridge_column_done:
    incw %cx
    cmpw $SCREEN_WIDTH, %cx
    jb crater_ridge_column
    popa
    ret

crater_draw_pebbles:
    pusha
    movb $CR_PEBBLE_COLOR, draw_color
    movw crater_distance, %si
    andw $CR_PEBBLE_MASK, %si
    negw %si
crater_pebble_group:
    movw %si, %ax
    addw $5, %ax
    movw $CR_GROUND_Y + 4, %bx
    movw $3, %cx
    movw $2, %dx
    call crater_fill
    movw %si, %ax
    addw $21, %ax
    movw $CR_GROUND_Y + 12, %bx
    movw $2, %cx
    call crater_fill
    movw %si, %ax
    addw $13, %ax
    movw $CR_GROUND_Y + 22, %bx
    movw $4, %cx
    call crater_fill
    addw $CR_PEBBLE_SPACING, %si
    cmpw $SCREEN_WIDTH, %si
    jl crater_pebble_group
    popa
    ret

crater_draw_ground_objects:
    xorw %bp, %bp
crater_draw_ground_object:
    movw crater_ground_kind(%bp), %dx
    movw crater_ground_x(%bp), %ax
    movw $CR_GROUND_Y, %bx
    cmpw $CR_KIND_CRATER, %dx
    jne crater_not_hole
    movw crater_ground_width(%bp), %cx
    call crater_draw_hole
    jmp crater_ground_object_drawn
crater_not_hole:
    cmpw $CR_KIND_BOULDER, %dx
    jne crater_ground_object_drawn
    call crater_draw_boulder
crater_ground_object_drawn:
    addw $2, %bp
    cmpw $CR_GROUND_SLOTS * 2, %bp
    jb crater_draw_ground_object
    ret

crater_draw_hole:
    pusha
    movb $CR_HOLE_COLOR, draw_color
    movw $CR_CRATER_ROWS, %si
    movw $CR_CRATER_ROW_HEIGHT, %dx
crater_hole_row:
    call crater_fill
    addw $CR_CRATER_ROW_HEIGHT, %ax
    addw $CR_CRATER_ROW_HEIGHT, %bx
    subw $CR_CRATER_ROW_HEIGHT * 2, %cx
    decw %si
    jnz crater_hole_row
    popa
    ret

crater_draw_boulder:
    pusha
    movw %ax, crater_part_x
    subw $CR_BOULDER_HEIGHT, %bx
    movw %bx, crater_part_y
    movb $1, crater_outline_active
    xorw %si, %si
crater_boulder_outline:
    movw crater_outline_dx(%si), %ax
    addw %ax, crater_part_x
    movw crater_outline_dy(%si), %bx
    addw %bx, crater_part_y
    call crater_draw_boulder_shape
    subw %ax, crater_part_x
    subw %bx, crater_part_y
    addw $2, %si
    cmpw $CR_OUTLINE_OFFSETS * 2, %si
    jb crater_boulder_outline
    movb $0, crater_outline_active
    movb $CR_BOULDER_VGA_COLOR, draw_color
    cmpb $0, cga_active
    je crater_boulder_color_known
    movb $CR_BOULDER_CGA_COLOR, draw_color
crater_boulder_color_known:
    call crater_draw_boulder_shape
    movb $CR_BOULDER_DITHER_COLOR, draw_color
    xorw %bx, %bx
crater_dither_row:
    xorw %ax, %ax
    movw $CR_BOULDER_WIDTH, %di
    cmpw $CR_BOULDER_TOP_ROWS, %bx
    jae crater_dither_span_known
    movw $CR_BOULDER_TOP_INSET, %ax
    movw $CR_BOULDER_WIDTH - CR_BOULDER_TOP_INSET, %di
crater_dither_span_known:
    movw %ax, %cx
    addw %bx, %cx
    testw $1, %cx
    jnz crater_dither_pixel
    incw %ax
crater_dither_pixel:
    cmpw %di, %ax
    jae crater_dither_row_done
    pushw %ax
    pushw %bx
    movw $1, %cx
    movw $1, %dx
    call crater_fill_part
    popw %bx
    popw %ax
    addw $2, %ax
    jmp crater_dither_pixel
crater_dither_row_done:
    incw %bx
    cmpw $CR_BOULDER_HEIGHT, %bx
    jb crater_dither_row
    popa
    ret

crater_draw_boulder_shape:
    pusha
    movw $CR_BOULDER_TOP_INSET, %ax
    xorw %bx, %bx
    movw $CR_BOULDER_WIDTH - 2 * CR_BOULDER_TOP_INSET, %cx
    movw $CR_BOULDER_HEIGHT, %dx
    call crater_fill_part
    xorw %ax, %ax
    movw $CR_BOULDER_TOP_ROWS, %bx
    movw $CR_BOULDER_WIDTH, %cx
    movw $CR_BOULDER_HEIGHT - CR_BOULDER_TOP_ROWS, %dx
    call crater_fill_part
    popa
    ret

crater_draw_drone:
    pusha
    movw %ax, crater_part_x
    movw %bx, crater_part_y
    movb $CR_DRONE_COLOR, draw_color
    xorw %ax, %ax
    movw $3, %bx
    movw $CR_DRONE_WIDTH, %cx
    movw $3, %dx
    call crater_fill_part
    movw $2, %ax
    movw $6, %bx
    movw $CR_DRONE_WIDTH - 4, %cx
    movw $1, %dx
    call crater_fill_part
    movb $CR_DOME_COLOR, draw_color
    movw $5, %ax
    xorw %bx, %bx
    movw $6, %cx
    movw $3, %dx
    call crater_fill_part
    testw $CR_LIGHT_BLINK_BIT, frame_count
    jz crater_drone_drawn
    movb $CR_LIGHT_COLOR, draw_color
    movw $7, %ax
    movw $7, %bx
    movw $2, %cx
    movw $1, %dx
    call crater_fill_part
crater_drone_drawn:
    popa
    ret

crater_draw_buggy:
    pusha
    cmpb $0, cga_active
    je crater_buggy_body
    movb $1, crater_outline_active
    xorw %si, %si
crater_buggy_outline:
    pushw %ax
    pushw %bx
    addw crater_outline_dx(%si), %ax
    addw crater_outline_dy(%si), %bx
    call crater_draw_buggy_shape
    popw %bx
    popw %ax
    addw $2, %si
    cmpw $CR_OUTLINE_OFFSETS * 2, %si
    jb crater_buggy_outline
    movb $0, crater_outline_active
crater_buggy_body:
    call crater_draw_buggy_shape
    popa
    ret

crater_draw_buggy_shape:
    pusha
    movw %ax, crater_part_x
    movw %bx, crater_part_y
    movb $CR_BUGGY_COLOR, draw_color
    movw $2, %ax
    movw $5, %bx
    movw $28, %cx
    movw $5, %dx
    call crater_fill_part
    movw $30, %ax
    movw $7, %bx
    movw $2, %cx
    movw $3, %dx
    call crater_fill_part
    movw $8, %ax
    movw $1, %bx
    movw $12, %cx
    movw $4, %dx
    call crater_fill_part
    movb $CR_WINDOW_COLOR, draw_color
    movw $13, %ax
    movw $2, %bx
    movw $6, %cx
    movw $2, %dx
    call crater_fill_part
    movb $CR_STRIPE_COLOR, draw_color
    movw $2, %ax
    movw $7, %bx
    movw $26, %cx
    movw $1, %dx
    call crater_fill_part
    movb $CR_ANTENNA_COLOR, draw_color
    movw $25, %ax
    movw $-3, %bx
    movw $1, %cx
    movw $8, %dx
    call crater_fill_part
    movw $23, %ax
    movw $-4, %bx
    movw $5, %cx
    movw $1, %dx
    call crater_fill_part
    movw $3, %ax
    call crater_draw_wheel
    movw $13, %ax
    call crater_draw_wheel
    movw $23, %ax
    call crater_draw_wheel
    popa
    ret

crater_draw_wheel:
    pusha
    movw $CR_WHEEL_TOP, %bx
    cmpw $0, crater_height
    jne crater_wheel_lifted
    movw crater_distance, %si
    addw %ax, %si
    shrw $CR_BUMP_SHIFT, %si
    andw $CR_BUMP_MASK, %si
    movb crater_bumps(%si), %cl
    xorb %ch, %ch
    subw %cx, %bx
crater_wheel_lifted:
    movb $CR_WHEEL_COLOR, draw_color
    pushw %ax
    pushw %bx
    incw %ax
    movw $4, %cx
    movw $6, %dx
    call crater_fill_part
    popw %bx
    popw %ax
    pushw %ax
    pushw %bx
    incw %bx
    movw $6, %cx
    movw $4, %dx
    call crater_fill_part
    popw %bx
    popw %ax
    movb $CR_HUB_COLOR, draw_color
    addw $2, %ax
    addw $2, %bx
    movw $2, %cx
    movw $2, %dx
    call crater_fill_part
    popa
    ret

crater_draw_drones:
    xorw %bp, %bp
crater_draw_next_drone:
    cmpw $0, crater_drone_active(%bp)
    je crater_next_drone_drawn
    movw crater_drone_x(%bp), %ax
    movw crater_drone_y(%bp), %bx
    call crater_draw_drone
crater_next_drone_drawn:
    addw $2, %bp
    cmpw $CR_DRONE_SLOTS * 2, %bp
    jb crater_draw_next_drone
    ret

crater_draw_bombs:
    movb $CR_BOMB_COLOR, draw_color
    xorw %bp, %bp
crater_draw_bomb:
    cmpw $0, crater_bomb_active(%bp)
    je crater_bomb_drawn
    movw crater_bomb_x(%bp), %ax
    movw crater_bomb_y(%bp), %bx
    movw $CR_BOMB_WIDTH, %cx
    movw $CR_BOMB_HEIGHT, %dx
    call crater_fill
crater_bomb_drawn:
    addw $2, %bp
    cmpw $CR_BOMB_SLOTS * 2, %bp
    jb crater_draw_bomb
    ret

crater_draw_shots:
    movb $CR_FORWARD_SHOT_COLOR, draw_color
    cmpw $0, crater_forward_active
    je crater_forward_drawn
    movw crater_forward_x, %ax
    movw crater_forward_y, %bx
    movw $CR_SHOT_LENGTH, %cx
    movw $1, %dx
    call crater_fill
crater_forward_drawn:
    movb $CR_UP_SHOT_COLOR, draw_color
    cmpw $0, crater_up_active
    je crater_up_drawn
    movw crater_up_x, %ax
    movw crater_up_y, %bx
    movw $1, %cx
    movw $CR_SHOT_LENGTH, %dx
    call crater_fill
crater_up_drawn:
    ret

crater_draw_blasts:
    xorw %bp, %bp
crater_draw_blast:
    movw crater_blast_timer(%bp), %si
    testw %si, %si
    jz crater_blast_drawn
    movb $CR_BLAST_COLOR, draw_color
    testw $CR_BLAST_COLOR_BIT, %si
    jz crater_blast_color_known
    movb $CR_BLAST_FLASH_COLOR, draw_color
crater_blast_color_known:
    movw $CR_BLAST_FRAMES + CR_BLAST_GROWTH, %di
    subw %si, %di
    shrw $1, %di
    movw $CR_BLAST_SPARKS, crater_spark_count
crater_draw_spark:
    movw %di, %ax
    shlw $1, %ax
    incw %ax
    call random_below
    subw %di, %ax
    addw crater_blast_y(%bp), %ax
    movw %ax, %bx
    movw %di, %ax
    shlw $1, %ax
    incw %ax
    call random_below
    subw %di, %ax
    addw crater_blast_x(%bp), %ax
    cmpw $CR_SKY_TOP, %bx
    jl crater_spark_drawn
    cmpw $SCREEN_HEIGHT - 2, %bx
    jg crater_spark_drawn
    movw $2, %cx
    movw $2, %dx
    call crater_fill
crater_spark_drawn:
    decw crater_spark_count
    jnz crater_draw_spark
crater_blast_drawn:
    addw $2, %bp
    cmpw $CR_BLAST_SLOTS * 2, %bp
    jb crater_draw_blast
    ret

crater_draw_hud:
    movw $CR_SCORE_LABEL_X, %ax
    movw $HUD_TEXT_Y, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $score_label_text, %si
    call print_at
    movw crater_score, %ax
    call format_number
    movw $CR_SCORE_X, %ax
    movb $YELLOW, %cl
    call print_at
    movw $CR_LIVES_LABEL_X, %ax
    movb $WHITE, %cl
    movw $crater_lives_label_text, %si
    call print_at
    movw crater_lives, %ax
    call format_number
    movw $CR_LIVES_X, %ax
    movb $YELLOW, %cl
    call print_at
    movw $CR_STAGE_X, %ax
    movb $LIGHT_CYAN, %cl
    movw $crater_stage_text, %si
    call print_at
    cmpw $0, crater_banner_timer
    je crater_hud_drawn
    cmpw $0, crater_lives
    je crater_hud_drawn
    movw $CR_BANNER_Y, %bx
    movb $YELLOW, %cl
    movw $2, %dx
    movw $crater_stage_text, %si
    call print_centered
crater_hud_drawn:
    ret

crater_title_text:          .asciz "MOON PATROL  "
crater_intro_text:          .asciz "DRIVE YOUR ROVER ACROSS THE MOON"
crater_stages_text:         .asciz "STAGES A TO Z  -  5 LIVES"
crater_crater_text:         .asciz "CRATER - JUMP OVER IT"
crater_boulder_text:        .asciz "BOULDER - JUMP IT OR SHOOT AHEAD"
crater_drone_text:          .asciz "DRONE - SHOOT UP, DODGE BOMBS"
crater_points_text:         .asciz "BOULDER 10 DRONE 20 BOMB 5 STAGE 50"
crater_controls_text:       .asciz "UP JUMP  SPACE FIRE  LEFT/RIGHT SPEED"
crater_escape_text:         .asciz "ESC QUITS"
crater_lives_label_text:    .asciz "LIVES"
crater_won_text:            .asciz "COURSE COMPLETE"
crater_stage_text:          .asciz "STAGE A"
crater_bumps:               .byte 0, 0, 1, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 1
crater_ridge_color:         .byte 0
crater_outline_active:      .byte 0
crater_ridge_dithered:      .byte 0

.p2align 1
crater_outline_dx:          .word -1, 0, 1, -1, 1, -1, 0, 1
crater_outline_dy:          .word -1, -1, -1, 0, 0, 1, 1, 1
crater_score:               .word 0
crater_shot_sound:          .word 597, 1, 746, 1, 918, 1, 1193, 1, 1491, 1, 0, 0
crater_explosion_sound:     .word 10847, 2, 16345, 2, 12175, 2, 19245, 2, 13714, 2, 21694, 2, 14915, 2, 23864, 3, 17045, 3, 26515, 4, 0, 0
crater_lives:               .word 0
crater_stage:               .word 0
crater_distance:            .word 0
crater_next_spawn:          .word 0
crater_speed:               .word 0
crater_banner_timer:        .word 0
crater_drone_spawn_timer:   .word 0
crater_part_x:              .word 0
crater_part_y:              .word 0
crater_ridge_base:          .word 0
crater_ridge_top:           .word 0
crater_spark_count:         .word 0
crater_star_x:              .space CR_STAR_COUNT * 2
crater_star_y:              .space CR_STAR_COUNT * 2
crater_objects_start:
crater_scroll_fraction:     .word 0
crater_height:              .word 0
crater_velocity:            .word 0
crater_crash_timer:         .word 0
crater_forward_active:      .word 0
crater_forward_x:           .word 0
crater_forward_y:           .word 0
crater_up_active:           .word 0
crater_up_x:                .word 0
crater_up_y:                .word 0
crater_ground_kind:         .space CR_GROUND_SLOTS * 2
crater_ground_x:            .space CR_GROUND_SLOTS * 2
crater_ground_width:        .space CR_GROUND_SLOTS * 2
crater_drone_active:        .space CR_DRONE_SLOTS * 2
crater_drone_x:             .space CR_DRONE_SLOTS * 2
crater_drone_y:             .space CR_DRONE_SLOTS * 2
crater_drone_hover:         .space CR_DRONE_SLOTS * 2
crater_drone_life:          .space CR_DRONE_SLOTS * 2
crater_drone_bomb_timer:    .space CR_DRONE_SLOTS * 2
crater_bomb_active:         .space CR_BOMB_SLOTS * 2
crater_bomb_x:              .space CR_BOMB_SLOTS * 2
crater_bomb_y:              .space CR_BOMB_SLOTS * 2
crater_blast_timer:         .space CR_BLAST_SLOTS * 2
crater_blast_x:             .space CR_BLAST_SLOTS * 2
crater_blast_y:             .space CR_BLAST_SLOTS * 2
crater_objects_end:
crater_far_ridge:           .space CR_RIDGE_SIZE
crater_near_ridge:          .space CR_RIDGE_SIZE
