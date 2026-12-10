.equ LOADER_FIRST_LBA, 1 + STAGE1_SECTORS
.equ LOADER_INTRO_END_LBA, 1 + INTRO_STAGE_SECTORS
.equ LOADER_GAME_END_LBA, 1 + GAME_SECTORS
.equ LOADER_KERNEL_END_LBA, LOADER_GAME_END_LBA + C64_KERNEL_SECTORS
.equ LOADER_END_LBA, LOADER_KERNEL_END_LBA + C64_DISK_SECTORS
.equ LOADER_BOUNCE_SEGMENT, 0x9000
.equ LOADER_BOUNCE_PAGE, 0x09
.equ LOADER_BOUNCE_SECTORS, 36
.equ LOADER_SECTOR_PARAGRAPHS, 0x20
.equ LOADER_SECTOR_WORDS, 256
.equ LOADER_SECTOR_SHIFT, 9
.equ LOADER_HEADS, 2
.equ LOADER_SECTOR_SIZE_CODE, 2
.equ LOADER_GAP_LENGTH_HIGH_DENSITY, 0x1B
.equ LOADER_GAP_LENGTH_DOUBLE_DENSITY, 0x2A
.equ LOADER_HIGH_DENSITY_TRACK, 15
.equ LOADER_DATA_LENGTH, 0xFF
.equ LOADER_LAST_FLOPPY_DRIVE, 1
.equ LOADER_NO_CYLINDER, 0xFF

.equ LOADER_IDLE, 0
.equ LOADER_SPINNING, 1
.equ LOADER_SEEKING, 2
.equ LOADER_READING, 3
.equ LOADER_FINISHED, 4

.equ LOADER_SPIN_UP_TICKS, 9
.equ LOADER_SEEK_TICKS, 18
.equ LOADER_READ_TICKS, 36
.equ LOADER_MOTOR_OFF_TICKS, 36
.equ LOADER_MOTOR_KEEP_RUNNING, 0xFF
.equ LOADER_FDC_RETRIES, 2
.equ LOADER_BIOS_RETRIES, 3
.equ LOADER_PORT_WAIT, 0xFFFF

.equ BIOS_FLOPPY_STATUS, 0x3E
.equ BIOS_FLOPPY_INTERRUPT_BIT, 0x80
.equ BIOS_MOTOR_STATUS, 0x3F
.equ BIOS_MOTOR_COUNTDOWN, 0x40
.equ BIOS_FLOPPY_CYLINDERS, 0x94

.equ FDC_DIGITAL_OUTPUT_PORT, 0x3F2
.equ FDC_MAIN_STATUS_PORT, 0x3F4
.equ FDC_DATA_PORT, 0x3F5
.equ FDC_DIGITAL_OUTPUT_RUNNING, 0x0C
.equ FDC_FIRST_MOTOR_BIT, 0x10
.equ FDC_READY_MASK, 0xC0
.equ FDC_READY_TO_WRITE, 0x80
.equ FDC_READY_TO_READ, 0xC0
.equ FDC_SEEK, 0x0F
.equ FDC_SENSE_INTERRUPT, 0x08
.equ FDC_READ_BOTH_HEADS, 0xE6
.equ FDC_RESULT_BYTES, 7
.equ FDC_FAILURE_MASK, 0xC0
.equ FDC_HEAD_SHIFT, 2

.equ DMA_MASK_PORT, 0x0A
.equ DMA_MODE_PORT, 0x0B
.equ DMA_FLIP_FLOP_PORT, 0x0C
.equ DMA_FLOPPY_ADDRESS_PORT, 0x04
.equ DMA_FLOPPY_COUNT_PORT, 0x05
.equ DMA_FLOPPY_PAGE_PORT, 0x81
.equ DMA_MASK_FLOPPY, 0x06
.equ DMA_UNMASK_FLOPPY, 0x02
.equ DMA_FLOPPY_TO_MEMORY, 0x46

.equ BIOS_DISK_RESET, 0x00
.equ BIOS_DISK_READ, 0x02
.equ BIOS_EMULATION_STATUS, 0x4B01
.equ BIOS_TELETYPE, 0x0E
.equ EMULATION_PACKET_SIZE, 0x13
.equ EMULATION_PACKET_DRIVE, 2

