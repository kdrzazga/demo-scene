.equ TUNNEL_SLOTS, 16
.equ TUNNEL_MINIMUM_FRAMES, 140
.equ TUNNEL_SPAWN_MASK, 7
.equ TUNNEL_GROWTH_SHIFT, 4
.equ TUNNEL_THICKNESS_SHIFT, 6
.equ TUNNEL_HEIGHT_NUMERATOR, 5
.equ TUNNEL_HEIGHT_SHIFT, 3
.equ TUNNEL_CENTER_X, SCREEN_WIDTH / 2
.equ TUNNEL_CENTER_Y, SCREEN_HEIGHT / 2
.equ TUNNEL_CGA_CYAN_MAGENTA_WHITE, 1
.equ TUNNEL_CGA_INTENSE_BACKGROUND, 0x10
.equ WELCOME_TICKS, 36

welcome_hold:
    pusha
    pushw %es
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    movw %es:BIOS_TICK_COUNT, %bx
welcome_wait:
    call loader_poll
    sti
    hlt
    movw %es:BIOS_TICK_COUNT, %ax
    subw %bx, %ax
    cmpw $WELCOME_TICKS, %ax
    jb welcome_wait
    popw %es
    popa
    ret

tunnel_show:
    pusha
    movb $0x0B, %ah
    movw $CGA_PALETTE_SELECT | TUNNEL_CGA_CYAN_MAGENTA_WHITE, %bx
    int $0x10
    movb $0x0B, %ah
    movw $CGA_BACKGROUND_SELECT | TUNNEL_CGA_INTENSE_BACKGROUND | BLACK, %bx
    int $0x10
    movw $0, tunnel_frame_number
    movw $tunnel_half_widths, %di
    movw $TUNNEL_SLOTS, %cx
    pushw %es
    pushw %ds
    popw %es
    xorw %ax, %ax
    rep stosw
    popw %es
    call flush_key_presses
tunnel_frame:
    call clear_back_buffer
    call tunnel_still_spawning
    jnc tunnel_spawned
    testw $TUNNEL_SPAWN_MASK, tunnel_frame_number
    jnz tunnel_spawned
    xorw %bx, %bx
tunnel_find_slot:
    cmpw $0, tunnel_half_widths(%bx)
    je tunnel_slot_found
    addw $2, %bx
    cmpw $TUNNEL_SLOTS * 2, %bx
    jb tunnel_find_slot
    jmp tunnel_spawned
tunnel_slot_found:
    movw $1, tunnel_half_widths(%bx)
tunnel_spawned:
    xorw %bp, %bp
    xorw %bx, %bx
tunnel_slot:
    movw tunnel_half_widths(%bx), %ax
    testw %ax, %ax
    jz tunnel_slot_done
    movw %ax, %dx
    shrw $TUNNEL_GROWTH_SHIFT, %dx
    incw %dx
    addw %dx, %ax
    cmpw $TUNNEL_CENTER_X, %ax
    jbe tunnel_visible
    xorw %ax, %ax
    movw %ax, tunnel_half_widths(%bx)
    jmp tunnel_slot_done
tunnel_visible:
    movw %ax, tunnel_half_widths(%bx)
    call tunnel_draw_rectangle
    incw %bp
tunnel_slot_done:
    addw $2, %bx
    cmpw $TUNNEL_SLOTS * 2, %bx
    jb tunnel_slot
    call present_frame_without_clock
    call loader_poll
    incw tunnel_frame_number
    call tunnel_still_spawning
    jc tunnel_frame
    testw %bp, %bp
    jnz tunnel_frame
    call flush_key_presses
    popa
    ret

tunnel_still_spawning:
    cmpw $TUNNEL_MINIMUM_FRAMES, tunnel_frame_number
    jb tunnel_spawning
    call loader_intro_ready
    jb tunnel_spawning
    clc
    ret
tunnel_spawning:
    stc
    ret

tunnel_draw_rectangle:
    pusha
    movw %ax, %si
    movw $TUNNEL_HEIGHT_NUMERATOR, %cx
    mulw %cx
    shrw $TUNNEL_HEIGHT_SHIFT, %ax
    jnz tunnel_height_known
    incw %ax
tunnel_height_known:
    movw %ax, %di
    movw %si, %bp
    shrw $TUNNEL_THICKNESS_SHIFT, %bp
    incw %bp
    movb $WHITE, draw_color
    movw $TUNNEL_CENTER_X, %ax
    subw %si, %ax
    movw $TUNNEL_CENTER_Y, %bx
    subw %di, %bx
    movw %si, %cx
    shlw $1, %cx
    movw %bp, %dx
    call fill_rect
    movw $TUNNEL_CENTER_Y, %bx
    addw %di, %bx
    subw %bp, %bx
    call fill_rect
    movw $TUNNEL_CENTER_Y, %bx
    subw %di, %bx
    movw %bp, %cx
    movw %di, %dx
    shlw $1, %dx
    call fill_rect
    movw $TUNNEL_CENTER_X, %ax
    addw %si, %ax
    subw %bp, %ax
    call fill_rect
    popa
    ret

.p2align 1
tunnel_frame_number:        .word 0
tunnel_half_widths:         .space TUNNEL_SLOTS * 2
