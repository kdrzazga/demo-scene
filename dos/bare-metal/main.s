.code16
.text

.include "constants.s"

.equ MENU_COLUMNS, 2
.equ MENU_CGA_COLUMN, 0
.equ MENU_VGA_COLUMN, 1
.equ MENU_TOP, 66
.equ MENU_ROW_SPACING, 16
.equ MENU_NAME_X, 24
.equ MENU_CGA_X, 168
.equ MENU_VGA_X, 240
.equ MENU_HIGHLIGHT_MARGIN_X, 4
.equ MENU_HIGHLIGHT_MARGIN_Y, 3
.equ MENU_HIGHLIGHT_WIDTH, 64
.equ MENU_HIGHLIGHT_HEIGHT, 14
.equ MENU_ROWS_FIELD, 0
.equ MENU_SUBTITLE_FIELD, 2
.equ MENU_HELP_FIELD, 4
.equ MENU_ESCAPE_FIELD, 6
.equ MENU_NAMES_FIELD, 8
.equ MENU_LABELS_FIELD, 10
.equ MENU_HOTKEYS_FIELD, 12
.equ MENU_CGA_FIELD, 14
.equ MENU_PROGRAMS_FIELD, 16
.equ SECTION_COUNT, 2
.equ SECTION_TOP, 84
.equ SECTION_SPACING, 32
.equ SECTION_SCALE, 2
.equ SECTION_HIGHLIGHT_X, 96
.equ SECTION_HIGHLIGHT_WIDTH, 128
.equ SECTION_HIGHLIGHT_MARGIN_Y, 4
.equ SECTION_HIGHLIGHT_HEIGHT, 24
.equ TITLE_Y, 24
.equ SUBTITLE_Y, 48
.equ HELP_Y, 172
.equ ESCAPE_Y, 186

.globl start
start:
    cli
    movw %cs, %ax
    movw %ax, %ds
    movw %ax, %ss
    movw $0xFFF0, %sp
    sti
    cld
    call copy_bios_font
    call install_keyboard_handler
    call seed_random
    call loader_start
    call welcome_hold
    call set_video_mode
    movw $BACK_SEGMENT, %ax
    movw %ax, %es
    call tunnel_show
    call intro_show
    call loader_wait_until_finished
    jmp section_menu

.include "lib.s"
.include "loader.s"
.include "intro/tunnel.s"

stage_intro_begin:
.include "intro/intro.s"

stage_rest_begin:
section_menu:
    call flush_key_presses
section_loop:
    movw $menu_subtitle_text, %si
    call draw_menu_heading
    xorw %bp, %bp
section_draw_row:
    movw %bp, %ax
    movw $SECTION_SPACING, %dx
    mulw %dx
    addw $SECTION_TOP, %ax
    movw %ax, %bx
    movb $GREY, %cl
    cmpw section_row, %bp
    jne section_name_colored
    pushw %bx
    movw $SECTION_HIGHLIGHT_X, %ax
    subw $SECTION_HIGHLIGHT_MARGIN_Y, %bx
    movw $SECTION_HIGHLIGHT_WIDTH, %cx
    movw $SECTION_HIGHLIGHT_HEIGHT, %dx
    movb $LIGHT_RED, draw_color
    call fill_rect
    popw %bx
    movb $YELLOW, %cl
section_name_colored:
    movw %bp, %si
    shlw $1, %si
    movw section_names(%si), %si
    movw $SECTION_SCALE, %dx
    call print_centered
    incw %bp
    cmpw $SECTION_COUNT, %bp
    jb section_draw_row
    movw $HELP_Y, %bx
    movb $LIGHT_RED, %cl
    movw $1, %dx
    movw $section_help_text, %si
    call print_centered
    call present_frame
    call read_key_press
    jz section_loop
    cmpb $SCAN_UP, %al
    je section_switch
    cmpb $SCAN_W, %al
    je section_switch
    cmpb $SCAN_DOWN, %al
    je section_switch
    cmpb $SCAN_S, %al
    je section_switch
    cmpb $SCAN_SPACE, %al
    je section_open
    cmpb $SCAN_ENTER, %al
    je section_open
    subb $SCAN_1, %al
    cmpb $SECTION_COUNT, %al
    jae section_loop
    xorb %ah, %ah
    movw %ax, section_row
    jmp section_open
section_switch:
    xorw $1, section_row
    jmp section_loop
