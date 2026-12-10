.equ WALL_TOP_Y, 16
.equ WALL_BOTTOM_Y, 196
.equ WALL_HEIGHT, 4
.equ PLAY_TOP, 20
.equ PLAY_BOTTOM, 196

.equ BAT_WIDTH, 4
.equ BAT_HEIGHT, 32
.equ PLAYER_X, 10
.equ COMPUTER_X, 306
.equ PLAYER_SPEED, 3
.equ BAT_LOWEST_Y, PLAY_BOTTOM - BAT_HEIGHT
.equ BAT_START_Y, (PLAY_TOP + PLAY_BOTTOM - BAT_HEIGHT) / 2

.equ BALL_SIZE, 4
.equ SUBPIXEL_SHIFT, 4
.equ BALL_START_SPEED, 8
.equ BALL_SPEED_STEP, 2
.equ BALL_MAX_SPEED, 64
.equ DEFLECTIONS_PER_SPEEDUP, 10
.equ WALL_POINTS, 1
.equ PLAYER_BAT_POINTS, 4
.equ BALL_GAP_FROM_BAT, 5
.equ BALL_START_X, PLAYER_X + BAT_WIDTH + BALL_GAP_FROM_BAT
.equ BALL_START_Y, BAT_START_Y + (BAT_HEIGHT - BALL_SIZE) / 2
.equ BALL_LOWEST_Y, PLAY_BOTTOM - BALL_SIZE
.equ BALL_LOST_X, -BALL_SIZE

.equ CENTER_LINE_X, 159
.equ CENTER_DASH_WIDTH, 2
.equ CENTER_DASH_HEIGHT, 4
.equ CENTER_DASH_STEP, 8

pong_game:
pong_title:
    call flush_key_presses
pong_title_loop:
    call clear_back_buffer
    movw $30, %bx
    movb $YELLOW, %cl
    movw $6, %dx
    movw $pong_title_text, %si
    call print_centered
    movw $100, %bx
    movb $LIGHT_GREEN, %cl
    movw $1, %dx
    movw $pong_controls_text, %si
    call print_centered
    movw $116, %bx
    movb $YELLOW, %cl
    movw $pong_points_text, %si
    call print_centered
    movw $132, %bx
    movb $LIGHT_CYAN, %cl
    movw $pong_speedup_text, %si
    call print_centered
    movw $148, %bx
    movb $LIGHT_RED, %cl
    movw $pong_life_text, %si
    call print_centered
    movw $172, %bx
    call draw_start_prompt
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je pong_exit
    cmpb $ACTION_START, %al
    jne pong_title_loop

    movw $BAT_START_Y, player_y
    movw $BAT_START_Y, computer_y
    movw $BALL_START_X << SUBPIXEL_SHIFT, ball_fine_x
    movw $BALL_START_Y << SUBPIXEL_SHIFT, ball_fine_y
    movw $BALL_START_SPEED, ball_speed
    movw $BALL_START_SPEED, ball_dx
    movw $-BALL_START_SPEED, ball_dy
    movw $0, deflections
    movw $0, score
    call sync_ball_pixels
    call flush_key_presses

pong_play_loop:
    call read_key_press
    cmpb $SCAN_ESC, %al
    je pong_exit
    call pong_move_player
    call pong_move_ball
    call follow_ball_with_computer
    call pong_draw_scene
    call present_frame
    cmpw $BALL_LOST_X, ball_x
    jg pong_play_loop

    call flush_key_presses
pong_game_over_loop:
    call pong_draw_scene
    call draw_game_over_banner
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je pong_exit
    cmpb $ACTION_START, %al
    jne pong_game_over_loop
    jmp pong_title
pong_exit:
    ret

pong_move_player:
    movb key_state + SCAN_W, %al
    orb key_state + SCAN_UP, %al
    jz player_up_done
    subw $PLAYER_SPEED, player_y
    cmpw $PLAY_TOP, player_y
    jge player_up_done
    movw $PLAY_TOP, player_y
player_up_done:
    movb key_state + SCAN_S, %al
    orb key_state + SCAN_DOWN, %al
    jz player_down_done
    addw $PLAYER_SPEED, player_y
    cmpw $BAT_LOWEST_Y, player_y
    jle player_down_done
    movw $BAT_LOWEST_Y, player_y
player_down_done:
    ret

pong_move_ball:
    movw ball_dx, %ax
    addw %ax, ball_fine_x
    movw ball_dy, %ax
    addw %ax, ball_fine_y
    call sync_ball_pixels
    cmpw $0, ball_dy
    jg check_bottom_wall
    cmpw $PLAY_TOP, ball_y
    jg check_bats
    movw $PLAY_TOP << SUBPIXEL_SHIFT, ball_fine_y
    negw ball_dy
    addw $WALL_POINTS, score
    call count_deflection
    jmp check_bats
check_bottom_wall:
    cmpw $BALL_LOWEST_Y, ball_y
    jl check_bats
    movw $BALL_LOWEST_Y << SUBPIXEL_SHIFT, ball_fine_y
    negw ball_dy
    addw $WALL_POINTS, score
    call count_deflection