loader_start:
    pusha
    pushw %es
    xorw %ax, %ax
    movw %ax, %es
    movb $LOADER_FINISHED, loader_state
    movw $LOADER_END_LBA, loader_next_lba
    cmpb $0, %es:BOOT_ALL_LOADED_ADDRESS
    jne loader_started
    movb %es:BOOT_DRIVE_ADDRESS, %al
    movb %al, loader_drive
    movb %es:BOOT_SECTORS_PER_TRACK_ADDRESS, %al
    movb %al, loader_sectors_per_track
    testb %al, %al
    jz loader_started
    movw $LOADER_FIRST_LBA, loader_next_lba
    movb $LOADER_IDLE, loader_state
    movb $LOADER_NO_CYLINDER, loader_current_cylinder
    movb $0, loader_failures
    movb $0, loader_uses_bios
    cmpb $LOADER_LAST_FLOPPY_DRIVE, loader_drive
    ja loader_choose_bios
    call loader_is_emulated_floppy
    jc loader_choose_bios
    call loader_motor_on
    jmp loader_started
loader_choose_bios:
    movb $1, loader_uses_bios
loader_started:
    popw %es
    popa
    ret

loader_is_emulated_floppy:
    pusha
    movb $EMULATION_PACKET_SIZE, loader_emulation_packet
    movb $LOADER_NO_CYLINDER, loader_emulation_packet + EMULATION_PACKET_DRIVE
    movw $BIOS_EMULATION_STATUS, %ax
    movb loader_drive, %dl
    movw $loader_emulation_packet, %si
    int $0x13
    jc loader_not_emulated
    movb loader_emulation_packet + EMULATION_PACKET_DRIVE, %al
    cmpb loader_drive, %al
    jne loader_not_emulated
    popa
    stc
    ret
loader_not_emulated:
    popa
    clc
    ret

loader_motor_on:
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    movb $FDC_FIRST_MOTOR_BIT, %al
    movb loader_drive, %cl
    shlb %cl, %al
    movb $1, %ah
    shlb %cl, %ah
    testb %ah, %es:BIOS_MOTOR_STATUS
    jnz loader_motor_running
    movb $LOADER_SPINNING, loader_state
    call loader_remember_time
loader_motor_running:
    orb %ah, %es:BIOS_MOTOR_STATUS
    movb $LOADER_MOTOR_KEEP_RUNNING, %es:BIOS_MOTOR_COUNTDOWN
    orb $FDC_DIGITAL_OUTPUT_RUNNING, %al
    orb loader_drive, %al
    movw $FDC_DIGITAL_OUTPUT_PORT, %dx
    outb %al, %dx
    ret

loader_poll:
    cmpb $LOADER_FINISHED, loader_state
    jne loader_poll_busy
    ret
loader_poll_busy:
    pusha
    pushw %es
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    movb $LOADER_MOTOR_KEEP_RUNNING, %es:BIOS_MOTOR_COUNTDOWN
    cmpb $0, loader_uses_bios
    jne loader_poll_bios
    movb loader_state, %al
    cmpb $LOADER_IDLE, %al
    je loader_poll_idle
    cmpb $LOADER_SPINNING, %al
    je loader_poll_spinning
    cmpb $LOADER_SEEKING, %al
    je loader_poll_seeking
    call loader_poll_reading
    jmp loader_polled
loader_poll_idle:
    call loader_begin_chunk
    jmp loader_polled
loader_poll_spinning:
    call loader_elapsed_ticks
    cmpw $LOADER_SPIN_UP_TICKS, %ax
    jb loader_polled
    movb $LOADER_IDLE, loader_state
    jmp loader_polled
loader_poll_seeking:
    call loader_poll_seek
    jmp loader_polled
loader_poll_bios:
    call loader_bios_chunk
loader_polled:
    popw %es
    popa
    ret

loader_remember_time:
    pushw %es
    pushw %ax
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    movw %es:BIOS_TICK_COUNT, %ax
    movw %ax, loader_command_time
    popw %ax
    popw %es
    ret

