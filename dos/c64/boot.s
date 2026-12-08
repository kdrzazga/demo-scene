.code16
.text
.globl boot
boot:
    cli
    xorw %ax, %ax
    movw %ax, %ds
    movw %ax, %ss
    movw $0x7C00, %sp
    sti
    cld
    movb %dl, 0x0500
    movw $KERNEL_SEGMENT, %ax
    movw %ax, %es
    xorw %bx, %bx
    movw $1, %si
read_sector:
    movw %si, %ax
    xorw %dx, %dx
    movw $SECTORS_PER_TRACK, %cx
    divw %cx
    movb %dl, %cl
    incb %cl
    movb %al, %dh
    andb $1, %dh
    shrw $1, %ax
    movb %al, %ch
    movb 0x0500, %dl
    movw $0x0201, %ax
    int $0x13
    jnc sector_loaded
    xorb %ah, %ah
    movb 0x0500, %dl
    int $0x13
    jmp read_sector
sector_loaded:
    addw $512, %bx
    incw %si
    cmpw $(KERNEL_SECTORS + 1), %si
    jb read_sector
    movb 0x0500, %dl
    ljmp $KERNEL_SEGMENT, $0
.org 510
.word 0xAA55
