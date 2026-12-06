#import "frames_info.asm"

.const FACING_RIGHT = 0
.const FACING_LEFT = 1
.const SCREEN_COLUMNS = 40
.const SCREEN_ROWS = 25
.const SWAP_RASTER_LINE = 251

.const BUFFER_A_SCREEN = $4000
.const BUFFER_A_BITMAP = $6000
.const BUFFER_A_BANK_BITS = %10
.const BUFFER_B_SCREEN = $c000
.const BUFFER_B_BITMAP = $e000
.const BUFFER_B_BANK_BITS = %00
.const COLOR_RAM = $d800
.const MEMORY_ALL_RAM = $34
.const MEMORY_WITH_IO = $35
.const SPRITE_POINTERS_OFFSET = $3f8
.const CAPTION_SPRITE_COUNT = 6
.const CAPTION_COLOR_TOP = 7
.const CAPTION_COLOR_MIDDLE = 8
.const CAPTION_COLOR_BOTTOM = 2
.const SPRITE_LINE_X_PERIOD = 504
.const CAPTION_COLUMN_SPACING = 24

.const span_pointer = $10
.const source_pointer = $12
.const destination_pointer = $14
.const bitmap_source = $16
.const clear_pointer = $18
.const script_pointer = $1a
.const caption_track_pointer = $1c

.const span_row = $20
.const span_column = $21
.const span_count = $22
.const leftmost_column = $23
.const reverse_index = $24
.const saved_y = $25
.const cells_left = $26
.const active_frame = $27
.const active_column = $28
.const active_facing = $29
.const back_buffer = $2a
.const bitmap_base_high = $2b
.const screen_base_high = $2c
.const ticks = $2d
.const shown_ticks = $2e
.const step_frame = $30
.const step_column = $31
.const step_facing = $32
.const step_ticks = $33
.const caption_track_index = $34
.const caption_track_length = $35
.const step_caption_track = $36
.const caption_x = $38
.const caption_x_high_bits = $3a
.const active_mirror_sum = $3b
.const own_frame = $3c
.const running_caption_track = $3d

BasicUpstart2(start)

start:
    sei
    lda #MEMORY_WITH_IO
    sta $01
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #0
    sta $d020
    sta $d021
    sta $d015
    lda #$0b
    sta $d011
    jsr unpack_staged_data
    jsr clear_buffers
    jsr init_caption
    lda #<raster_irq
    sta $fffe
    lda #>raster_irq
    sta $ffff
    lda #<ignore_nmi
    sta $fffa
    lda #>ignore_nmi
    sta $fffb
    lda #SWAP_RASTER_LINE
    sta $d012
    lda #$18
    sta $d016
    lda #$08
    sta $d018
    lda #0
    sta back_buffer
    jsr show_back_buffer
    lda #$3b
    sta $d011
    lda #1
    sta $d01a
    asl $d019
    lda #$ff
    sta drawn_frame
    sta drawn_frame + 1
    lda #1
    sta back_buffer
    lda #0
    sta ticks
    sta shown_ticks
    lda #<script
    sta script_pointer
    lda #>script
    sta script_pointer + 1
    lda #<caption_track
    sta running_caption_track
    lda #>caption_track
    sta running_caption_track + 1
    cli

animation_loop:
    jsr read_step
    jsr select_back_buffer
    ldx back_buffer
    lda drawn_frame,x
    bmi back_buffer_clean
    sta active_frame
    lda drawn_column,x
    sta active_column
    lda drawn_facing,x
    sta active_facing
    jsr clear_frame_with_base
back_buffer_clean:
    ldx back_buffer
    lda step_frame
    sta drawn_frame,x
    sta active_frame
    lda step_column
    sta drawn_column,x
    sta active_column
    lda step_facing
    sta drawn_facing,x
    sta active_facing
    jsr draw_frame_with_base
    jsr wait_for_swap_moment
    jsr show_back_buffer
    lda #0
    sta ticks
    sta caption_track_index
    lda step_ticks
    sta shown_ticks
    sta caption_track_length
    lda step_caption_track
    sta caption_track_pointer
    lda step_caption_track + 1
    sta caption_track_pointer + 1
    jsr upload_colors
    lda back_buffer
    eor #1
    sta back_buffer
    jmp animation_loop