section_open:
    movw section_row, %bx
    shlw $1, %bx
    movw section_menus(%bx), %ax
    movw %ax, menu_current
    movw $0, menu_row
    movw $MENU_CGA_COLUMN, menu_column
    call menu_fit_column

main_menu:
    call flush_key_presses
menu_loop:
    movw menu_current, %si
    movw MENU_SUBTITLE_FIELD(%si), %si
    call draw_menu_heading
    xorw %bp, %bp
menu_draw_row:
    movw %bp, %ax
    movw $MENU_ROW_SPACING, %dx
    mulw %dx
    addw $MENU_TOP, %ax
    movw %ax, %bx
    movw %bp, %ax
    shlw $1, %ax
    movw menu_current, %si
    movw MENU_NAMES_FIELD(%si), %si
    addw %ax, %si
    movw (%si), %si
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
    movw menu_current, %si
    cmpw MENU_ROWS_FIELD(%si), %bp
    jb menu_draw_row
    movw $HELP_Y, %bx
    movb $LIGHT_RED, %cl
    movw $1, %dx
    movw MENU_HELP_FIELD(%si), %si
    call print_centered
    movw $ESCAPE_Y, %bx
    movw menu_current, %si
    movw MENU_ESCAPE_FIELD(%si), %si
    call print_centered
    call present_frame
    call read_key_press
    jz menu_loop
    cmpb $SCAN_ESC, %al
    je section_menu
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
    cmpb $SCAN_RIGHT, %al
    je menu_column_vga
    cmpb $SCAN_D, %al
    je menu_column_vga
    cmpb $SCAN_SPACE, %al
    je menu_launch
    cmpb $SCAN_ENTER, %al
    je menu_launch
    movw menu_current, %si
    movw MENU_ROWS_FIELD(%si), %cx
    shlw $1, %cx
    movw MENU_HOTKEYS_FIELD(%si), %si
    xorw %bx, %bx
menu_find_hotkey:
    cmpb %al, (%bx,%si)
    je menu_hotkey_found
    incw %bx
    cmpw %cx, %bx
    jb menu_find_hotkey
    jmp menu_loop
menu_hotkey_found:
    movw %bx, %ax
    shrw $1, %ax
    movw %ax, menu_row
    andw $1, %bx
    movw %bx, menu_column
    jmp menu_launch
menu_row_up:
    movw menu_current, %si
    movw menu_row, %ax
    addw MENU_ROWS_FIELD(%si), %ax
    decw %ax
    jmp menu_wrap_row
menu_row_down:
    movw menu_current, %si
    movw menu_row, %ax
    incw %ax
menu_wrap_row:
    xorw %dx, %dx
    movw MENU_ROWS_FIELD(%si), %bx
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
    call menu_fit_column
    jmp menu_loop
menu_launch:
    call menu_choice_index
    movw menu_current, %si
    movw MENU_CGA_FIELD(%si), %si
    movb (%bx,%si), %al
    movb %al, cga_active
    call set_video_mode
    movw menu_current, %si
    movw MENU_PROGRAMS_FIELD(%si), %si
    shlw $1, %bx
    call *(%bx,%si)
    call sound_stop
    movb $1, cga_active
    call set_video_mode
    jmp main_menu

draw_menu_heading:
    pushw %si
    call clear_back_buffer
    movw $TITLE_Y, %bx
    movb $LIGHT_GREEN, %cl
    movw $2, %dx
    movw $menu_title_text, %si
    call print_centered
    popw %si
    movw $SUBTITLE_Y, %bx
    movb $LIGHT_RED, %cl
    movw $1, %dx
    call print_centered
    ret

menu_fit_column:
    pusha
    call menu_choice_index
    shlw $1, %bx
    movw menu_current, %si
    movw MENU_LABELS_FIELD(%si), %si
    cmpw $0, (%bx,%si)
    jne menu_column_fits
    xorw $1, menu_column