check_bats:
    cmpw $0, ball_dx
    jg check_computer_bat
    cmpw $PLAYER_X + BAT_WIDTH, ball_x
    jg ball_moved
    cmpw $PLAYER_X - BALL_SIZE, ball_x
    jle ball_moved
    movw ball_y, %ax
    addw $BALL_SIZE, %ax
    cmpw player_y, %ax
    jle ball_moved
    movw player_y, %ax
    addw $BAT_HEIGHT, %ax
    cmpw %ax, ball_y
    jge ball_moved
    movw $(PLAYER_X + BAT_WIDTH) << SUBPIXEL_SHIFT, ball_fine_x
    negw ball_dx
    addw $PLAYER_BAT_POINTS, score
    call count_deflection
    jmp ball_moved
check_computer_bat:
    cmpw $COMPUTER_X - BALL_SIZE, ball_x
    jl ball_moved
    movw $(COMPUTER_X - BALL_SIZE) << SUBPIXEL_SHIFT, ball_fine_x
    negw ball_dx
    call count_deflection
ball_moved:
    call sync_ball_pixels
    ret

sync_ball_pixels:
    movw ball_fine_x, %ax
    sarw $SUBPIXEL_SHIFT, %ax
    movw %ax, ball_x
    movw ball_fine_y, %ax
    sarw $SUBPIXEL_SHIFT, %ax
    movw %ax, ball_y
    ret

count_deflection:
    pushw %si
    movw $pong_deflection_sound, %si
    call sound_play
    popw %si
    incw deflections
    movw deflections, %ax
    xorw %dx, %dx
    movw $DEFLECTIONS_PER_SPEEDUP, %bx
    divw %bx
    testw %dx, %dx
    jnz speed_unchanged
    movw ball_speed, %bx
    addw $BALL_SPEED_STEP, %bx
    cmpw $BALL_MAX_SPEED, %bx
    jle speed_within_limit
    movw $BALL_MAX_SPEED, %bx
speed_within_limit:
    movw %bx, ball_speed
    movw %bx, %ax
    cmpw $0, ball_dx
    jg horizontal_speed_set
    negw %ax
horizontal_speed_set:
    movw %ax, ball_dx
    movw %bx, %ax
    cmpw $0, ball_dy
    jg vertical_speed_set
    negw %ax
vertical_speed_set:
    movw %ax, ball_dy
speed_unchanged:
    ret

follow_ball_with_computer:
    movw ball_y, %ax
    subw $(BAT_HEIGHT - BALL_SIZE) / 2, %ax
    cmpw $PLAY_TOP, %ax
    jge computer_above_floor
    movw $PLAY_TOP, %ax
computer_above_floor:
    cmpw $BAT_LOWEST_Y, %ax
    jle computer_placed
    movw $BAT_LOWEST_Y, %ax
computer_placed:
    movw %ax, computer_y
    ret

pong_draw_scene:
    call clear_back_buffer
    movw $8, %ax
    movw $HUD_TEXT_Y, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $score_label_text, %si
    call print_at
    movw score, %ax
    call format_number
    movw $56, %ax
    movb $YELLOW, %cl
    call print_at
    movb $GREY, draw_color
    xorw %ax, %ax
    movw $WALL_TOP_Y, %bx
    movw $SCREEN_WIDTH, %cx
    movw $WALL_HEIGHT, %dx
    call fill_rect
    movw $WALL_BOTTOM_Y, %bx
    call fill_rect
    movb $DARK_GREY, draw_color
    movw $CENTER_LINE_X, %ax
    movw $PLAY_TOP + 2, %bx
    movw $CENTER_DASH_WIDTH, %cx
    movw $CENTER_DASH_HEIGHT, %dx
center_line_dash:
    call fill_rect
    addw $CENTER_DASH_STEP, %bx
    cmpw $PLAY_BOTTOM - CENTER_DASH_HEIGHT, %bx
    jle center_line_dash
    movb $LIGHT_GREEN, draw_color
    movw $PLAYER_X, %ax
    movw player_y, %bx
    movw $BAT_WIDTH, %cx
    movw $BAT_HEIGHT, %dx
    call fill_rect
    movb $LIGHT_RED, draw_color
    movw $COMPUTER_X, %ax
    movw computer_y, %bx
    call fill_rect
    movw ball_x, %ax
    cmpw $0, %ax
    jl ball_off_screen
    movb $WHITE, draw_color
    movw ball_y, %bx
    movw $BALL_SIZE, %cx
    movw $BALL_SIZE, %dx
    call fill_rect
ball_off_screen:
    ret

pong_title_text:     .asciz "PONG"
pong_controls_text:  .asciz "PLAYER: W/S OR ARROW KEYS"
pong_points_text:    .asciz "PLAYER BAT 4 PTS - WALL 1 PT"
pong_speedup_text:   .asciz "SPEED UP EVERY 10 DEFLECTIONS"
pong_life_text:      .asciz "ONLY 1 LIFE"

.p2align 1
pong_deflection_sound:  .word 1356, 3, 0, 0
player_y:       .word 0
computer_y:     .word 0
ball_x:         .word 0
ball_y:         .word 0
ball_dx:        .word 0
ball_dy:        .word 0
ball_fine_x:    .word 0
ball_fine_y:    .word 0
ball_speed:     .word 0
deflections:    .word 0
score:          .word 0