read_step:
    ldy #0
    lda (script_pointer),y
    bpl step_ready
    lda #<script
    sta script_pointer
    lda #>script
    sta script_pointer + 1
    lda #<caption_track
    sta running_caption_track
    lda #>caption_track
    sta running_caption_track + 1
    lda (script_pointer),y
step_ready:
    sta step_frame
    iny
    lda (script_pointer),y
    sta step_column
    iny
    lda (script_pointer),y
    sta step_facing
    iny
    lda (script_pointer),y
    sta step_ticks
    lda running_caption_track
    sta step_caption_track
    clc
    adc step_ticks
    sta running_caption_track
    lda running_caption_track + 1
    sta step_caption_track + 1
    adc #0
    sta running_caption_track + 1
    lda script_pointer
    clc
    adc #4
    sta script_pointer
    bcc step_read
    inc script_pointer + 1
step_read:
    rts

wait_for_swap_moment:
    lda ticks
wait_for_tick:
    cmp ticks
    beq wait_for_tick
    lda ticks
    cmp shown_ticks
    bcc wait_for_swap_moment
    rts

select_back_buffer:
    lda back_buffer
    bne select_buffer_b
    lda #>BUFFER_A_BITMAP
    sta bitmap_base_high
    lda #>BUFFER_A_SCREEN
    sta screen_base_high
    rts
select_buffer_b:
    lda #>BUFFER_B_BITMAP
    sta bitmap_base_high
    lda #>BUFFER_B_SCREEN
    sta screen_base_high
    rts

show_back_buffer:
    ldx back_buffer
    lda $dd00
    and #%11111100
    ora bank_bits,x
    sta $dd00
    rts

bank_bits:
    .byte BUFFER_A_BANK_BITS, BUFFER_B_BANK_BITS

load_draw_spans:
    ldx active_frame
    lda frame_draw_spans_lo,x
    sta span_pointer
    lda frame_draw_spans_hi,x
    sta span_pointer + 1
    lda frame_mirror_sum,x
    sta active_mirror_sum
    rts

load_upload_spans:
    ldx active_frame
    lda frame_spans_lo,x
    sta span_pointer
    lda frame_spans_hi,x
    sta span_pointer + 1
    lda frame_mirror_sum,x
    sta active_mirror_sum
    rts

next_span:
    ldy #0
    lda (span_pointer),y
    cmp #$ff
    bcs no_more_spans
    sta span_row
    iny
    lda (span_pointer),y
    sta span_column
    iny
    lda (span_pointer),y
    sta span_count
    lda span_pointer
    clc
    adc #3
    sta span_pointer
    bcc span_pointer_advanced
    inc span_pointer + 1
span_pointer_advanced:
    lda active_facing
    bne mirrored_span
    lda active_column
    clc
    adc span_column
    sta leftmost_column
    clc
    rts
mirrored_span:
    lda active_column
    sec
    adc active_mirror_sum
    sec
    sbc span_column
    sec
    sbc span_count
    sta leftmost_column
    clc
no_more_spans:
    rts

point_at_bitmap_span:
    ldx span_row
    ldy leftmost_column
    lda row_bitmap_offset_lo,x
    clc
    adc column_bitmap_offset_lo,y
    sta destination_pointer
    lda row_bitmap_offset_hi,x
    adc column_bitmap_offset_hi,y
    clc
    adc bitmap_base_high
    sta destination_pointer + 1
    rts

point_at_cell_span:
    ldx span_row
    clc
    adc row_cell_offset_hi,x
    sta destination_pointer + 1
    lda row_cell_offset_lo,x
    clc
    adc leftmost_column
    sta destination_pointer
    bcc cell_span_ready
    inc destination_pointer + 1
cell_span_ready:
    rts

copy_cell_bytes:
    lda active_facing
    bne copy_cell_bytes_mirrored
    ldy span_count
    dey
copy_cell_byte:
    lda (source_pointer),y
    sta (destination_pointer),y
    dey
    bpl copy_cell_byte
    jmp advance_source_by_span
copy_cell_bytes_mirrored:
    ldx span_count
    dex
    stx reverse_index
    ldy #0
copy_cell_byte_mirrored:
    lda (source_pointer),y
    sty saved_y
    ldy reverse_index
    sta (destination_pointer),y
    dec reverse_index
    ldy saved_y
    iny
    cpy span_count
    bne copy_cell_byte_mirrored