menu_column_fits:
    popa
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
    pushw %bx
    movw menu_current, %bx
    addw MENU_LABELS_FIELD(%bx), %si
    popw %bx
    movw (%si), %si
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
section_games_name:     .asciz "GAMES"
section_apps_name:      .asciz "APPS"
section_help_text:      .asciz "1-2 OR ARROWS + ENTER"
games_subtitle_text:    .asciz "GAMES"
games_help_text:        .asciz "1-9 A B OR ARROWS + ENTER"
games_escape_text:      .asciz "ESC - BACK TO MAIN MENU"
apps_subtitle_text:     .asciz "APPS"
apps_help_text:         .asciz "1-3 OR ARROWS + ENTER"
apps_escape_text:       .asciz "ESC - BACK   C64 NEEDS REBOOT"
menu_pong_name:         .asciz "PONG"
menu_tictactoe_name:    .asciz "TIC TAC TOE"
menu_snake_name:        .asciz "SNAKE"
menu_eggs_name:         .asciz "RUSSIAN EGGS"
menu_muncher_name:      .asciz "PACMAN"
menu_crater_name:       .asciz "MOON PATROL"
menu_kdpaint_name:      .asciz "KD PAINT"
menu_c64_name:          .asciz "C64 EMULATOR"
menu_picview_name:      .asciz "PICTURE VIEW"
menu_choice_1_cga_text: .asciz "1 - CGA"
menu_choice_1_vga_text: .asciz "1 - VGA"
menu_choice_2_vga_text: .asciz "2 - VGA"
menu_choice_3_cga_text: .asciz "3 - CGA"
menu_choice_3_vga_text: .asciz "3 - VGA"
menu_choice_4_vga_text: .asciz "4 - VGA"
menu_choice_5_cga_text: .asciz "5 - CGA"
menu_choice_6_vga_text: .asciz "6 - VGA"
menu_choice_7_cga_text: .asciz "7 - CGA"
menu_choice_8_vga_text: .asciz "8 - VGA"
menu_choice_9_vga_text: .asciz "9 - VGA"
menu_choice_a_cga_text: .asciz "A - CGA"
menu_choice_b_vga_text: .asciz "B - VGA"
games_hotkeys:          .byte SCAN_1, SCAN_1 + 1, SCAN_1 + 2, SCAN_1 + 3, SCAN_1 + 4, SCAN_1 + 5, SCAN_1 + 6, SCAN_1 + 7
                        .byte 0, SCAN_9, SCAN_A, SCAN_B
games_cga:              .byte 1, 0, 1, 0, 1, 0, 1, 0, 0, 0, 1, 0
apps_hotkeys:           .byte 0, SCAN_1, 0, SCAN_1 + 1, 0, SCAN_1 + 2
apps_cga:               .byte 0, 0, 0, 0, 0, 0

.p2align 1
section_row:            .word 0
menu_row:               .word 0
menu_column:            .word 0
menu_current:           .word games_menu
section_names:          .word section_games_name, section_apps_name
section_menus:          .word games_menu, apps_menu
games_menu:             .word 6, games_subtitle_text, games_help_text, games_escape_text
                        .word games_names, games_labels, games_hotkeys, games_cga, games_programs
apps_menu:              .word 3, apps_subtitle_text, apps_help_text, apps_escape_text
                        .word apps_names, apps_labels, apps_hotkeys, apps_cga, apps_programs
games_names:            .word menu_pong_name, menu_tictactoe_name, menu_snake_name, menu_eggs_name, menu_muncher_name, menu_crater_name
games_labels:           .word menu_choice_1_cga_text, menu_choice_2_vga_text, menu_choice_3_cga_text, menu_choice_4_vga_text
                        .word menu_choice_5_cga_text, menu_choice_6_vga_text, menu_choice_7_cga_text, menu_choice_8_vga_text
                        .word 0, menu_choice_9_vga_text, menu_choice_a_cga_text, menu_choice_b_vga_text
games_programs:         .word pong_game, pong_game, tictactoe_game, tictactoe_game
                        .word snake_game, snake_game, eggs_game, eggs_game
                        .word muncher_game, muncher_game, crater_game, crater_game
apps_names:             .word menu_kdpaint_name, menu_c64_name, menu_picview_name
apps_labels:            .word 0, menu_choice_1_vga_text, 0, menu_choice_2_vga_text, 0, menu_choice_3_vga_text
apps_programs:          .word kdpaint_game, kdpaint_game, launch_c64, launch_c64, picview_game, picview_game

.include "pong.s"
.include "tictactoe.s"
.include "snake.s"
.include "eggs.s"
.include "muncher.s"
.include "crater.s"
.include "kdpaint/kdpaint.s"
.include "picview/picview.s"
.include "picview/music.s"

program_end:
