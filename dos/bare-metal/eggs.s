.equ EGGS_RAMP_COUNT, 4
.equ EGGS_STEPS, 5
.equ EGGS_STEP_WIDTH, 16
.equ EGGS_STEP_DROP, 6
.equ EGGS_RAMP_THICKNESS, 3
.equ EGGS_EGG_INSET_X, 4
.equ EGGS_EGG_HEIGHT, 8
.equ EGGS_START_TICK, 36
.equ EGGS_MIN_TICK, 8
.equ EGGS_TICK_STEP, 4
.equ EGGS_PER_SPEEDUP, 15
.equ EGGS_PER_EXTRA_HEN, 10
.equ EGGS_MAX_MISSES, 3
.equ EGGS_SPLAT_FRAMES, 40
.equ EGGS_LEFT, 0
.equ EGGS_RIGHT, 1
.equ EGGS_TOP, 0
.equ EGGS_BOTTOM, 1
.equ EGGS_GROUND_Y, 184
.equ EGGS_GROUND_HEIGHT, 2
.equ EGGS_SPLAT_Y, 176
.equ EGGS_HEN_SCALE, 3
.equ EGGS_HEN_RISE, 22
.equ EGGS_NEST_WIDTH, 30
.equ EGGS_NEST_HEIGHT, 5
.equ EGGS_WOLF_SCALE, 5
.equ EGGS_WOLF_HEAD_X, 140
.equ EGGS_WOLF_HEAD_Y, 46
.equ EGGS_BASKET_WIDTH, 22
.equ EGGS_BASKET_HEIGHT, 8
.equ EGGS_ARM_WIDTH, 10
.equ EGGS_ARM_HEIGHT, 3

eggs_game:
eggs_title:
    call flush_key_presses
eggs_title_loop:
    call clear_back_buffer
    movw $28, %bx
    movb $YELLOW, %cl
    movw $3, %dx
    movw $eggs_title_text, %si
    call print_centered
    movw $70, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $eggs_story_text, %si
    call print_centered
    movw $86, %bx
    movb $LIGHT_GREEN, %cl
    movw $eggs_controls_text, %si
    call print_centered
    movw $106, %bx
    movb $LIGHT_CYAN, %cl
    movw $eggs_hens_text, %si
    call print_centered
    movw $122, %bx
    movw $eggs_speedup_text, %si
    call print_centered
    movw $142, %bx
    movb $LIGHT_RED, %cl
    movw $eggs_misses_rule_text, %si
    call print_centered
    movw $172, %bx
    call draw_start_prompt
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je eggs_exit
    cmpb $ACTION_START, %al
    jne eggs_title_loop

    xorw %bx, %bx
eggs_clear_ramp:
    movb $0, eggs_egg_steps(%bx)
    incw %bx
    cmpw $EGGS_RAMP_COUNT, %bx
    jb eggs_clear_ramp
    movw $0, eggs_laid
    movw $0, eggs_score
    movw $0, eggs_misses
    movw $0, eggs_splat_timer
    movw $EGGS_LEFT, eggs_wolf_side
    movw $EGGS_TOP, eggs_wolf_level
    movw $EGGS_START_TICK, eggs_tick_frames
    movw $EGGS_START_TICK, eggs_tick_timer
    call flush_key_presses
eggs_play_loop:
    call eggs_handle_keys
    jc eggs_exit
    cmpw $0, eggs_splat_timer
    je eggs_splat_faded
    decw eggs_splat_timer
eggs_splat_faded:
    decw eggs_tick_timer
    jnz eggs_frame
    movw eggs_tick_frames, %ax
    movw %ax, eggs_tick_timer
    call eggs_tick
    cmpw $EGGS_MAX_MISSES, eggs_misses
    jae eggs_over
eggs_frame:
    call eggs_draw_scene
    call present_frame
    jmp eggs_play_loop
eggs_over:
    call flush_key_presses
