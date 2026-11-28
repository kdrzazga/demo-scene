.macro FakeError(rem, musicPath) {
    .const CHROUT = $ffd2
    .const KERNAL_IRQ_RETURN = $ea81
    .const IRQ_VECTOR = $0314
    .const TEXT_COLOR = $0286
    .const CURSOR_ROW = $d6
    .const CURSOR_COLUMN = $d3
    .const CURSOR_BLINK_SWITCH = $cc
    .const JIFFY_LOW = $a2
    .const SPRITE_DATA = $0340
    .const SPRITE_POINTERS = $07f8
    .const SCREEN_WIDTH = 40
    .const PETSCII_RETURN = 13
    .const PETSCII_CURSOR_UP = $91
    .const PETSCII_CURSOR_DOWN = $11
    .const PETSCII_CURSOR_RIGHT = $1d
    .const BLINK_FRAMES = 16
    .const FRAMES_PER_SECOND = 50
    .const SECONDS_UNTIL_MUSIC = 2
    .const SECONDS_UNTIL_LIST = 5
    .const KEY_REPEAT_FRAMES = 4
    .const PAUSE_BEFORE_RETURN_FRAMES = 20
    .const PAUSE_AFTER_EDIT_FRAMES = 25
    .const LISTING_LINE = "10 SOS 2049"
    .const LOGICAL_LINE_LENGTH = 80
    .const ROWS_UP_TO_LETTER_O = 2
    .const COLUMN_OF_LETTER_O = 4
    .const IRQ_RASTER_LINE = 300
    .const PAL_RASTER_LINES = 312
    .const SECONDS_AT_NORMAL_MUSIC_SPEED = 7
    .const SONG_LENGTH_TICKS = 7424
    .const DOUBLE_SPEED_FIRST_TICK = SECONDS_AT_NORMAL_MUSIC_SPEED * FRAMES_PER_SECOND
    .const DOUBLE_SPEED_END_TICK = SONG_LENGTH_TICKS - SECONDS_AT_NORMAL_MUSIC_SPEED * FRAMES_PER_SECOND
    .const KERNAL_RESET = $fce2
    .const SECONDS_FROM_MUSIC_END_TO_RESET = 6
    .const SECONDS_FROM_MUSIC_END_TO_SID_KILL = 2
    .const FRAMES_FROM_SID_KILL_TO_RESET = (SECONDS_FROM_MUSIC_END_TO_RESET - SECONDS_FROM_MUSIC_END_TO_SID_KILL) * FRAMES_PER_SECOND
    .assert "SID kill countdown must fit in one byte", FRAMES_FROM_SID_KILL_TO_RESET < 256, true
    .const HALF_FRAME_MUSIC_IRQ_LINE = IRQ_RASTER_LINE - PAL_RASTER_LINES / 2

    .encoding "petscii_upper"
    .var music = LoadSid(musicPath)
    .assert "rem must fit in line 10", LISTING_LINE.size() + rem.size() <= LOGICAL_LINE_LENGTH, true

    run:
            lda #1
            sta CURSOR_BLINK_SWITCH
            lda #<fake_error
            ldy #>fake_error
            jsr print_string
            jsr setup_cursor_sprite
            jsr install_irq

            lda #SECONDS_UNTIL_MUSIC * FRAMES_PER_SECOND
            jsr wait_frames
            lda #music.startSong - 1
            jsr music.init
            lda #1
            sta music_enabled
            lda #(SECONDS_UNTIL_LIST - SECONDS_UNTIL_MUSIC) * FRAMES_PER_SECOND
            jsr wait_frames

            lda #PETSCII_RETURN
            jsr print_char
            lda #<list_command
            ldy #>list_command
            jsr type_string
            jsr press_return

            lda #<fake_listing
            ldy #>fake_listing
            jsr print_string
            jsr show_cursor

            lda #FRAMES_PER_SECOND
            jsr wait_frames

            ldx #ROWS_UP_TO_LETTER_O
    move_up:
            lda #PETSCII_CURSOR_UP
            jsr step_cursor
            dex
            bne move_up
            ldx #COLUMN_OF_LETTER_O
    move_right:
            lda #PETSCII_CURSOR_RIGHT
            jsr step_cursor
            dex
            bne move_right

            lda #PAUSE_AFTER_EDIT_FRAMES
            jsr wait_frames
            lda #'Y'
            jsr print_char
            lda #PAUSE_AFTER_EDIT_FRAMES
            jsr wait_frames

    .if (rem.size() > 0) {
            ldx #LISTING_LINE.size() - COLUMN_OF_LETTER_O - 1
    move_to_line_end:
            lda #PETSCII_CURSOR_RIGHT
            jsr step_cursor
            dex
            bne move_to_line_end
            lda #PAUSE_AFTER_EDIT_FRAMES
            jsr wait_frames
            lda #<rem_text
            ldy #>rem_text
            jsr type_string
            lda #PAUSE_AFTER_EDIT_FRAMES
            jsr wait_frames
    }

            lda #<jump_below_ready
            ldy #>jump_below_ready
            jsr print_string
            jsr show_cursor
            lda #PAUSE_AFTER_EDIT_FRAMES
            jsr wait_frames

            lda #<run_command
            ldy #>run_command
            jsr type_string
            jsr press_return
            lda #0
            sta cursor_enabled
            lda $d015
            and #%11111110
            sta $d015
            rts

    step_cursor:
            jsr print_char
            lda #KEY_REPEAT_FRAMES
            jmp wait_frames

    print_char:
            jsr CHROUT
            jmp show_cursor

    print_string:
            sta print_source + 1
            sty print_source + 2
            ldx #0
    print_next:
    print_source:
            lda $ffff,x
            beq print_done
            jsr CHROUT
            inx
            bne print_next
    print_done:
            rts

    type_string:
            sta type_source + 1
            sty type_source + 2
            ldx #0
    type_next:
    type_source:
            lda $ffff,x
            beq type_done
            jsr print_char
            txa
            and #%00000011
            tay
            lda typing_delays,y
            jsr wait_frames
            inx
            bne type_next
    type_done:
            rts

    press_return:
            lda #PAUSE_BEFORE_RETURN_FRAMES
            jsr wait_frames
            lda #PETSCII_RETURN
            jmp print_char

    wait_frames:
            sta frames_left
    wait_next_frame:
            lda JIFFY_LOW
    wait_tick:
            cmp JIFFY_LOW
            beq wait_tick
            dec frames_left
            bne wait_next_frame
            rts

    setup_cursor_sprite:
            ldx #63
    copy_sprite:
            lda cursor_sprite,x
            sta SPRITE_DATA,x
            dex
            bpl copy_sprite
            lda #SPRITE_DATA / 64
            sta SPRITE_POINTERS
            lda TEXT_COLOR
            sta $d027
            lda #0
            sta $d017
            sta $d01d
            sta $d01c
            jmp show_cursor

    show_cursor:
            php
            pha
            sei
            lda CURSOR_COLUMN
    cursor_column_wrap:
            cmp #SCREEN_WIDTH
            bcc cursor_column_ready
            sbc #SCREEN_WIDTH
            jmp cursor_column_wrap
    cursor_column_ready:
            sta sprite_x_low
            lda #0
            sta sprite_x_high
            asl sprite_x_low
            rol sprite_x_high
            asl sprite_x_low
            rol sprite_x_high
            asl sprite_x_low
            rol sprite_x_high
            clc
            lda sprite_x_low
            adc #24
            sta $d000
            lda sprite_x_high
            adc #0
            and #1
            sta sprite_x_high
            lda $d010
            and #%11111110
            ora sprite_x_high
            sta $d010
            lda CURSOR_ROW
            asl
            asl
            asl
            clc
            adc #50
            sta $d001
            lda #BLINK_FRAMES
            sta blink_counter
            lda #1
            sta cursor_enabled
            lda $d015
            ora #1
            sta $d015
            pla
            plp
            rts

    install_irq:
            sei
            lda #$7f
            sta $dc0d
            lda $dc0d
            lda #<irq
            sta IRQ_VECTOR
            lda #>irq
            sta IRQ_VECTOR + 1
            lda $d011
            ora #%10000000
            sta $d011
            lda #<IRQ_RASTER_LINE
            sta $d012
            lda #1
            sta $d01a
            sta $d019
            cli
            rts

    play_music_tick:
            lda music_finished
            bne count_down_to_reset
            jsr music.play
            inc music_ticks_played
            bne music_tick_counted
            inc music_ticks_played + 1
    music_tick_counted:
            lda music_ticks_played
            cmp #<SONG_LENGTH_TICKS
            bne music_still_playing
            lda music_ticks_played + 1
            cmp #>SONG_LENGTH_TICKS
            bne music_still_playing
            lda #1
            sta music_finished
    music_still_playing:
            rts

    count_down_to_reset:
            lda reset_frames_left
            bne decrement_reset_low_byte
            dec reset_frames_left + 1
    decrement_reset_low_byte:
            dec reset_frames_left
            lda reset_frames_left + 1
            bne check_reset_due
            lda reset_frames_left
            cmp #FRAMES_FROM_SID_KILL_TO_RESET
            bne check_reset_due
            lda #0
            sta $d418
            sta $d404
            sta $d40b
            sta $d412
    check_reset_due:
            lda reset_frames_left
            ora reset_frames_left + 1
            bne music_still_playing
            jmp KERNAL_RESET

    play_half_frame_music:
            lda music_ticks_played + 1
            cmp #>DOUBLE_SPEED_FIRST_TICK
            bcc half_frame_music_skipped
            bne check_double_speed_end
            lda music_ticks_played
            cmp #<DOUBLE_SPEED_FIRST_TICK
            bcc half_frame_music_skipped
    check_double_speed_end:
            lda music_ticks_played + 1
            cmp #>DOUBLE_SPEED_END_TICK
            bcc play_music_tick
            bne half_frame_music_skipped
            lda music_ticks_played
            cmp #<DOUBLE_SPEED_END_TICK
            bcc play_music_tick
    half_frame_music_skipped:
            rts

    half_frame_music_irq:
            lda #1
            sta $d019
            lda music_enabled
            beq half_frame_done
            jsr play_half_frame_music
    half_frame_done:
            lda #<irq
            sta IRQ_VECTOR
            lda #>irq
            sta IRQ_VECTOR + 1
            lda $d011
            ora #%10000000
            sta $d011
            lda #<IRQ_RASTER_LINE
            sta $d012
            jmp KERNAL_IRQ_RETURN

    irq:
            lda #1
            sta $d019
            lda #<half_frame_music_irq
            sta IRQ_VECTOR
            lda #>half_frame_music_irq
            sta IRQ_VECTOR + 1
            lda $d011
            and #%01111111
            sta $d011
            lda #HALF_FRAME_MUSIC_IRQ_LINE
            sta $d012
            lda music_enabled
            beq blink_cursor
            jsr play_music_tick
    blink_cursor:
            lda cursor_enabled
            beq irq_done
            dec blink_counter
            bne irq_done
            lda #BLINK_FRAMES
            sta blink_counter
            lda $d015
            eor #1
            sta $d015
    irq_done:
            inc JIFFY_LOW
            jmp KERNAL_IRQ_RETURN

    music_enabled:      .byte 0
    music_ticks_played: .word 0
    music_finished:     .byte 0
    reset_frames_left:  .word SECONDS_FROM_MUSIC_END_TO_RESET * FRAMES_PER_SECOND
    cursor_enabled:     .byte 0
    blink_counter:      .byte BLINK_FRAMES
    frames_left:        .byte 0
    sprite_x_low:       .byte 0
    sprite_x_high:      .byte 0

    typing_delays:
            .byte 8, 5, 9, 6

    fake_error:
            .text "?SYNTAX  ERROR IN 10"
            .byte PETSCII_RETURN, PETSCII_RETURN
            .text "READY."
            .byte PETSCII_RETURN, 0

    list_command:
            .text "LIST"
            .byte 0

    fake_listing:
            .byte PETSCII_RETURN
            .text LISTING_LINE
            .byte PETSCII_RETURN
            .text "READY."
            .byte PETSCII_RETURN, 0

    rem_text:
            .text rem
            .byte 0

    jump_below_ready:
            .byte PETSCII_RETURN, PETSCII_CURSOR_DOWN, 0

    run_command:
            .text "RUN"
            .byte 0

    cursor_sprite:
            .fill 8, [$ff, $00, $00]
            .fill 64 - 24, 0
}
