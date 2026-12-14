.equ PV_DAC_INDEX_PORT, 0x3C8
.equ PV_DAC_DATA_PORT, 0x3C9
.equ PV_PALETTE_BYTES, 768
.equ PV_SECTOR_BYTES, 512
.equ PV_SECTOR_WORDS, 256
.equ PV_BLOCK_BYTES, 2048
.equ PV_SECTORS_PER_BLOCK_SHIFT, 2
.equ PV_SECTOR_IN_BLOCK_MASK, 3
.equ PV_SECTOR_IN_BLOCK_SHIFT, 9
.equ PV_SHOW_TICKS, 27
.equ PV_SCREEN_DWORDS, 16000
.equ PV_MESSAGE_TICKS, 55
.equ PV_MESSAGE_Y, 96
.equ PV_RETRIES, 3
.equ PV_DISK_READ, 0x02
.equ PV_DISK_RESET, 0x00
.equ PV_EXTENDED_READ, 0x42
.equ PV_HEAD_MASK, 1
.equ PV_HEAD_SHIFT, 1
.equ PV_NO_CACHED_BLOCK, 0xFFFF
.equ PV_CATALOG_MAGIC_LOW, 0x4950
.equ PV_CATALOG_MAGIC_HIGH, 0x5343
.equ PV_CATALOG_COUNT, 4
.equ PV_CATALOG_ENTRIES, 6

picview_game:
    pushw %es
    call music_start
    movw $PV_NO_CACHED_BLOCK, pv_cached_block
    movw $PICTURE_CATALOG_LBA, %ax
    call pv_read_sector
    movw $pv_disk_error_text, %bx
    jc pv_show_message
    movw $pv_no_pictures_text, %bx
    cmpw $PV_CATALOG_MAGIC_LOW, (%si)
    jne pv_show_message
    cmpw $PV_CATALOG_MAGIC_HIGH, 2(%si)
    jne pv_show_message
    movw PV_CATALOG_COUNT(%si), %cx
    jcxz pv_show_message
    leaw PV_CATALOG_ENTRIES(%si), %si
    movw $pv_catalog, %di
    pushw %ds
    popw %es
    pushw %cx
    rep movsw
    popw %cx
    movw %cx, pv_picture_count
    movw $0, pv_picture_index
pv_next_picture:
    movw pv_picture_index, %bx
    cmpw pv_picture_count, %bx
    jae pv_finished
    shlw $1, %bx
    movw pv_catalog(%bx), %ax
    call pv_show_picture
    call flush_key_presses
    call music_resume
    call pv_wait_for_key
    call music_pause
    cmpb $SCAN_ESC, %al
    je pv_finished
    incw pv_picture_index
    jmp pv_next_picture

pv_show_message:
    pushw %bx
    call clear_back_buffer
    popw %si
    movw $PV_MESSAGE_Y, %bx
    movb $YELLOW, %cl
    movw $1, %dx
    call print_centered
    call present_frame
    call flush_key_presses
    movw $PV_MESSAGE_TICKS, pv_wait_ticks
    call pv_wait_ticks_or_key
pv_finished:
    call music_stop
    popw %es
    ret

pv_show_picture:
    pusha
    movw %ax, pv_picture_lba
    cmpb $0, pv_sectors_per_track
    jne pv_load_from_floppy
    movw $PICTURE_PALETTE_SECTORS, %bp
    xorw %di, %di
pv_load_pixel_sector:
    movw pv_picture_lba, %ax
    addw %bp, %ax
    call pv_read_sector
    jc pv_picture_loaded
    pushw %es
    movw $BACK_SEGMENT, %ax
    movw %ax, %es
    movw $PV_SECTOR_WORDS, %cx
    rep movsw
    popw %es
    incw %bp
    cmpw $PICTURE_PALETTE_SECTORS + PICTURE_PIXEL_SECTORS, %bp
    jb pv_load_pixel_sector
    xorw %bp, %bp
    movw $pv_palette, %di
pv_load_palette_sector:
    movw pv_picture_lba, %ax
    addw %bp, %ax
    call pv_read_sector
    jc pv_picture_loaded
    pushw %es
    pushw %ds
    popw %es
    movw $PV_SECTOR_WORDS, %cx
    rep movsw
    popw %es
    incw %bp
    cmpw $PICTURE_PALETTE_SECTORS, %bp
    jb pv_load_palette_sector
    call pv_present_picture