eggs_game_over_loop:
    call eggs_draw_scene
    call draw_game_over_banner
    call present_frame
    call read_screen_action
    cmpb $ACTION_LEAVE, %al
    je eggs_exit
    cmpb $ACTION_START, %al
    jne eggs_game_over_loop
    jmp eggs_title
eggs_exit:
    ret

eggs_handle_keys:
    call read_key_press
    jz eggs_keys_done
    cmpb $SCAN_ESC, %al
    je eggs_escape
    cmpb $SCAN_LEFT, %al
    je eggs_basket_left
    cmpb $SCAN_A, %al
    je eggs_basket_left
    cmpb $SCAN_RIGHT, %al
    je eggs_basket_right
    cmpb $SCAN_D, %al
    je eggs_basket_right
    cmpb $SCAN_UP, %al
    je eggs_basket_up
    cmpb $SCAN_W, %al
    je eggs_basket_up
    cmpb $SCAN_DOWN, %al
    je eggs_basket_down
    cmpb $SCAN_S, %al
    je eggs_basket_down
    jmp eggs_handle_keys
eggs_basket_left:
    movw $EGGS_LEFT, eggs_wolf_side
    jmp eggs_handle_keys
eggs_basket_right:
    movw $EGGS_RIGHT, eggs_wolf_side
    jmp eggs_handle_keys
eggs_basket_up:
    movw $EGGS_TOP, eggs_wolf_level
    jmp eggs_handle_keys
eggs_basket_down:
    movw $EGGS_BOTTOM, eggs_wolf_level
    jmp eggs_handle_keys
eggs_keys_done:
    clc
    ret
eggs_escape:
    stc
    ret

eggs_basket_ramp:
    movw eggs_wolf_side, %ax
    shlw $1, %ax
    addw eggs_wolf_level, %ax
    ret

eggs_tick:
    xorw %bx, %bx
eggs_advance_egg:
    movb eggs_egg_steps(%bx), %al
    testb %al, %al
    jz eggs_egg_advanced
    cmpb $EGGS_STEPS, %al
    jb eggs_roll_egg
    movb $0, eggs_egg_steps(%bx)
    call eggs_land_egg
    jmp eggs_egg_advanced
eggs_roll_egg:
    incb eggs_egg_steps(%bx)
eggs_egg_advanced:
    incw %bx
    cmpw $EGGS_RAMP_COUNT, %bx
    jb eggs_advance_egg
    call eggs_lay_egg
    ret

eggs_land_egg:
    call eggs_basket_ramp
    cmpw %bx, %ax
    jne eggs_egg_broken
    incw eggs_score
    ret
eggs_egg_broken:
    incw eggs_misses
    movw %bx, eggs_splat_ramp
    movw $EGGS_SPLAT_FRAMES, eggs_splat_timer
    ret

eggs_lay_egg:
    xorw %cx, %cx
    xorw %bx, %bx
eggs_count_rolling:
    cmpb $0, eggs_egg_steps(%bx)
    je eggs_ramp_counted
    incw %cx
eggs_ramp_counted:
    incw %bx
    cmpw $EGGS_RAMP_COUNT, %bx
    jb eggs_count_rolling
    movw eggs_laid, %ax
    xorw %dx, %dx
    movw $EGGS_PER_EXTRA_HEN, %bx
    divw %bx
    incw %ax
    cmpw $EGGS_RAMP_COUNT, %ax
    jbe eggs_laying_hens_known
    movw $EGGS_RAMP_COUNT, %ax
eggs_laying_hens_known:
    cmpw %ax, %cx
    jae eggs_nothing_laid
    movw $EGGS_RAMP_COUNT, %ax
    call random_below
    movw %ax, %bx
eggs_find_free_ramp:
    cmpb $0, eggs_egg_steps(%bx)
    je eggs_free_ramp_found
    incw %bx
    andw $EGGS_RAMP_COUNT - 1, %bx
    jmp eggs_find_free_ramp