advance_source_by_span:
    lda source_pointer
    clc
    adc span_count
    sta source_pointer
    bcc source_advanced
    inc source_pointer + 1
source_advanced:
    rts

clear_frame_with_base:
    lda #MEMORY_ALL_RAM
    sta $01
    ldx active_frame
    stx own_frame
    lda frame_base,x
    bmi clear_own_frame
    sta active_frame
    jsr clear_frame
    lda own_frame
    sta active_frame
clear_own_frame:
    jsr clear_frame
    lda #MEMORY_WITH_IO
    sta $01
    rts

draw_frame_with_base:
    lda #MEMORY_ALL_RAM
    sta $01
    ldx active_frame
    stx own_frame
    lda frame_base,x
    bmi draw_own_frame
    sta active_frame
    jsr draw_frame
    lda own_frame
    sta active_frame
draw_own_frame:
    jsr draw_frame
    lda #MEMORY_WITH_IO
    sta $01
    rts

clear_frame:
    jsr load_draw_spans
clear_next_span:
    jsr next_span
    bcs clear_done
    jsr point_at_bitmap_span
    lda span_count
    asl
    asl
    asl
    tay
    lda #0
clear_bitmap_byte:
    dey
    sta (destination_pointer),y
    bne clear_bitmap_byte
    lda screen_base_high
    jsr point_at_cell_span
    ldy span_count
    lda #0
clear_screen_byte:
    dey
    sta (destination_pointer),y
    bne clear_screen_byte
    jmp clear_next_span
clear_done:
    rts

draw_frame:
    jsr load_draw_spans
    lda frame_bitmaps_lo,x
    sta bitmap_source
    lda frame_bitmaps_hi,x
    sta bitmap_source + 1
    lda frame_screens_lo,x
    sta source_pointer
    lda frame_screens_hi,x
    sta source_pointer + 1
draw_next_span:
    jsr next_span
    bcs draw_done
    jsr point_at_bitmap_span
    lda active_facing
    bne draw_bitmap_mirrored
    lda span_count
    asl
    asl
    asl
    sta cells_left
    ldy #0
draw_bitmap_byte:
    lda (bitmap_source),y
    sta (destination_pointer),y
    iny
    cpy cells_left
    bne draw_bitmap_byte
    tya
    clc
    adc bitmap_source
    sta bitmap_source
    bcc draw_screen_span
    inc bitmap_source + 1
    jmp draw_screen_span
draw_bitmap_mirrored:
    lda span_count
    sta cells_left
    sec
    sbc #1
    asl
    asl
    asl
    clc
    adc destination_pointer
    sta destination_pointer
    bcc draw_mirrored_cell
    inc destination_pointer + 1
draw_mirrored_cell:
    ldy #7
draw_mirrored_byte:
    lda (bitmap_source),y
    tax
    lda mirrored_byte,x
    sta (destination_pointer),y
    dey
    bpl draw_mirrored_byte
    lda bitmap_source
    clc
    adc #8
    sta bitmap_source
    bcc mirrored_source_advanced
    inc bitmap_source + 1
mirrored_source_advanced:
    lda destination_pointer
    sec
    sbc #8
    sta destination_pointer
    bcs mirrored_destination_moved
    dec destination_pointer + 1
mirrored_destination_moved:
    dec cells_left
    bne draw_mirrored_cell
draw_screen_span:
    lda screen_base_high
    jsr point_at_cell_span
    jsr copy_cell_bytes
    jmp draw_next_span
draw_done:
    rts

upload_colors:
    jsr load_upload_spans
    lda frame_colors_lo,x
    sta source_pointer
    lda frame_colors_hi,x
    sta source_pointer + 1
upload_next_span:
    jsr next_span
    bcc upload_span
    rts
upload_span:
    lda #>COLOR_RAM
    jsr point_at_cell_span
    ldx #0
    lda active_facing
    bne upload_mirrored_span
    lda source_pointer
    sta forward_even_color + 1
    sta forward_odd_color + 1
    lda source_pointer + 1
    sta forward_even_color + 2
    sta forward_odd_color + 2
    lda destination_pointer
    sta forward_even_cell + 1
    sta forward_odd_cell + 1
    lda destination_pointer + 1
    sta forward_even_cell + 2
    sta forward_odd_cell + 2
    ldy #0