loader_elapsed_ticks:
    pushw %es
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    movw %es:BIOS_TICK_COUNT, %ax
    subw loader_command_time, %ax
    popw %es
    ret

loader_take_interrupt:
    pushw %es
    pushw %ax
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    testb $BIOS_FLOPPY_INTERRUPT_BIT, %es:BIOS_FLOPPY_STATUS
    jz loader_no_interrupt
    andb $~BIOS_FLOPPY_INTERRUPT_BIT, %es:BIOS_FLOPPY_STATUS
    popw %ax
    popw %es
    stc
    ret
loader_no_interrupt:
    popw %ax
    popw %es
    clc
    ret

loader_forget_interrupt:
    pushw %es
    pushw %ax
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    andb $~BIOS_FLOPPY_INTERRUPT_BIT, %es:BIOS_FLOPPY_STATUS
    popw %ax
    popw %es
    ret

loader_locate_next:
    movw loader_next_lba, %ax
    xorw %dx, %dx
    movb loader_sectors_per_track, %cl
    xorb %ch, %ch
    shlw $1, %cx
    divw %cx
    movb %al, loader_cylinder
    movw %dx, %ax
    movb loader_sectors_per_track, %cl
    divb %cl
    movb %al, loader_head
    incb %ah
    movb %ah, loader_sector
    ret

loader_begin_chunk:
    call loader_locate_next
    movb loader_cylinder, %al
    cmpb loader_current_cylinder, %al
    je loader_start_read
    call loader_forget_interrupt
    movb $FDC_SEEK, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb loader_drive, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb loader_cylinder, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb $LOADER_SEEKING, loader_state
    call loader_remember_time
    ret

loader_poll_seek:
    call loader_take_interrupt
    jc loader_seek_finished
    call loader_elapsed_ticks
    cmpw $LOADER_SEEK_TICKS, %ax
    jae loader_fdc_failed
    ret
loader_seek_finished:
    movb $FDC_SENSE_INTERRUPT, %al
    call loader_fdc_write
    jc loader_fdc_failed
    call loader_fdc_read
    jc loader_fdc_failed
    movb %al, %ah
    call loader_fdc_read
    jc loader_fdc_failed
    testb $FDC_FAILURE_MASK, %ah
    jnz loader_fdc_failed
    cmpb loader_cylinder, %al
    jne loader_fdc_failed
    movb %al, loader_current_cylinder
    movb loader_drive, %bl
    xorb %bh, %bh
    movb %al, %es:BIOS_FLOPPY_CYLINDERS(%bx)

loader_start_read:
    movb loader_sectors_per_track, %al
    xorb %ah, %ah
    cmpb $0, loader_head
    jne loader_one_head_left
    shlw $1, %ax
loader_one_head_left:
    movb loader_sector, %cl
    xorb %ch, %ch
    decw %cx
    subw %cx, %ax
    movw $LOADER_END_LBA, %cx
    subw loader_next_lba, %cx
    cmpw %cx, %ax
    jbe loader_chunk_fits_disk
    movw %cx, %ax
loader_chunk_fits_disk:
    cmpw $LOADER_BOUNCE_SECTORS, %ax
    jbe loader_chunk_known
    movw $LOADER_BOUNCE_SECTORS, %ax