eggs_free_ramp_found:
    movb $1, eggs_egg_steps(%bx)
    incw eggs_laid
    movw eggs_laid, %ax
    xorw %dx, %dx
    movw $EGGS_PER_SPEEDUP, %bx
    divw %bx
    testw %dx, %dx
    jnz eggs_nothing_laid
    movw eggs_tick_frames, %ax
    subw $EGGS_TICK_STEP, %ax
    cmpw $EGGS_MIN_TICK, %ax
    jl eggs_nothing_laid
    movw %ax, eggs_tick_frames
eggs_nothing_laid:
    ret

eggs_step_origin:
    movw %cx, %ax
    imulw eggs_ramp_direction(%bx), %ax
    addw eggs_ramp_x(%bx), %ax
    movw %cx, %dx
    imulw $EGGS_STEP_DROP, %dx
    addw eggs_ramp_y(%bx), %dx
    ret

eggs_draw_scene:
    call clear_back_buffer
    movw $8, %ax
    movw $HUD_TEXT_Y, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $score_label_text, %si
    call print_at
    movw eggs_score, %ax
    call format_number
    movw $56, %ax
    movb $YELLOW, %cl
    call print_at
    movw $120, %ax
    movb $WHITE, %cl
    movw $eggs_misses_label_text, %si
    call print_at
    movw eggs_misses, %ax
    call format_number
    addw $4, %si
    movw $176, %ax
    movb $LIGHT_RED, %cl
    call print_at

    movb $GREEN, draw_color
    xorw %ax, %ax
    movw $EGGS_GROUND_Y, %bx
    movw $SCREEN_WIDTH, %cx
    movw $EGGS_GROUND_HEIGHT, %dx
    call fill_rect

    xorw %bx, %bx
eggs_draw_ramp:
    movb $BROWN, draw_color
    pushw %bx
    movw eggs_nest_x(%bx), %ax
    movw eggs_ramp_y(%bx), %bx
    addw $2, %bx
    movw $EGGS_NEST_WIDTH, %cx
    movw $EGGS_NEST_HEIGHT, %dx
    call fill_rect
    popw %bx
    xorw %cx, %cx
eggs_draw_ramp_step:
    call eggs_step_origin
    pushw %bx
    pushw %cx
    movw %dx, %bx
    movw $EGGS_STEP_WIDTH, %cx
    movw $EGGS_RAMP_THICKNESS, %dx
    call fill_rect
    popw %cx
    popw %bx
    incw %cx
    cmpw $EGGS_STEPS, %cx
    jb eggs_draw_ramp_step
    pushw %bx
    movw eggs_hen_x(%bx), %ax
    movw eggs_hen_bitmaps(%bx), %si
    movw eggs_ramp_y(%bx), %bx
    subw $EGGS_HEN_RISE, %bx
    movb $WHITE, %cl
    movw $EGGS_HEN_SCALE, %dx
    movw $GLYPH_SIZE, %di
    call draw_bitmap
    popw %bx
    movw %bx, %si
    shrw $1, %si
    movb eggs_egg_steps(%si), %cl
    xorb %ch, %ch
    jcxz eggs_ramp_drawn
    decw %cx
    call eggs_step_origin
    pushw %bx
    addw $EGGS_EGG_INSET_X, %ax
    movw %dx, %bx
    subw $EGGS_EGG_HEIGHT, %bx
    movb $WHITE, %cl
    movw $1, %dx
    movw $eggs_egg_bitmap, %si
    movw $GLYPH_SIZE, %di
    call draw_bitmap
    popw %bx
