.equ GAME_SECTORS, 19
.equ GAME_SEGMENT, 4096
.equ C64_KERNEL_SECTORS, 43
.equ C64_KERNEL_STAGING_SEGMENT, 16384
.equ C64_DISK_SECTORS, 27
.equ C64_DISK_SEGMENT, 12288
.equ BOOT_DRIVE_ADDRESS, 1280
.equ SECTORS_PER_TRACK, 0
.code16
.text
.equ LOADED_SEGMENT, 0x07E0
.equ SECTOR_PARAGRAPHS, 0x20

.globl cd_boot
cd_boot:
    cli
    xorw %ax, %ax
    movw %ax, %ds
    movw %ax, %ss
    movw $0x7C00, %sp
    sti
    cld
    movb %dl, BOOT_DRIVE_ADDRESS
    movw $(LOADED_SEGMENT + (GAME_SECTORS + C64_KERNEL_SECTORS) * SECTOR_PARAGRAPHS), %ax
    movw $C64_DISK_SEGMENT, %bx
    movw $C64_DISK_SECTORS, %cx
    call copy_sectors
    movw $(LOADED_SEGMENT + GAME_SECTORS * SECTOR_PARAGRAPHS), %ax
    movw $C64_KERNEL_STAGING_SEGMENT, %bx
    movw $C64_KERNEL_SECTORS, %cx
    call copy_sectors
    movw $LOADED_SEGMENT, %ax
    movw $GAME_SEGMENT, %bx
    movw $GAME_SECTORS, %cx
    call copy_sectors
    ljmp $GAME_SEGMENT, $0

copy_sectors:
    jcxz sectors_copied
copy_next_sector:
    movw %ax, %ds
    movw %bx, %es
    xorw %si, %si
    xorw %di, %di
    pushw %cx
    movw $256, %cx
    rep movsw
    popw %cx
    addw $SECTOR_PARAGRAPHS, %ax
    addw $SECTOR_PARAGRAPHS, %bx
    loop copy_next_sector
sectors_copied:
    ret

.org 510
.word 0xAA55