pv_picture_loaded:
    popa
    ret

pv_load_from_floppy:
    pushw %es
    movw $BACK_SEGMENT, %ax
    movw %ax, %es
    xorw %di, %di
    movw pv_picture_lba, %ax
    addw $PICTURE_PALETTE_SECTORS, %ax
    movw $PICTURE_PIXEL_SECTORS, %cx
    call pv_read_run
    jc pv_floppy_picture_done
    pushw %ds
    popw %es
    movw $pv_palette, %di
    movw pv_picture_lba, %ax
    movw $PICTURE_PALETTE_SECTORS, %cx
    call pv_read_run
    jc pv_floppy_picture_done
    call pv_present_picture
pv_floppy_picture_done:
    popw %es
    popa
    ret

pv_read_run:
    pusha
pv_run_next_part:
    testw %cx, %cx
    jz pv_run_done
    pushw %cx
    xorw %dx, %dx
    movb pv_sectors_per_track, %bl
    xorb %bh, %bh
    divw %bx
    movw %bx, %bp
    subw %dx, %bp
    popw %cx
    cmpw %cx, %bp
    jbe pv_run_part_known
    movw %cx, %bp
pv_run_part_known:
    movw %dx, pv_run_sector_index
    movw %ax, pv_run_track
    movw $PV_RETRIES, pv_run_attempts
pv_run_attempt:
    pushw %es
    pushw %cx
    movw $LOADER_BOUNCE_SEGMENT, %bx
    movw %bx, %es
    xorw %bx, %bx
    movw pv_run_track, %ax
    movb pv_run_sector_index, %cl
    incb %cl
    movb %al, %dh
    andb $PV_HEAD_MASK, %dh
    shrw $PV_HEAD_SHIFT, %ax
    movb %al, %ch
    movb pv_drive, %dl
    movw %bp, %ax
    movb $PV_DISK_READ, %ah
    int $0x13
    popw %cx
    popw %es
    jnc pv_run_part_read
    movb $PV_DISK_RESET, %ah
    movb pv_drive, %dl
    int $0x13
    decw pv_run_attempts
    jnz pv_run_attempt
    popa
    stc
    ret
pv_run_part_read:
    pushw %ds
    pushw %cx
    movw $LOADER_BOUNCE_SEGMENT, %si
    movw %si, %ds
    xorw %si, %si
    movw %bp, %cx
    shlw $8, %cx
    rep movsw
    popw %cx
    popw %ds
    subw %bp, %cx
    movw pv_run_track, %ax
    movb pv_sectors_per_track, %bl
    xorb %bh, %bh
    mulw %bx
    addw pv_run_sector_index, %ax
    addw %bp, %ax
    jmp pv_run_next_part
pv_run_done:
    popa
    clc
    ret

pv_present_picture:
    pusha
    pushw %ds
    pushw %es
    movw $VGA_STATUS_PORT, %dx
pv_wait_retrace_end:
    inb %dx, %al
    testb $VERTICAL_RETRACE_BIT, %al
    jnz pv_wait_retrace_end
pv_wait_retrace_start:
    inb %dx, %al
    testb $VERTICAL_RETRACE_BIT, %al
    jz pv_wait_retrace_start
    movw $pv_palette, %si
    call pv_set_palette
    movw $BACK_SEGMENT, %ax
    movw %ax, %ds
    movw $VGA_SEGMENT, %ax
    movw %ax, %es
    xorw %si, %si
    xorw %di, %di
    movw $PV_SCREEN_DWORDS, %cx
    rep movsl
    popw %es
    popw %ds
    popa
    ret

pv_set_palette:
    pusha
    movw $PV_DAC_INDEX_PORT, %dx
    xorb %al, %al
    outb %al, %dx
    movw $PV_DAC_DATA_PORT, %dx
    movw $PV_PALETTE_BYTES, %cx
    rep outsb
    popa
    ret

pv_wait_for_key:
    movw $PV_SHOW_TICKS, pv_wait_ticks