eggs_ramp_drawn:
    addw $2, %bx
    cmpw $EGGS_RAMP_COUNT * 2, %bx
    jb eggs_draw_ramp

    movw $EGGS_WOLF_HEAD_X, %ax
    movw $EGGS_WOLF_HEAD_Y, %bx
    movb $GREY, %cl
    movw $EGGS_WOLF_SCALE, %dx
    movw $eggs_wolf_bitmap, %si
    movw $GLYPH_SIZE, %di
    call draw_bitmap
    movb $GREY, draw_color
    movw $146, %ax
    movw $88, %bx
    movw $28, %cx
    movw $52, %dx
    call fill_rect
    movw $148, %ax
    movw $140, %bx
    movw $8, %cx
    movw $44, %dx
    call fill_rect
    movw $164, %ax
    call fill_rect
    call eggs_basket_ramp
    movw %ax, %bx
    shlw $1, %bx
    pushw %bx
    movw eggs_arm_x(%bx), %ax
    movw eggs_basket_y(%bx), %bx
    addw $2, %bx
    movw $EGGS_ARM_WIDTH, %cx
    movw $EGGS_ARM_HEIGHT, %dx
    call fill_rect
    popw %bx
    movb $YELLOW, draw_color
    movw eggs_basket_x(%bx), %ax
    movw eggs_basket_y(%bx), %bx
    movw $EGGS_BASKET_WIDTH, %cx
    movw $EGGS_BASKET_HEIGHT, %dx
    call fill_rect

    cmpw $0, eggs_splat_timer
    je eggs_scene_drawn
    movw eggs_splat_ramp, %bx
    shlw $1, %bx
    movw eggs_splat_x(%bx), %ax
    movw $EGGS_SPLAT_Y, %bx
    movb $YELLOW, %cl
    movw $1, %dx
    movw $eggs_splat_bitmap, %si
    movw $GLYPH_SIZE, %di
    call draw_bitmap
eggs_scene_drawn:
    ret

eggs_title_text:        .asciz "RUSSIAN EGGS"
eggs_story_text:        .asciz "THE WOLF CATCHES EGGS IN A BASKET"
eggs_controls_text:     .asciz "ARROWS OR WASD MOVE THE BASKET"
eggs_hens_text:         .asciz "ONE MORE HEN LAYS EVERY 10 EGGS"
eggs_speedup_text:      .asciz "FASTER EVERY 15 EGGS"
eggs_misses_rule_text:  .asciz "3 BROKEN EGGS END THE GAME"
eggs_misses_label_text: .asciz "BROKEN"
eggs_hen_right_bitmap:  .byte 0x0C, 0x1E, 0x1B, 0x9E, 0xFC, 0xFC, 0x78, 0x24
eggs_hen_left_bitmap:   .byte 0x30, 0x78, 0xD8, 0x79, 0x3F, 0x3F, 0x1E, 0x24
eggs_wolf_bitmap:       .byte 0x81, 0xC3, 0xFF, 0x99, 0xFF, 0xE7, 0x7E, 0x18
eggs_egg_bitmap:        .byte 0x00, 0x18, 0x3C, 0x3C, 0x7E, 0x7E, 0x3C, 0x00
eggs_splat_bitmap:      .byte 0x00, 0x00, 0x00, 0x24, 0x5A, 0xBD, 0x7E, 0xFF
eggs_egg_steps:         .space EGGS_RAMP_COUNT

.p2align 1
eggs_ramp_x:            .word 34, 34, 270, 270
eggs_ramp_direction:    .word 16, 16, -16, -16
eggs_ramp_y:            .word 64, 130, 64, 130
eggs_nest_x:            .word 4, 4, 286, 286
eggs_hen_x:             .word 8, 8, 288, 288
eggs_hen_bitmaps:       .word eggs_hen_right_bitmap, eggs_hen_right_bitmap, eggs_hen_left_bitmap, eggs_hen_left_bitmap
eggs_basket_x:          .word 116, 116, 182, 182
eggs_basket_y:          .word 92, 158, 92, 158
eggs_arm_x:             .word 138, 138, 172, 172
eggs_splat_x:           .word 104, 104, 210, 210
eggs_laid:              .word 0
eggs_score:             .word 0
eggs_misses:            .word 0
eggs_splat_timer:       .word 0
eggs_splat_ramp:        .word 0
eggs_wolf_side:         .word 0
eggs_wolf_level:        .word 0
eggs_tick_frames:       .word 0
eggs_tick_timer:        .word 0
