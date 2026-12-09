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
    movw $1, %si
    movw $KERNEL_SEGMENT, %ax
    movw $(KERNEL_SECTORS + 1), %di
    call load_sectors
    movw $DISK_SEGMENT, %ax
    movw $(KERNEL_SECTORS + DISK_SECTORS + 1), %di
    call load_sectors
    movb 0x0500, %dl
    ljmp $KERNEL_SEGMENT, $0

load_sectors:
    movw %ax, %es
    xorw %bx, %bx
    cmpw %di, %si
    jae sectors_loaded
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
    movw %es, %ax
    addw $0x20, %ax
    movw %ax, %es
    incw %si
    cmpw %di, %si
    jb read_sector
sectors_loaded:
    ret

.org 510
.word 0xAA55