upload_forward_pair:
forward_even_color:
    lda $ffff,x
forward_even_cell:
    sta $ffff,y
    iny
    cpy span_count
    beq upload_span_done
forward_odd_color:
    lda $ffff,x
    lsr
    lsr
    lsr
    lsr
forward_odd_cell:
    sta $ffff,y
    inx
    iny
    cpy span_count
    bne upload_forward_pair
    jmp upload_span_done
upload_mirrored_span:
    lda source_pointer
    sta mirrored_even_color + 1
    sta mirrored_odd_color + 1
    lda source_pointer + 1
    sta mirrored_even_color + 2
    sta mirrored_odd_color + 2
    lda destination_pointer
    sta mirrored_even_cell + 1
    sta mirrored_odd_cell + 1
    lda destination_pointer + 1
    sta mirrored_even_cell + 2
    sta mirrored_odd_cell + 2
    ldy span_count
    dey
upload_mirrored_pair:
mirrored_even_color:
    lda $ffff,x
mirrored_even_cell:
    sta $ffff,y
    dey
    bmi upload_span_done
mirrored_odd_color:
    lda $ffff,x
    lsr
    lsr
    lsr
    lsr
mirrored_odd_cell:
    sta $ffff,y
    inx
    dey
    bpl upload_mirrored_pair
upload_span_done:
    lda span_count
    clc
    adc #1
    lsr
    clc
    adc source_pointer
    sta source_pointer
    bcc upload_source_advanced
    inc source_pointer + 1
upload_source_advanced:
    jmp upload_next_span

unpack_staged_data:
    lda #MEMORY_ALL_RAM
    sta $01
    lda #>STAGED_LOW_SOURCE
    ldy #>STAGED_LOW_DESTINATION
    ldx #STAGED_LOW_PAGES
    jsr copy_pages
    lda #>STAGED_IO_SOURCE
    ldy #>STAGED_IO_DESTINATION
    ldx #STAGED_IO_PAGES
    jsr copy_pages
    lda #MEMORY_WITH_IO
    sta $01
    rts

copy_pages:
    sta source_pointer + 1
    sty destination_pointer + 1
    lda #0
    sta source_pointer
    sta destination_pointer
    tay
copy_page_byte:
    lda (source_pointer),y
    sta (destination_pointer),y
    iny
    bne copy_page_byte
    inc source_pointer + 1
    inc destination_pointer + 1
    dex
    bne copy_page_byte
    rts

clear_buffers:
    lda #0
    tax
clear_screens_and_colors:
    sta BUFFER_A_SCREEN,x
    sta BUFFER_A_SCREEN + $100,x
    sta BUFFER_A_SCREEN + $200,x
    sta BUFFER_A_SCREEN + $2e8,x
    sta BUFFER_B_SCREEN,x
    sta BUFFER_B_SCREEN + $100,x
    sta BUFFER_B_SCREEN + $200,x
    sta BUFFER_B_SCREEN + $2e8,x
    sta COLOR_RAM,x
    sta COLOR_RAM + $100,x
    sta COLOR_RAM + $200,x
    sta COLOR_RAM + $2e8,x
    inx
    bne clear_screens_and_colors
    lda #>BUFFER_A_BITMAP
    jsr clear_bitmap
    lda #>BUFFER_B_BITMAP
clear_bitmap:
    sta clear_pointer + 1
    lda #0
    sta clear_pointer
    ldx #$20
    tay
clear_bitmap_page:
    sta (clear_pointer),y
    iny
    bne clear_bitmap_page
    inc clear_pointer + 1
    dex
    bne clear_bitmap_page
    rts

raster_irq:
    pha
    txa
    pha
    tya
    pha
    lda $01
    pha
    lda #MEMORY_WITH_IO
    sta $01
    inc ticks
    jsr update_caption
    asl $d019
    pla
    sta $01
    pla
    tay
    pla
    tax
    pla
ignore_nmi:
    rti

update_caption:
    ldy caption_track_index
    cpy caption_track_length
    bcs caption_updated
    lda (caption_track_pointer),y
    asl
    sta caption_x
    lda #0
    rol
    sta caption_x + 1
    iny
    sty caption_track_index
    lda #0
    sta caption_x_high_bits
    ldx #0
    ldy #0