loader_chunk_known:
    movw %ax, loader_chunk_sectors
    shlw $LOADER_SECTOR_SHIFT, %ax
    decw %ax
    movw %ax, %cx
    movb $DMA_MASK_FLOPPY, %al
    outb %al, $DMA_MASK_PORT
    outb %al, $DMA_FLIP_FLOP_PORT
    movb $DMA_FLOPPY_TO_MEMORY, %al
    outb %al, $DMA_MODE_PORT
    xorb %al, %al
    outb %al, $DMA_FLOPPY_ADDRESS_PORT
    outb %al, $DMA_FLOPPY_ADDRESS_PORT
    movb $LOADER_BOUNCE_PAGE, %al
    outb %al, $DMA_FLOPPY_PAGE_PORT
    outb %al, $DMA_FLIP_FLOP_PORT
    movb %cl, %al
    outb %al, $DMA_FLOPPY_COUNT_PORT
    movb %ch, %al
    outb %al, $DMA_FLOPPY_COUNT_PORT
    movb $DMA_UNMASK_FLOPPY, %al
    outb %al, $DMA_MASK_PORT
    call loader_forget_interrupt
    movb $FDC_READ_BOTH_HEADS, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb loader_head, %al
    shlb $FDC_HEAD_SHIFT, %al
    orb loader_drive, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb loader_cylinder, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb loader_head, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb loader_sector, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb $LOADER_SECTOR_SIZE_CODE, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb loader_sectors_per_track, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb $LOADER_GAP_LENGTH_HIGH_DENSITY, %al
    cmpb $LOADER_HIGH_DENSITY_TRACK, loader_sectors_per_track
    jae loader_gap_known
    movb $LOADER_GAP_LENGTH_DOUBLE_DENSITY, %al
loader_gap_known:
    call loader_fdc_write
    jc loader_fdc_failed
    movb $LOADER_DATA_LENGTH, %al
    call loader_fdc_write
    jc loader_fdc_failed
    movb $LOADER_READING, loader_state
    call loader_remember_time
    ret

loader_poll_reading:
    call loader_take_interrupt
    jc loader_read_finished
    call loader_elapsed_ticks
    cmpw $LOADER_READ_TICKS, %ax
    jae loader_fdc_failed
    ret
loader_read_finished:
    call loader_fdc_read
    jc loader_fdc_failed
    movb %al, %ah
    movw $FDC_RESULT_BYTES - 1, %cx
loader_skip_result:
    call loader_fdc_read
    jc loader_fdc_failed
    loop loader_skip_result
    testb $FDC_FAILURE_MASK, %ah
    jnz loader_fdc_failed
    movb $0, loader_failures
    movw loader_chunk_sectors, %cx
    call loader_store_chunk
    ret

loader_fdc_failed:
    movb $DMA_MASK_FLOPPY, %al
    outb %al, $DMA_MASK_PORT
    movb $LOADER_NO_CYLINDER, loader_current_cylinder
    movb $LOADER_IDLE, loader_state
    incb loader_failures
    cmpb $LOADER_FDC_RETRIES, loader_failures
    jbe loader_retry_later
    movb $1, loader_uses_bios
    movb $BIOS_DISK_RESET, %ah
    movb loader_drive, %dl
    int $0x13
loader_retry_later:
    ret

loader_bios_chunk:
    call loader_locate_next
    movb loader_sectors_per_track, %al
    xorb %ah, %ah
    movb loader_sector, %cl
    xorb %ch, %ch
    decw %cx
    subw %cx, %ax
    movw $LOADER_END_LBA, %cx
    subw loader_next_lba, %cx
    cmpw %cx, %ax
    jbe loader_bios_count_known
    movw %cx, %ax
loader_bios_count_known:
    movw %ax, loader_chunk_sectors
    movw $LOADER_BIOS_RETRIES, %bp
loader_bios_attempt:
    pushw %es
    movw $LOADER_BOUNCE_SEGMENT, %bx
    movw %bx, %es
    xorw %bx, %bx
    movb loader_cylinder, %ch
    movb loader_sector, %cl
    movb loader_head, %dh
    movb loader_drive, %dl
    movb $BIOS_DISK_READ, %ah
    movb loader_chunk_sectors, %al
    int $0x13
    popw %es
    jnc loader_bios_read
    movb $BIOS_DISK_RESET, %ah
    movb loader_drive, %dl
    int $0x13
    decw %bp
    jnz loader_bios_attempt
    jmp loader_fatal
loader_bios_read:
    movw loader_chunk_sectors, %cx
    call loader_store_chunk
    ret

loader_store_chunk:
    pushw %ds
    pushw %es
    movw loader_next_lba, %bx
    movw $LOADER_BOUNCE_SEGMENT, %dx
