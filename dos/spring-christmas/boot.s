.code16
.text

.equ LOAD_ADDRESS, 0x7C00
.equ SQUARE_SIDE, 12
.equ INTERIOR_SIDE, SQUARE_SIDE - 2
.equ BORDER_CHARACTER, 0x2B

.globl start
start:
    xorw %bx, %bx
    movw %bx, %ds
    movw $0x0003, %ax
    int $0x10
    cld
    movw $text - start + LOAD_ADDRESS, %si
    xorw %dx, %dx

row_loop:
    movb $0x02, %ah
    int $0x10
column_loop:
    movb $BORDER_CHARACTER, %al
    movb %dh, %ah
    decb %ah
    cmpb $INTERIOR_SIDE, %ah
    jae put_character
    movb %dl, %ah
    decb %ah
    cmpb $INTERIOR_SIDE, %ah
    jae put_character
    lodsb
    cmpw $text_end - start + LOAD_ADDRESS, %si
    jne put_character
    movw $text - start + LOAD_ADDRESS, %si
put_character:
    movb $0x0E, %ah
    int $0x10
    incb %dl
    cmpb $SQUARE_SIDE, %dl
    jb column_loop
    xorb %dl, %dl
    incb %dh
    cmpb $SQUARE_SIDE, %dh
    jb row_loop
    jmp .

text:
    .ascii "christmas"
text_end:

.org 510
.word 0xAA55
