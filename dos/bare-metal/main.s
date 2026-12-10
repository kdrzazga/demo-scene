.code16
.text

.include "constants.s"

.equ MENU_ROWS, 8
.equ MENU_COLUMNS, 2
.equ MENU_C64_ROW, 4
.equ MENU_MUNCHER_ROW, 5
.equ MENU_CRATER_ROW, 6
.equ MENU_KDPAINT_ROW, 7
.equ MENU_CGA_COLUMN, 0
.equ MENU_VGA_COLUMN, 1
.equ MENU_TOP, 62
.equ MENU_ROW_SPACING, 13
.equ MENU_NAME_X, 24
.equ MENU_CGA_X, 168
.equ MENU_VGA_X, 240
.equ MENU_HIGHLIGHT_MARGIN_X, 4
.equ MENU_HIGHLIGHT_MARGIN_Y, 3
.equ MENU_HIGHLIGHT_WIDTH, 64
.equ MENU_HIGHLIGHT_HEIGHT, 14

.globl start
start:
    cli
    movw %cs, %ax
    movw %ax, %ds
    movw %ax, %ss
    movw $0xFFF0, %sp
    sti
    cld
    call set_video_mode
    call copy_bios_font
    call install_keyboard_handler
    call seed_random
    movw $BACK_SEGMENT, %ax
    movw %ax, %es

main_menu:
    call flush_key_presses
menu_loop:
    call clear_back_buffer
    movw $24, %bx
    movb $LIGHT_GREEN, %cl
    movw $2, %dx
    movw $menu_title_text, %si
    call print_centered
    movw $48, %bx
    movb $LIGHT_RED, %cl
    movw $1, %dx
    movw $menu_subtitle_text, %si
    call print_centered
    xorw %bp, %bp
menu_draw_row:
    movw %bp, %ax
    movw $MENU_ROW_SPACING, %dx
    mulw %dx
    addw $MENU_TOP, %ax
    movw %ax, %bx
    movw %bp, %si
    shlw $1, %si
    movw menu_names(%si), %si
    movw $MENU_NAME_X, %ax
    movb $YELLOW, %cl
    movw $1, %dx
    call print_at
    movw $MENU_CGA_COLUMN, %di
menu_draw_choice:
    call menu_draw_choice_label
    incw %di
    cmpw $MENU_COLUMNS, %di
    jb menu_draw_choice
    incw %bp
    cmpw $MENU_ROWS, %bp
    jb menu_draw_row
    movw $172, %bx
    movb $LIGHT_RED, %cl
    movw $1, %dx
    movw $menu_help_text, %si
    call print_centered
    movw $186, %bx
    movw $menu_escape_text, %si
    call print_centered
    call present_frame
    call read_key_press
    jz menu_loop
    cmpb $SCAN_UP, %al
    je menu_row_up
    cmpb $SCAN_W, %al
    je menu_row_up
    cmpb $SCAN_DOWN, %al
    je menu_row_down
    cmpb $SCAN_S, %al
    je menu_row_down
    cmpb $SCAN_LEFT, %al
    je menu_column_cga
    cmpb $SCAN_A, %al
    je menu_crater_cga
    cmpb $SCAN_B, %al
    je menu_crater_vga
    cmpb $SCAN_C, %al
    je menu_kdpaint_vga
    cmpb $SCAN_RIGHT, %al
    je menu_column_vga
    cmpb $SCAN_D, %al
    je menu_column_vga
    cmpb $SCAN_SPACE, %al
    je menu_launch
    cmpb $SCAN_ENTER, %al
    je menu_launch
    cmpb $SCAN_1, %al
    jb menu_loop
    cmpb $SCAN_0, %al
    ja menu_loop
    jne menu_digit_known
    incb %al
menu_digit_known:
    subb $SCAN_1, %al
    xorb %ah, %ah
    xorw %dx, %dx
    movw $MENU_COLUMNS, %bx
    divw %bx
    movw %ax, menu_row
    movw %dx, menu_column
    call menu_fit_column
    jmp menu_launch
menu_crater_cga:
    movw $MENU_CRATER_ROW, menu_row
    movw $MENU_CGA_COLUMN, menu_column
    jmp menu_launch
menu_kdpaint_vga:
    movw $MENU_KDPAINT_ROW, menu_row
    movw $MENU_VGA_COLUMN, menu_column
    jmp menu_launch
menu_crater_vga:
    movw $MENU_CRATER_ROW, menu_row
    movw $MENU_VGA_COLUMN, menu_column
    jmp menu_launch
menu_row_up:
    movw menu_row, %ax
    addw $MENU_ROWS - 1, %ax
    jmp menu_wrap_row
menu_row_down:
    movw menu_row, %ax
    incw %ax
menu_wrap_row:
    xorw %dx, %dx
    movw $MENU_ROWS, %bx
    divw %bx
    movw %dx, menu_row
    call menu_fit_column
    jmp menu_loop
menu_column_cga:
    movw $MENU_CGA_COLUMN, menu_column
    call menu_fit_column
    jmp menu_loop
menu_column_vga:
    movw $MENU_VGA_COLUMN, menu_column
    jmp menu_loop
menu_launch:
    call menu_choice_index
    movb menu_choice_is_cga(%bx), %al
    movb %al, cga_active
    call set_video_mode
    shlw $1, %bx
    call *menu_choice_programs(%bx)
    movb $1, cga_active
    call set_video_mode
    jmp main_menu

menu_fit_column:
    cmpw $MENU_KDPAINT_ROW, menu_row
    je menu_force_vga
    cmpw $MENU_C64_ROW, menu_row
    jb menu_column_fits
    cmpw $MENU_MUNCHER_ROW, menu_row
    ja menu_column_fits
