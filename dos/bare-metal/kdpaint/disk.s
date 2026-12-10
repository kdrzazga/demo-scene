.equ KDP_DISK_READ, 0x02
.equ KDP_DISK_WRITE, 0x03
.equ KDP_DISK_RESET, 0x00
.equ KDP_SECTOR_SHIFT, 9
.equ KDP_DISK_RETRIES, 3
.equ KDP_FIRST_HARD_DISK, 0x80
.equ KDP_HEAD_MASK, 1
.equ KDP_HEAD_SHIFT, 1
.equ KDP_DISK_DONE, 0
.equ KDP_DISK_UNAVAILABLE, 1
.equ KDP_DISK_FAILED, 2

kdp_save:
    movb $KDP_DISK_WRITE, kdp_disk_command
    call kdp_transfer_slot
    movw $kdp_saved_text, %si
    jmp kdp_report_disk

kdp_load:
    movb $KDP_DISK_READ, kdp_disk_command
    call kdp_transfer_slot
    movw $kdp_loaded_text, %si

kdp_report_disk:
    cmpb $KDP_DISK_DONE, kdp_disk_status
    je kdp_disk_reported
    movw $kdp_disk_error_text, %si
    cmpb $KDP_DISK_UNAVAILABLE, kdp_disk_status
    jne kdp_disk_reported
    movw $kdp_needs_floppy_text, %si
kdp_disk_reported:
    call kdp_show_message
    call flush_key_presses
    ret

kdp_transfer_slot:
    pusha
    pushw %es
    xorw %ax, %ax
    movw %ax, %es
    movb %es:BOOT_DRIVE_ADDRESS, %al
    movb %al, kdp_drive
    movb %es:BOOT_SECTORS_PER_TRACK_ADDRESS, %al
    movb %al, kdp_sectors_per_track
    movb $KDP_DISK_UNAVAILABLE, kdp_disk_status
    cmpb $KDP_FIRST_HARD_DISK, kdp_drive
    jae kdp_transfer_finished
    cmpb $0, kdp_sectors_per_track
    je kdp_transfer_finished
    movb $KDP_DISK_FAILED, kdp_disk_status
    movw $KDP_CANVAS_SEGMENT, %ax
    movw %ax, %es
    xorw %bx, %bx
    movw $PAINT_SLOT_LBA, %si
    movw $PAINT_SLOT_SECTORS, %di
kdp_transfer_sector:
    movw $KDP_DISK_RETRIES, %bp
kdp_transfer_attempt:
    movw %si, %ax
    xorw %dx, %dx
    movb kdp_sectors_per_track, %cl
    xorb %ch, %ch
    divw %cx
    subw %dx, %cx
    cmpw %di, %cx
    jbe kdp_run_known
    movw %di, %cx
kdp_run_known:
    movw %cx, kdp_run_sectors
    movb %dl, %cl
    incb %cl
    movb %al, %dh
    andb $KDP_HEAD_MASK, %dh
    shrw $KDP_HEAD_SHIFT, %ax
    movb %al, %ch
    movb kdp_drive, %dl
    movb kdp_disk_command, %ah
    movb kdp_run_sectors, %al
    int $0x13
    jnc kdp_sector_transferred
    decw %bp
    jz kdp_transfer_finished
    movb $KDP_DISK_RESET, %ah
    movb kdp_drive, %dl
    int $0x13
    jmp kdp_transfer_attempt
kdp_sector_transferred:
    movw kdp_run_sectors, %ax
    addw %ax, %si
    subw %ax, %di
    shlw $KDP_SECTOR_SHIFT, %ax
    addw %ax, %bx
    testw %di, %di
    jnz kdp_transfer_sector
    movb $KDP_DISK_DONE, kdp_disk_status
kdp_transfer_finished:
    popw %es
    popa
    ret

kdp_saved_text:             .asciz "PICTURE SAVED"
kdp_loaded_text:            .asciz "PICTURE LOADED"
kdp_disk_error_text:        .asciz "DISK ERROR"
kdp_needs_floppy_text:      .asciz "SAVE/LOAD NEED FLOPPY BOOT"
kdp_drive:                  .byte 0
kdp_sectors_per_track:      .byte 0
kdp_disk_command:           .byte 0
kdp_disk_status:            .byte 0

.p2align 1
kdp_run_sectors:            .word 0