loader_store_sector:
    call loader_destination_segment
    movw %ax, %es
    pushw %cx
    pushw %ds
    movw %dx, %ds
    xorw %si, %si
    xorw %di, %di
    movw $LOADER_SECTOR_WORDS, %cx
    rep movsw
    popw %ds
    popw %cx
    addw $LOADER_SECTOR_PARAGRAPHS, %dx
    incw %bx
    loop loader_store_sector
    popw %es
    popw %ds
    movw %bx, loader_next_lba
    movb $LOADER_IDLE, loader_state
    cmpw $LOADER_END_LBA, %bx
    jb loader_chunk_stored
    movb $LOADER_FINISHED, loader_state
    pushw %es
    movw $BIOS_DATA_SEGMENT, %ax
    movw %ax, %es
    movb $LOADER_MOTOR_OFF_TICKS, %es:BIOS_MOTOR_COUNTDOWN
    popw %es
loader_chunk_stored:
    ret

loader_destination_segment:
    movw %bx, %ax
    cmpw $LOADER_GAME_END_LBA, %ax
    jae loader_after_game
    decw %ax
    shlw $5, %ax
    addw $GAME_SEGMENT, %ax
    ret
loader_after_game:
    cmpw $LOADER_KERNEL_END_LBA, %ax
    jae loader_after_kernel
    subw $LOADER_GAME_END_LBA, %ax
    shlw $5, %ax
    addw $C64_KERNEL_STAGING_SEGMENT, %ax
    ret
loader_after_kernel:
    subw $LOADER_KERNEL_END_LBA, %ax
    shlw $5, %ax
    addw $C64_DISK_SEGMENT, %ax
    ret

loader_fdc_write:
    pushw %cx
    pushw %dx
    movb %al, %ah
    movw $FDC_MAIN_STATUS_PORT, %dx
    movw $LOADER_PORT_WAIT, %cx
loader_wait_to_write:
    inb %dx, %al
    andb $FDC_READY_MASK, %al
    cmpb $FDC_READY_TO_WRITE, %al
    je loader_can_write
    loop loader_wait_to_write
    popw %dx
    popw %cx
    stc
    ret
loader_can_write:
    movb %ah, %al
    movw $FDC_DATA_PORT, %dx
    outb %al, %dx
    popw %dx
    popw %cx
    clc
    ret

loader_fdc_read:
    pushw %cx
    pushw %dx
    movw $FDC_MAIN_STATUS_PORT, %dx
    movw $LOADER_PORT_WAIT, %cx
loader_wait_to_read:
    inb %dx, %al
    andb $FDC_READY_MASK, %al
    cmpb $FDC_READY_TO_READ, %al
    je loader_can_read
    loop loader_wait_to_read
    popw %dx
    popw %cx
    stc
    ret
loader_can_read:
    movw $FDC_DATA_PORT, %dx
    inb %dx, %al
    popw %dx
    popw %cx
    clc
    ret

loader_wait_until_finished:
    cmpb $LOADER_FINISHED, loader_state
    je loader_all_here
    call loader_poll
    sti
    hlt
    jmp loader_wait_until_finished
loader_all_here:
    ret

loader_intro_ready:
    cmpw $LOADER_INTRO_END_LBA, loader_next_lba
    ret

loader_fatal:
    movw $loader_fatal_text, %si
loader_fatal_character:
    lodsb
    testb %al, %al
    jz loader_halt
    movb $BIOS_TELETYPE, %ah
    movw $WHITE, %bx
    int $0x10
    jmp loader_fatal_character
loader_halt:
    cli
    hlt
    jmp loader_halt

loader_fatal_text:          .asciz "FLOPPY READ ERROR - PLEASE REBOOT"
loader_state:               .byte LOADER_FINISHED
loader_drive:               .byte 0
loader_sectors_per_track:   .byte 0
loader_current_cylinder:    .byte LOADER_NO_CYLINDER
loader_cylinder:            .byte 0
loader_head:                .byte 0
loader_sector:              .byte 0
loader_failures:            .byte 0
loader_uses_bios:           .byte 0
loader_emulation_packet:    .space EMULATION_PACKET_SIZE

.p2align 1
loader_next_lba:            .word 0
loader_chunk_sectors:       .word 0
loader_command_time:        .word 0
