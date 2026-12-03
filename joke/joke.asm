#import "fake_error.asm"

.const COLOR_RAM = $d800
.const FLASH_FRAMES = 6
.const SECONDS_UNTIL_BORDER_BLINK = 2
.const SECONDS_OF_BORDER_BLINK = 3
.const SCREEN_RAM = $0400
.const SCREEN_HEIGHT = 25
.const SCREEN_CODE_SPACE = 32
.const WIPE_FRAMES = 15

BasicUpstart2(start)

start:
        jsr fakeError.run
        jsr flash_next_color

        lda #SECONDS_UNTIL_BORDER_BLINK * FRAMES_PER_SECOND
        sta phase_frames_left
flash_before_border:
        jsr wait_one_frame
        jsr flash_frame
        dec phase_frames_left
        bne flash_before_border

        lda $d020
        sta saved_border_color
        lda #SECONDS_OF_BORDER_BLINK * FRAMES_PER_SECOND
        sta phase_frames_left
        lda JIFFY_LOW
        sta last_jiffy
blink_border:
        inc $d020
        inc $d020
        dec $d020
        lda JIFFY_LOW
        cmp last_jiffy
        beq blink_border
        sta last_jiffy
        jsr flash_frame
        dec phase_frames_left
        bne blink_border
        lda saved_border_color
        sta $d020

        lda #<SCREEN_RAM
        sta wipe_target + 1
        lda #>SCREEN_RAM
        sta wipe_target + 2
        lda #SCREEN_HEIGHT
        sta rows_left_to_wipe
wipe_next_row:
        lda #WIPE_FRAMES
        sta phase_frames_left
wipe_wait:
        jsr wait_one_frame
        jsr flash_frame
        dec phase_frames_left
        bne wipe_wait
        jsr wipe_row
        dec rows_left_to_wipe
        bne wipe_next_row

flash_forever:
        jsr wait_one_frame
        jsr flash_frame
        jmp flash_forever

wipe_row:
        lda #SCREEN_CODE_SPACE
        ldx #SCREEN_WIDTH - 1
wipe_column:
wipe_target:
        sta $ffff,x
        dex
        bpl wipe_column
        clc
        lda wipe_target + 1
        adc #SCREEN_WIDTH
        sta wipe_target + 1
        bcc wipe_row_done
        inc wipe_target + 2
wipe_row_done:
        rts

wait_one_frame:
        lda #1
        jmp fakeError.wait_frames

flash_frame:
        dec flash_timer
        bne flash_frame_done
flash_next_color:
        lda #FLASH_FRAMES
        sta flash_timer
        ldy flash_index
        lda flash_colors,y
        jsr fill_color_ram
        iny
        cpy #flash_colors_end - flash_colors
        bne flash_index_ready
        ldy #0
flash_index_ready:
        sty flash_index
flash_frame_done:
        rts

fill_color_ram:
        ldx #0
fill_color_page:
        sta COLOR_RAM,x
        sta COLOR_RAM + $100,x
        sta COLOR_RAM + $200,x
        sta COLOR_RAM + $2e8,x
        inx
        bne fill_color_page
        rts

phase_frames_left:  .byte 0
rows_left_to_wipe:  .byte 0
flash_timer:        .byte 0
flash_index:        .byte 0
last_jiffy:         .byte 0
saved_border_color: .byte 0

flash_colors:
        .byte WHITE, YELLOW, LIGHT_RED
flash_colors_end:

fakeError: FakeError("", "Atest_Rock.sid")