place_caption_column:
    lda caption_x
    sta $d000,x
    sta $d006,x
    lda caption_x + 1
    beq caption_column_low
    lda caption_x_high_bits
    ora caption_column_high_bits,y
    sta caption_x_high_bits
caption_column_low:
    lda caption_x
    clc
    adc #CAPTION_COLUMN_SPACING
    sta caption_x
    bcc caption_next_column_wrapped
    inc caption_x + 1
caption_next_column_wrapped:
    lda caption_x + 1
    beq caption_column_placed
    cmp #(>SPRITE_LINE_X_PERIOD) + 1
    bcs wrap_caption_column
    lda caption_x
    cmp #<SPRITE_LINE_X_PERIOD
    bcc caption_column_placed
wrap_caption_column:
    lda caption_x
    sec
    sbc #<SPRITE_LINE_X_PERIOD
    sta caption_x
    lda caption_x + 1
    sbc #>SPRITE_LINE_X_PERIOD
    sta caption_x + 1
caption_column_placed:
    inx
    inx
    iny
    cpy #3
    bne place_caption_column
    lda caption_x_high_bits
    sta $d010
caption_updated:
    rts

caption_column_high_bits:
    .byte %00001001, %00010010, %00100100

init_caption:
    ldx #0
copy_caption_sprites:
    lda CAPTION_SPRITES_BANK_B,x
    sta CAPTION_SPRITES_BANK_A,x
    lda CAPTION_SPRITES_BANK_B + CAPTION_SPRITE_BYTES - $100,x
    sta CAPTION_SPRITES_BANK_A + CAPTION_SPRITE_BYTES - $100,x
    inx
    bne copy_caption_sprites
    ldx #CAPTION_SPRITE_COUNT - 1
set_caption_sprite:
    txa
    clc
    adc #(CAPTION_SPRITES_BANK_A - BUFFER_A_SCREEN) / 64
    sta BUFFER_A_SCREEN + SPRITE_POINTERS_OFFSET,x
    txa
    clc
    adc #(CAPTION_SPRITES_BANK_B - BUFFER_B_SCREEN) / 64
    sta BUFFER_B_SCREEN + SPRITE_POINTERS_OFFSET,x
    lda #CAPTION_COLOR_MIDDLE
    sta $d027,x
    dex
    bpl set_caption_sprite
    ldx #4
place_caption_lines:
    lda #CAPTION_FIRST_LINE_Y
    sta $d001,x
    lda #CAPTION_SECOND_LINE_Y
    sta $d007,x
    dex
    dex
    bpl place_caption_lines
    lda #CAPTION_COLOR_TOP
    sta $d025
    lda #CAPTION_COLOR_BOTTOM
    sta $d026
    lda #%00111111
    sta $d01c
    lda #0
    sta $d017
    sta $d01d
    sta $d01b
    lda #<caption_track_last
    sta caption_track_pointer
    lda #>caption_track_last
    sta caption_track_pointer + 1
    lda #0
    sta caption_track_index
    lda #1
    sta caption_track_length
    jsr update_caption
    lda #%00111111
    sta $d015
    rts

drawn_frame:
    .byte $ff, $ff
drawn_column:
    .byte 0, 0
drawn_facing:
    .byte 0, 0

row_bitmap_offset_lo:
    .fill SCREEN_ROWS, <(i * 320)
row_bitmap_offset_hi:
    .fill SCREEN_ROWS, >(i * 320)
column_bitmap_offset_lo:
    .fill SCREEN_COLUMNS, <(i * 8)
column_bitmap_offset_hi:
    .fill SCREEN_COLUMNS, >(i * 8)
row_cell_offset_lo:
    .fill SCREEN_ROWS, <(i * SCREEN_COLUMNS)
row_cell_offset_hi:
    .fill SCREEN_ROWS, >(i * SCREEN_COLUMNS)

.align $100
mirrored_byte:
    .fill 256, ((i & $03) << 6) | ((i & $0c) << 2) | ((i & $30) >> 2) | ((i & $c0) >> 6)

end_of_code:
.assert "code stays below frame data", end_of_code <= FIRST_DATA_ADDRESS, true

#import "frames_data.asm"