pv_wait_ticks_or_key:
    pushw %es
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    movw %es:BIOS_TICK_COUNT, %bx
pv_wait_tick:
    sti
    hlt
    call read_key_press
    jnz pv_wait_done
    movw %es:BIOS_TICK_COUNT, %ax
    subw %bx, %ax
    cmpw pv_wait_ticks, %ax
    jb pv_wait_tick
    xorb %al, %al
pv_wait_done:
    popw %es
    ret

pv_read_sector:
    pushw %ax
    pushw %bx
    pushw %cx
    pushw %dx
    pushw %di
    pushw %bp
    pushw %es
    movw %ax, %di
    xorw %ax, %ax
    movw %ax, %es
    movb %es:BOOT_DRIVE_ADDRESS, %al
    movb %al, pv_drive
    movb %es:BOOT_SECTORS_PER_TRACK_ADDRESS, %al
    movb %al, pv_sectors_per_track
    pushw %ds
    popw %es
    testb %al, %al
    jz pv_read_from_cd
    movw $PV_RETRIES, %bp
pv_floppy_attempt:
    movw %di, %ax
    xorw %dx, %dx
    movb pv_sectors_per_track, %cl
    xorb %ch, %ch
    divw %cx
    movb %dl, %cl
    incb %cl
    movb %al, %dh
    andb $PV_HEAD_MASK, %dh
    shrw $PV_HEAD_SHIFT, %ax
    movb %al, %ch
    movb pv_drive, %dl
    movw $pv_sector_buffer, %bx
    movb $PV_DISK_READ, %ah
    movb $1, %al
    int $0x13
    jnc pv_floppy_read
    decw %bp
    stc
    jz pv_sector_read
    movb $PV_DISK_RESET, %ah
    movb pv_drive, %dl
    int $0x13
    jmp pv_floppy_attempt
pv_floppy_read:
    movw $pv_sector_buffer, %si
    clc
    jmp pv_sector_read

pv_read_from_cd:
    movw %di, %ax
    shrw $PV_SECTORS_PER_BLOCK_SHIFT, %ax
    addw $PICTURE_CD_IMAGE_BLOCK, %ax
    cmpw pv_cached_block, %ax
    je pv_block_ready
    movw $PV_NO_CACHED_BLOCK, pv_cached_block
    movw %ax, pv_packet_block
    movw %ds, pv_packet_segment
    movw $PV_RETRIES, %bp
pv_cd_attempt:
    movw $pv_packet, %si
    movb pv_drive, %dl
    movb $PV_EXTENDED_READ, %ah
    int $0x13
    jnc pv_cd_read
    decw %bp
    jnz pv_cd_attempt
    stc
    jmp pv_sector_read
pv_cd_read:
    movw pv_packet_block, %ax
    movw %ax, pv_cached_block
pv_block_ready:
    movw %di, %si
    andw $PV_SECTOR_IN_BLOCK_MASK, %si
    shlw $PV_SECTOR_IN_BLOCK_SHIFT, %si
    addw $pv_block_buffer, %si
    clc
pv_sector_read:
    popw %es
    popw %bp
    popw %di
    popw %dx
    popw %cx
    popw %bx
    popw %ax
    ret

pv_no_pictures_text:    .asciz "NO PICTURES ON THIS DISK"
pv_disk_error_text:     .asciz "PICTURE DISK ERROR"
pv_drive:               .byte 0
pv_sectors_per_track:   .byte 0

.p2align 1
pv_packet:              .byte 16, 0
                        .word 1
                        .word pv_block_buffer
pv_packet_segment:      .word 0
pv_packet_block:        .word 0, 0, 0, 0
pv_cached_block:        .word PV_NO_CACHED_BLOCK
pv_wait_ticks:          .word 0
pv_run_track:           .word 0
pv_run_sector_index:    .word 0
pv_run_attempts:        .word 0
pv_picture_lba:         .word 0
pv_picture_index:       .word 0
pv_picture_count:       .word 0
pv_catalog:             .space PV_SECTOR_BYTES
pv_palette:             .space PV_SECTOR_BYTES * PICTURE_PALETTE_SECTORS
pv_sector_buffer:       .space PV_SECTOR_BYTES
pv_block_buffer:        .space PV_BLOCK_BYTES