menu_force_vga:
    movw $MENU_VGA_COLUMN, menu_column
menu_column_fits:
    ret

menu_choice_index:
    movw menu_row, %bx
    shlw $1, %bx
    addw menu_column, %bx
    ret

menu_draw_choice_label:
    pusha
    movw %bp, %si
    shlw $1, %si
    addw %di, %si
    shlw $1, %si
    movw menu_choice_labels(%si), %si
    testw %si, %si
    jz menu_choice_label_drawn
    movw $MENU_CGA_X, %ax
    cmpw $MENU_VGA_COLUMN, %di
    jne menu_choice_x_known
    movw $MENU_VGA_X, %ax
menu_choice_x_known:
    movb $GREY, %cl
    cmpw menu_row, %bp
    jne menu_choice_colored
    cmpw menu_column, %di
    jne menu_choice_colored
    pushw %ax
    pushw %bx
    subw $MENU_HIGHLIGHT_MARGIN_X, %ax
    subw $MENU_HIGHLIGHT_MARGIN_Y, %bx
    movw $MENU_HIGHLIGHT_WIDTH, %cx
    movw $MENU_HIGHLIGHT_HEIGHT, %dx
    movb $LIGHT_RED, draw_color
    call fill_rect
    popw %bx
    popw %ax
    movb $YELLOW, %cl
menu_choice_colored:
    movw $1, %dx
    call print_at
menu_choice_label_drawn:
    popa
    ret

launch_c64:
    cli
    xorw %ax, %ax
    movw %ax, %es
    movw bios_keyboard_vector, %ax
    movw %ax, %es:KEYBOARD_VECTOR
    movw bios_keyboard_vector + 2, %ax
    movw %ax, %es:KEYBOARD_VECTOR + 2
    movw $c64_launch_stub, %si
    movw $LAUNCH_STUB_ADDRESS, %di
    movw $c64_launch_stub_end - c64_launch_stub, %cx
    rep movsb
    ljmp $0, $LAUNCH_STUB_ADDRESS

c64_launch_stub:
    xorw %ax, %ax
    movw %ax, %ss
    movw $LAUNCH_STACK_TOP, %sp
    movw $C64_KERNEL_STAGING_SEGMENT, %ax
    movw %ax, %ds
    movw $C64_SEGMENT, %ax
    movw %ax, %es
    xorw %si, %si
    xorw %di, %di
    movw $C64_KERNEL_WORDS, %cx
    rep movsw
    xorw %ax, %ax
    movw %ax, %ds
    movb BOOT_DRIVE_ADDRESS, %dl
    sti
    ljmp $C64_SEGMENT, $0
c64_launch_stub_end:

menu_title_text:        .asciz "BARE METAL APPS"
menu_subtitle_text:     .asciz "NO OS: CGA 04H AND VGA 13H MODES"
menu_pong_name:         .asciz "PONG"
menu_tictactoe_name:    .asciz "TIC TAC TOE"
menu_snake_name:        .asciz "SNAKE"
menu_eggs_name:         .asciz "RUSSIAN EGGS"
menu_c64_name:          .asciz "C64 EMULATOR"
menu_muncher_name:      .asciz "PACMAN"
menu_choice_1_text:     .asciz "1 - CGA"
menu_choice_2_text:     .asciz "2 - VGA"
menu_choice_3_text:     .asciz "3 - CGA"
menu_choice_4_text:     .asciz "4 - VGA"
menu_choice_5_text:     .asciz "5 - CGA"
menu_choice_6_text:     .asciz "6 - VGA"
menu_choice_7_text:     .asciz "7 - CGA"
menu_choice_8_text:     .asciz "8 - VGA"
menu_choice_9_text:     .asciz "9 - VGA"
menu_choice_0_text:     .asciz "0 - VGA"
menu_choice_a_text:     .asciz "A - CGA"
menu_choice_b_text:     .asciz "B - VGA"
menu_choice_c_text:     .asciz "C - VGA"
menu_kdpaint_name:      .asciz "KDPAINT"
menu_crater_name:       .asciz "MOON PATROL"
menu_help_text:         .asciz "0-9 A-C OR ARROWS + ENTER"
menu_escape_text:       .asciz "ESC RETURNS HERE - C64 NEEDS REBOOT"
menu_choice_is_cga:     .byte 1, 0, 1, 0, 1, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0

.p2align 1
menu_row:               .word 0
menu_column:            .word 0
menu_names:             .word menu_pong_name, menu_tictactoe_name, menu_snake_name, menu_eggs_name, menu_c64_name, menu_muncher_name, menu_crater_name, menu_kdpaint_name
menu_choice_labels:     .word menu_choice_1_text, menu_choice_2_text, menu_choice_3_text, menu_choice_4_text
                        .word menu_choice_5_text, menu_choice_6_text, menu_choice_7_text, menu_choice_8_text
                        .word 0, menu_choice_9_text, 0, menu_choice_0_text, menu_choice_a_text, menu_choice_b_text, 0, menu_choice_c_text
menu_choice_programs:   .word pong_game, pong_game, tictactoe_game, tictactoe_game
                        .word snake_game, snake_game, eggs_game, eggs_game
                        .word launch_c64, launch_c64, muncher_game, muncher_game, crater_game, crater_game, kdpaint_game, kdpaint_game

.include "lib.s"
.include "pong.s"
.include "tictactoe.s"
.include "snake.s"
.include "eggs.s"
.include "muncher.s"
.include "crater.s"
.include "kdpaint/kdpaint.s"
