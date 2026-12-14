.equ STAGE1_SECTORS, 8
.equ BOOT_ALL_LOADED_ADDRESS, 1282
.equ GAME_SECTORS, 78
.equ GAME_SEGMENT, 4096
.equ C64_KERNEL_SECTORS, 56
.equ C64_KERNEL_STAGING_SEGMENT, 28672
.equ C64_DISK_SECTORS, 317
.equ C64_DISK_SEGMENT, 12288
.equ BOOT_DRIVE_ADDRESS, 1280
.equ BOOT_SECTORS_PER_TRACK_ADDRESS, 1281
.equ SECTORS_PER_TRACK, 9
.code16
.text
.equ TELETYPE, 0x0E
.equ TEXT_COLOR, 0x07
.equ DISK_READ, 0x02
.equ DISK_RESET, 0x00
.equ SECTOR_PARAGRAPHS_SHIFT, 5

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
    movb $0, BOOT_ALL_LOADED_ADDRESS
    movw $0x7C00 + welcome_text - boot, %si
print_welcome:
    lodsb
    testb %al, %al
    jz welcome_printed
    movb $TELETYPE, %ah
    movw $TEXT_COLOR, %bx
    int $0x10
    jmp print_welcome
welcome_printed:
    movw $GAME_SEGMENT, %ax
    movw %ax, %es
    movw $1, %si
read_track_part:
    cmpw $STAGE1_SECTORS + 1, %si
    jae stage_loaded
    movw %si, %ax
    xorw %dx, %dx
    movw $SECTORS_PER_TRACK, %cx
    divw %cx
    movw $SECTORS_PER_TRACK, %di
    subw %dx, %di
    movw $STAGE1_SECTORS + 1, %bx
    subw %si, %bx
    cmpw %bx, %di
    jbe count_known
    movw %bx, %di
count_known:
    movb %dl, %cl
    incb %cl
    movb %al, %dh
    andb $1, %dh
    shrw $1, %ax
    movb %al, %ch
    xorw %bx, %bx
    movb BOOT_DRIVE_ADDRESS, %dl
    movw %di, %ax
    movb $DISK_READ, %ah
    pushw %cx
    pushw %dx
    int $0x13
    popw %dx
    popw %cx
    jnc track_part_read
    xorb %ah, %ah
    int $0x13
    jmp read_track_part
track_part_read:
    addw %di, %si
    shlw $SECTOR_PARAGRAPHS_SHIFT, %di
    movw %es, %ax
    addw %di, %ax
    movw %ax, %es
    jmp read_track_part
stage_loaded:
    movb BOOT_DRIVE_ADDRESS, %dl
    ljmp $GAME_SEGMENT, $0

welcome_text: .asciz "Hello, welcome to our BARE-METAL-FLOPPY\r\n"

.org 510
.word 0xAA55
