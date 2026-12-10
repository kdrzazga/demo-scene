.equ KDP_MOUSE_ENABLE, 0xC200
.equ KDP_MOUSE_INITIALIZE, 0xC205
.equ KDP_MOUSE_SET_HANDLER, 0xC207
.equ KDP_MOUSE_PACKET_BYTES, 3
.equ KDP_MOUSE_ON, 1
.equ KDP_MOUSE_OFF, 0
.equ KDP_PACKET_BUTTON_BITS, 0x03
.equ KDP_PACKET_X_SIGN, 0x10
.equ KDP_PACKET_Y_SIGN, 0x20
.equ KDP_PACKET_OVERFLOW_BITS, 0xC0
.equ KDP_NEGATIVE_HIGH_BYTE, 0xFF
.equ KDP_PACKET_STATUS, 12
.equ KDP_PACKET_X, 10
.equ KDP_PACKET_Y, 8

kdp_mouse_start:
    pusha
    pushw %es
    movb $0, kdp_mouse_ready
    cli
    movw $0, kdp_mouse_delta_x
    movw $0, kdp_mouse_delta_y
    movb $0, kdp_mouse_buttons
    sti
    movw $KDP_MOUSE_INITIALIZE, %ax
    movb $KDP_MOUSE_PACKET_BYTES, %bh
    int $0x15
    jc kdp_mouse_unavailable
    pushw %cs
    popw %es
    movw $kdp_mouse_packet, %bx
    movw $KDP_MOUSE_SET_HANDLER, %ax
    int $0x15
    jc kdp_mouse_unavailable
    movw $KDP_MOUSE_ENABLE, %ax
    movb $KDP_MOUSE_ON, %bh
    int $0x15
    jc kdp_mouse_unavailable
    movb $1, kdp_mouse_ready
kdp_mouse_unavailable:
    popw %es
    popa
    ret

kdp_mouse_stop:
    cmpb $0, kdp_mouse_ready
    je kdp_mouse_stopped
    pusha
    pushw %es
    movw $KDP_MOUSE_ENABLE, %ax
    movb $KDP_MOUSE_OFF, %bh
    int $0x15
    xorw %bx, %bx
    movw %bx, %es
    movw $KDP_MOUSE_SET_HANDLER, %ax
    int $0x15
    movb $0, kdp_mouse_ready
    popw %es
    popa
kdp_mouse_stopped:
    ret

kdp_mouse_packet:
    pushw %bp
    movw %sp, %bp
    pushw %ax
    pushw %bx
    movw KDP_PACKET_STATUS(%bp), %bx
    testb $KDP_PACKET_OVERFLOW_BITS, %bl
    jnz kdp_packet_done
    movb %bl, %al
    andb $KDP_PACKET_BUTTON_BITS, %al
    movb %al, %cs:kdp_mouse_buttons
    movb KDP_PACKET_X(%bp), %al
    xorb %ah, %ah
    testb $KDP_PACKET_X_SIGN, %bl
    jz kdp_packet_x_known
    movb $KDP_NEGATIVE_HIGH_BYTE, %ah
kdp_packet_x_known:
    addw %ax, %cs:kdp_mouse_delta_x
    movb KDP_PACKET_Y(%bp), %al
    xorb %ah, %ah
    testb $KDP_PACKET_Y_SIGN, %bl
    jz kdp_packet_y_known
    movb $KDP_NEGATIVE_HIGH_BYTE, %ah
kdp_packet_y_known:
    subw %ax, %cs:kdp_mouse_delta_y
kdp_packet_done:
    popw %bx
    popw %ax
    popw %bp
    lret

kdp_mouse_ready:            .byte 0
kdp_mouse_buttons:          .byte 0
.p2align 1
kdp_mouse_delta_x:          .word 0
kdp_mouse_delta_y:          .word 0
