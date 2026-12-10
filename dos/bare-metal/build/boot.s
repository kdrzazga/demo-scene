.equ GAME_SECTORS, 53
.equ GAME_SEGMENT, 4096
.equ C64_KERNEL_SECTORS, 47
.equ C64_KERNEL_STAGING_SEGMENT, 28672
.equ C64_DISK_SECTORS, 308
.equ C64_DISK_SEGMENT, 12288
.equ BOOT_DRIVE_ADDRESS, 1280
.equ BOOT_SECTORS_PER_TRACK_ADDRESS, 1281
.equ SECTORS_PER_TRACK, 9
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
    movb %dl, BOOT_DRIVE_ADDRESS
    movb $SECTORS_PER_TRACK, BOOT_SECTORS_PER_TRACK_ADDRESS
    movw $1, %si
    movw $GAME_SEGMENT, %ax
    movw $(GAME_SECTORS + 1), %di
    call load_sectors
    movw $C64_KERNEL_STAGING_SEGMENT, %ax
    movw $(GAME_SECTORS + C64_KERNEL_SECTORS + 1), %di
    call load_sectors
    movw $C64_DISK_SEGMENT, %ax
    movw $(GAME_SECTORS + C64_KERNEL_SECTORS + C64_DISK_SECTORS + 1), %di
    call load_sectors
    movb BOOT_DRIVE_ADDRESS, %dl
    ljmp $GAME_SEGMENT, $0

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
    movb BOOT_DRIVE_ADDRESS, %dl
    movw $0x0201, %ax
    int $0x13
    jnc sector_loaded
    xorb %ah, %ah
    movb BOOT_DRIVE_ADDRESS, %dl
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
