.equ STAGE1_SECTORS, 8
.equ BOOT_ALL_LOADED_ADDRESS, 1282
.equ GAME_SECTORS, 78
.equ GAME_SEGMENT, 4096
.equ C64_KERNEL_SECTORS, 52
.equ C64_KERNEL_STAGING_SEGMENT, 28672
.equ C64_DISK_SECTORS, 309
.equ C64_DISK_SEGMENT, 12288
.equ BOOT_DRIVE_ADDRESS, 1280
.equ BOOT_SECTORS_PER_TRACK_ADDRESS, 1281
.equ SECTORS_PER_TRACK, 0
.equ BOOT_IMAGE_BLOCK, 203
.equ IMAGE_BLOCKS, 110
.code16
.text
.equ LOADED_SEGMENT, 0x07E0
.equ SECTOR_PARAGRAPHS, 0x20
.equ SECTOR_WORDS, 256
.equ LAST_WORD_IN_SECTOR, 510
.equ BIOS_LOADED_END_SEGMENT, 0x0840
.equ BLOCKS_PER_READ, 16
.equ BLOCK_PARAGRAPHS_SHIFT, 7
.equ EXTENDED_READ, 0x42
.equ READ_PACKET_SIZE, 16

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
    movb $0, BOOT_SECTORS_PER_TRACK_ADDRESS
    movb $1, BOOT_ALL_LOADED_ADDRESS
    call read_image_blocks
    movw $(LOADED_SEGMENT + (GAME_SECTORS + C64_KERNEL_SECTORS + C64_DISK_SECTORS - 1) * SECTOR_PARAGRAPHS), %ax
    movw $(C64_DISK_SEGMENT + (C64_DISK_SECTORS - 1) * SECTOR_PARAGRAPHS), %bx
    movw $C64_DISK_SECTORS, %cx
    call copy_sectors_from_end
    movw $(LOADED_SEGMENT + GAME_SECTORS * SECTOR_PARAGRAPHS), %ax
    movw $C64_KERNEL_STAGING_SEGMENT, %bx
    movw $C64_KERNEL_SECTORS, %cx
    call copy_sectors
    movw $LOADED_SEGMENT, %ax
    movw $GAME_SEGMENT, %bx
    movw $GAME_SECTORS, %cx
    call copy_sectors
    ljmp $GAME_SEGMENT, $0

read_image_blocks:
    movw $(IMAGE_BLOCKS - 1), %cx
    movw $BIOS_LOADED_END_SEGMENT, %bx
    movw $(BOOT_IMAGE_BLOCK + 1), %di
read_next_blocks:
    jcxz image_blocks_read
    movw %cx, %ax
    cmpw $BLOCKS_PER_READ, %ax
    jbe read_size_known
    movw $BLOCKS_PER_READ, %ax
read_size_known:
    pushw $0
    pushw $0
    pushw $0
    pushw %di
    pushw %bx
    pushw $0
    pushw %ax
    pushw $READ_PACKET_SIZE
    movw %sp, %si
    pushw %ax
    pushw %cx
    movb BOOT_DRIVE_ADDRESS, %dl
    movb $EXTENDED_READ, %ah
    int $0x13
    popw %cx
    popw %ax
    sbbw %dx, %dx
    addw $READ_PACKET_SIZE, %sp
    testw %dx, %dx
    jnz read_next_blocks
    subw %ax, %cx
    addw %ax, %di
    shlw $BLOCK_PARAGRAPHS_SHIFT, %ax
    addw %ax, %bx
    jmp read_next_blocks
image_blocks_read:
    ret

copy_sectors:
    jcxz sectors_copied
copy_next_sector:
    movw %ax, %ds
    movw %bx, %es
    xorw %si, %si
    xorw %di, %di
    pushw %cx
    movw $SECTOR_WORDS, %cx
    rep movsw
    popw %cx
    addw $SECTOR_PARAGRAPHS, %ax
    addw $SECTOR_PARAGRAPHS, %bx
    loop copy_next_sector
sectors_copied:
    ret

copy_sectors_from_end:
    jcxz sectors_copied_from_end
    std
copy_previous_sector:
    movw %ax, %ds
    movw %bx, %es
    movw $LAST_WORD_IN_SECTOR, %si
    movw %si, %di
    pushw %cx
    movw $SECTOR_WORDS, %cx
    rep movsw
    popw %cx
    subw $SECTOR_PARAGRAPHS, %ax
    subw $SECTOR_PARAGRAPHS, %bx
    loop copy_previous_sector
    cld
sectors_copied_from_end:
    ret

.org 510
.word 0xAA55
