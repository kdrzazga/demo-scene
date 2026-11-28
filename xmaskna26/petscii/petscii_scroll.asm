#importonce

.encoding "screencode_upper"

.const PETSCII_SCREEN_WIDTH = 40
.const PETSCII_SCREEN_ROWS = 25
.const PETSCII_SCREEN_SIZE = PETSCII_SCREEN_WIDTH * PETSCII_SCREEN_ROWS
.const PETSCII_SPACE = 32
.const PETSCII_STRIP = $6000
.const PETSCII_SCREEN_A = $8800
.const PETSCII_SCREEN_B = $8c00
.const PETSCII_VIC_BANK_BITS = %01
.const PETSCII_D018_A = ((PETSCII_SCREEN_A & $3fff) / $400) << 4 | %0100
.const PETSCII_D018_B = ((PETSCII_SCREEN_B & $3fff) / $400) << 4 | %0100
.const PETSCII_D011_TEXT_24_ROWS = %00010000
.const PETSCII_COLOR_RAM = $d800
.const PETSCII_FRAMES_PER_PIXEL = 2
.const PETSCII_PRG_SCREEN_ADDRESS = $0861
.const PETSCII_PRG_COLOR_ADDRESS = $0c49
.const PETSCII_RLE_MIN_RUN = 4
.const PETSCII_RLE_MAX_RUN = 255
.const PETSCII_TREE = 65
.const PETSCII_TREE_REVEAL_SCREEN_ROW = 18
.const PETSCII_TREE_FADE_FRAMES = 4
.const PETSCII_TREE_GAP_FRAMES = 6
.var petsciiTreeFadeColors = List().add(WHITE, LIGHT_GREEN).lock()
.const PETSCII_TYPING_START_DELAY_FRAMES = 15
.const PETSCII_TYPING_LINE_PAUSE_FRAMES = 12
.var petsciiTypingDelays = List().add(2, 2, 3, 2).lock()

.struct PetsciiTypedLine { row, segments }
.var petsciiTypedLines = List().add(
    PetsciiTypedLine(18, List().add("THANKS FOR WATCHING!", YELLOW)),
    PetsciiTypedLine(20, List().add("THE WHOLE EDITORIAL TEAM OF ", WHITE, "K", LIGHT_BLUE, "&", YELLOW, "A", LIGHT_RED, "+", YELLOW)),
    PetsciiTypedLine(22, List().add("WISHES YOU ", WHITE, "MERRY CHRISTMAS", CYAN, "!", WHITE))).lock()

.function petsciiScreenCode(character) {
    .return character + 0
}

.struct PetsciiTyped { offsets, chars, colors, delays }

.function petsciiBuildTyped() {
    .var typed = PetsciiTyped(List(), List(), List(), List())
    .var typedSoFar = 0
    .for (var line = 0; line < petsciiTypedLines.size(); line++) {
        .var segments = petsciiTypedLines.get(line).segments
        .var length = 0
        .for (var segment = 0; segment < segments.size(); segment = segment + 2) {
            .eval length = length + segments.get(segment).size()
        }
        .var column = floor((PETSCII_SCREEN_WIDTH - length) / 2)
        .for (var segment = 0; segment < segments.size(); segment = segment + 2) {
            .var text = segments.get(segment)
            .for (var i = 0; i < text.size(); i++) {
                .eval typed.offsets.add(petsciiTypedLines.get(line).row * PETSCII_SCREEN_WIDTH + column)
                .eval typed.chars.add(petsciiScreenCode(text.charAt(i)))
                .eval typed.colors.add(segments.get(segment + 1))
                .var delay = petsciiTypingDelays.get(mod(typedSoFar, petsciiTypingDelays.size()))
                .if (typedSoFar == 0) .eval delay = PETSCII_TYPING_START_DELAY_FRAMES
                .if (typedSoFar > 0 && column == floor((PETSCII_SCREEN_WIDTH - length) / 2)) .eval delay = PETSCII_TYPING_LINE_PAUSE_FRAMES
                .eval typed.delays.add(delay)
                .eval column++
                .eval typedSoFar++
            }
        }
    }
    .return typed
}

.var petsciiTyped = petsciiBuildTyped()

.const ASCII_DOLLAR = 36
.const ASCII_ZERO = 48
.const ASCII_NINE = 57
.const ASCII_UPPER_A = 65
.const ASCII_UPPER_F = 70
.const ASCII_LOWER_A = 97
.const ASCII_LOWER_F = 102

.function petsciiIsHexDigit(byte) {
    .return (byte >= ASCII_ZERO && byte <= ASCII_NINE) || (byte >= ASCII_UPPER_A && byte <= ASCII_UPPER_F) || (byte >= ASCII_LOWER_A && byte <= ASCII_LOWER_F)
}

.function petsciiHexDigitValue(byte) {
    .if (byte >= ASCII_ZERO && byte <= ASCII_NINE) .return byte - ASCII_ZERO
    .if (byte >= ASCII_UPPER_A && byte <= ASCII_UPPER_F) .return byte - ASCII_UPPER_A + 10
    .return byte - ASCII_LOWER_A + 10
}

.function petsciiLoadKrissz(path) {
    .var file = LoadBinary(path)
    .var values = List()
    .for (var i = 1; i < file.getSize() - 3; i++) {
        .if (file.uget(i) == ASCII_DOLLAR && petsciiIsHexDigit(file.uget(i + 1)) && petsciiIsHexDigit(file.uget(i + 2)) && !petsciiIsHexDigit(file.uget(i + 3))) {
            .eval values.add(petsciiHexDigitValue(file.uget(i + 1)) * 16 + petsciiHexDigitValue(file.uget(i + 2)))
        }
    }
    .var screenAndColors = List()
    .for (var i = values.size() - 2 * PETSCII_SCREEN_SIZE; i < values.size(); i++) {
        .eval screenAndColors.add(values.get(i))
    }
    .return screenAndColors
}

.function petsciiLoadPrg(path) {
    .var file = LoadBinary(path)
    .var loadAddress = file.uget(0) + file.uget(1) * 256
    .var screenAndColors = List()
    .for (var i = 0; i < PETSCII_SCREEN_SIZE; i++) {
        .eval screenAndColors.add(file.uget(2 + PETSCII_PRG_SCREEN_ADDRESS - loadAddress + i))
    }
    .for (var i = 0; i < PETSCII_SCREEN_SIZE; i++) {
        .eval screenAndColors.add(file.uget(2 + PETSCII_PRG_COLOR_ADDRESS - loadAddress + i))
    }
    .return screenAndColors
}

.function petsciiRowIsBlank(screenAndColors, row) {
    .for (var column = 0; column < PETSCII_SCREEN_WIDTH; column++) {
        .if (screenAndColors.get(row * PETSCII_SCREEN_WIDTH + column) != PETSCII_SPACE) .return false
    }
    .return true
}

.function petsciiFirstUsedRow(screenAndColors) {
    .var row = 0
    .while (row < PETSCII_SCREEN_ROWS - 1 && petsciiRowIsBlank(screenAndColors, row)) {
        .eval row++
    }
    .return row
}

.function petsciiAppendRows(strip, screenAndColors, firstRow) {
    .for (var row = firstRow; row < PETSCII_SCREEN_ROWS; row++) {
        .eval strip.screenRows.add(row)
        .eval strip.sources.add(screenAndColors)
    }
}

.struct PetsciiStrip { screenRows, sources }
.struct PetsciiTrees { rows, columns, colors }

.var petsciiTrees = PetsciiTrees(List(), List(), List())

.function petsciiBuildStrip() {
    .var strip = PetsciiStrip(List(), List())
    .eval petsciiAppendRows(strip, petsciiLoadKrissz("1.asm"), 0)
    .eval petsciiAppendRows(strip, petsciiLoadKrissz("2.asm"), 0)
    .var logo = petsciiLoadPrg("k&a+.prg")
    .eval petsciiAppendRows(strip, logo, petsciiFirstUsedRow(logo))
    .var screenBytes = List()
    .var colorBytes = List()
    .for (var i = 0; i < strip.screenRows.size(); i++) {
        .var source = strip.sources.get(i)
        .for (var column = 0; column < PETSCII_SCREEN_WIDTH; column++) {
            .var index = strip.screenRows.get(i) * PETSCII_SCREEN_WIDTH + column
            .var code = source.get(index)
            .var color = source.get(PETSCII_SCREEN_SIZE + index) & $0f
            .if (code == PETSCII_TREE) {
                .eval petsciiTrees.rows.add(i)
                .eval petsciiTrees.columns.add(column)
                .eval petsciiTrees.colors.add(color)
                .eval code = PETSCII_SPACE
            }
            .eval screenBytes.add(code)
            .eval colorBytes.add(code == PETSCII_SPACE ? 0 : color)
        }
    }
    .eval screenBytes.addAll(colorBytes)
    .return screenBytes
}

.function petsciiUnusedByte(bytes) {
    .var used = List()
    .for (var value = 0; value < 256; value++) .eval used.add(false)
    .for (var i = 0; i < bytes.size(); i++) .eval used.set(bytes.get(i), true)
    .for (var value = 255; value >= 0; value--) {
        .if (!used.get(value)) .return value
    }
    .error "Every byte value is used, no RLE escape left"
}

.function petsciiCompress(bytes, escape) {
    .var packed = List()
    .var i = 0
    .while (i < bytes.size()) {
        .var value = bytes.get(i)
        .var run = 1
        .while (i + run < bytes.size() && bytes.get(i + run) == value && run < PETSCII_RLE_MAX_RUN) {
            .eval run++
        }
        .if (run >= PETSCII_RLE_MIN_RUN) {
            .eval packed.add(escape, run, value)
        } else {
            .for (var j = 0; j < run; j++) .eval packed.add(value)
        }
        .eval i = i + run
    }
    .eval packed.add(escape, 0)
    .return packed
}

.var petsciiStripBytes = petsciiBuildStrip()

.const PETSCII_SETTLED_CAPTION = "P L U S"
.const PETSCII_TRAVEL_CAPTION = "TOM3000"
.const PETSCII_REVERSE_BIT = $80
.assert "Both captions must have equal length", PETSCII_SETTLED_CAPTION.size() == PETSCII_TRAVEL_CAPTION.size(), true

.const PETSCII_SHIFTED_SPACE = 96

.function petsciiCodeShowsCharacter(code, character) {
    .var plain = code & ($ff - PETSCII_REVERSE_BIT)
    .if (character == ' ') .return plain == PETSCII_SPACE || plain == PETSCII_SHIFTED_SPACE
    .return plain == petsciiScreenCode(character)
}

.function petsciiFindCaption(bytes, caption) {
    .var screenSize = bytes.size() / 2
    .for (var start = 0; start <= screenSize - caption.size(); start++) {
        .var matches = true
        .for (var i = 0; i < caption.size() && matches; i++) {
            .if (!petsciiCodeShowsCharacter(bytes.get(start + i), caption.charAt(i))) .eval matches = false
        }
        .if (matches) .return start
    }
    .error "Caption " + caption + " not found in the strip"
}

.const PETSCII_CAPTION_STRIP_OFFSET = petsciiFindCaption(petsciiStripBytes, PETSCII_SETTLED_CAPTION)
.var petsciiSettledCaptionCodes = List()
.for (var i = 0; i < PETSCII_SETTLED_CAPTION.size(); i++) {
    .var original = petsciiStripBytes.get(PETSCII_CAPTION_STRIP_OFFSET + i)
    .eval petsciiSettledCaptionCodes.add(original)
    .eval petsciiStripBytes.set(PETSCII_CAPTION_STRIP_OFFSET + i, (original & PETSCII_REVERSE_BIT) | petsciiScreenCode(PETSCII_TRAVEL_CAPTION.charAt(i)))
}
.const PETSCII_STRIP_ROWS = petsciiStripBytes.size() / (2 * PETSCII_SCREEN_WIDTH)
.const PETSCII_STRIP_COLORS = PETSCII_STRIP + PETSCII_STRIP_ROWS * PETSCII_SCREEN_WIDTH
.const PETSCII_LAST_TOP_ROW = PETSCII_STRIP_ROWS - PETSCII_SCREEN_ROWS
.const PETSCII_CAPTION_SCREEN_OFFSET = PETSCII_CAPTION_STRIP_OFFSET - PETSCII_LAST_TOP_ROW * PETSCII_SCREEN_WIDTH
.const PETSCII_RLE_ESCAPE = petsciiUnusedByte(petsciiStripBytes)
.var petsciiPacked = petsciiCompress(petsciiStripBytes, PETSCII_RLE_ESCAPE)

.assert "Strip must end below the first screen buffer", PETSCII_STRIP + petsciiStripBytes.size() <= PETSCII_SCREEN_A, true
.assert "Strip must be taller than one screen", PETSCII_LAST_TOP_ROW > 0, true
.assert "Every tree must be revealed before the scroll stops", petsciiTrees.rows.size() == 0 || petsciiTrees.rows.get(petsciiTrees.rows.size() - 1) - PETSCII_TREE_REVEAL_SCREEN_ROW < PETSCII_LAST_TOP_ROW, true

.macro PetsciiCopyKilobyte() {
    copy:
            ldy #4
    copy_page:
            ldx #0
    copy_byte:
    source:
            lda $ffff,x
    target:
            sta $ffff,x
            inx
            bne copy_byte
            inc source + 2
            inc target + 2
            dey
            bne copy_page
            rts
}

.macro PetsciiScroll() {
    run:
            lda #0
            sta $d011
            sta active
            jsr unpack_strip
            lda #BLACK
            sta $d020
            sta $d021
            lda #$08
            sta $d016
            lda $dd00
            and #%11111100
            ora #PETSCII_VIC_BANK_BITS
            sta $dd00

            lda #<PETSCII_STRIP
            sta fill_source
            lda #>PETSCII_STRIP
            sta fill_source + 1
            lda #<PETSCII_STRIP_COLORS
            sta color_source
            lda #>PETSCII_STRIP_COLORS
            sta color_source + 1
            lda #0
            sta top_row
            lda #1
            sta showing_screen_b
            jsr fill_hidden_screen
            lda #0
            sta showing_screen_b
            jsr fill_hidden_screen
            jsr copy_colors

            lda #PETSCII_D018_A
            sta $d018
            lda #7
            sta fine_scroll
            ora #PETSCII_D011_TEXT_24_ROWS
            sta $d011
            lda #PETSCII_FRAMES_PER_PIXEL
            sta frames_until_pixel
            lda #0
            sta fill_requested
            lda #1
            sta active
    wait_for_fill_request:
            lda active
            beq scroll_finished
            lda fill_requested
            beq wait_for_fill_request
            lda #0
            sta fill_requested
            jsr fill_hidden_screen
            jmp wait_for_fill_request
    scroll_finished:
            ldy showing_screen_b
            lda visible_screen_pages,y
            clc
            adc #>PETSCII_CAPTION_SCREEN_OFFSET
            sta caption_write + 2
            lda #<PETSCII_CAPTION_SCREEN_OFFSET
            sta caption_write + 1
            ldx #petsciiSettledCaptionCodes.size() - 1
    restore_caption:
            lda settled_caption,x
    caption_write:
            sta $ffff,x
            dex
            bpl restore_caption

            ldx #0
    type_next_char:
            stx typed_index
            lda typed_delays,x
            jsr wait_frames
            ldx typed_index
            ldy showing_screen_b
            lda visible_screen_pages,y
            clc
            adc typed_offsets_high,x
            sta typed_char_write + 2
            lda typed_offsets_low,x
            sta typed_char_write + 1
            sta typed_color_write + 1
            lda #>PETSCII_COLOR_RAM
            clc
            adc typed_offsets_high,x
            sta typed_color_write + 2
            lda typed_chars,x
    typed_char_write:
            sta $ffff
            lda typed_colors,x
    typed_color_write:
            sta $ffff
            inx
            cpx #petsciiTyped.chars.size()
            bne type_next_char
            rts

    wait_frames:
            sta frames_to_wait
    wait_next_frame:
            lda frame_counter
    wait_frame_tick:
            cmp frame_counter
            beq wait_frame_tick
            dec frames_to_wait
            bne wait_next_frame
            rts

    tick:
            inc frame_counter
            lda active
            beq tick_done
            jsr reveal_trees
            dec frames_until_pixel
            bne tick_done
            lda #PETSCII_FRAMES_PER_PIXEL
            sta frames_until_pixel
            lda fine_scroll
            beq hard_scroll
            dec fine_scroll
            lda fine_scroll
            ora #PETSCII_D011_TEXT_24_ROWS
            sta $d011
    tick_done:
            rts

    hard_scroll:
            lda hidden_screen_ready
            bne show_hidden_screen
            lda #1
            sta frames_until_pixel
            rts
    show_hidden_screen:
            lda #7
            sta fine_scroll
            ora #PETSCII_D011_TEXT_24_ROWS
            sta $d011
            lda showing_screen_b
            eor #1
            sta showing_screen_b
            tax
            lda d018_values,x
            sta $d018
            clc
            lda color_source
            adc #PETSCII_SCREEN_WIDTH
            sta color_source
            bcc color_source_ready
            inc color_source + 1
    color_source_ready:
            jsr copy_colors
            lda #0
            sta hidden_screen_ready
            inc top_row
            lda top_row
            cmp #PETSCII_LAST_TOP_ROW
            beq stop_scrolling
            lda #1
            sta fill_requested
            rts
    stop_scrolling:
            lda #0
            sta active
            rts

    reveal_trees:
            lda tree_fading
            beq maybe_start_tree
            dec tree_fade_timer
            bne trees_done
            lda #PETSCII_TREE_FADE_FRAMES
            sta tree_fade_timer
            inc tree_fade_step
            ldy tree_fade_step
            cpy #petsciiTreeFadeColors.size()
            beq finish_tree_fade
            lda tree_fade_colors,y
            jmp paint_tree_color
    finish_tree_fade:
            lda #0
            sta tree_fading
            ldx fading_tree
            lda tree_colors,x
            jmp paint_tree_color

    maybe_start_tree:
            lda tree_gap_timer
            beq check_next_tree
            dec tree_gap_timer
            rts
    check_next_tree:
            ldx next_tree
            cpx #petsciiTrees.rows.size()
            beq trees_done
            lda hidden_screen_ready
            beq trees_done
            lda top_row
            clc
            adc #PETSCII_TREE_REVEAL_SCREEN_ROW
            cmp tree_rows,x
            bcc trees_done
            stx fading_tree
            inc next_tree
            lda #1
            sta tree_fading
            lda #0
            sta tree_fade_step
            lda #PETSCII_TREE_FADE_FRAMES
            sta tree_fade_timer
            lda #PETSCII_TREE_GAP_FRAMES
            sta tree_gap_timer
            jsr paint_tree_char
            lda tree_fade_colors
            jmp paint_tree_color
    trees_done:
            rts

    paint_tree_char:
            ldx fading_tree
            lda tree_strip_low,x
            sta cell_write + 1
            lda tree_strip_high,x
            sta cell_write + 2
            lda #PETSCII_TREE
            jsr write_cell
            jsr tree_screen_row
            cmp #PETSCII_SCREEN_ROWS
            bcs paint_hidden_tree
            ldy showing_screen_b
            ldx visible_screen_pages,y
            jsr point_at_tree_cell
            lda #PETSCII_TREE
            jsr write_cell
    paint_hidden_tree:
            jsr tree_screen_row
            sec
            sbc #1
            cmp #PETSCII_SCREEN_ROWS
            bcs tree_char_painted
            ldy showing_screen_b
            ldx hidden_screen_pages,y
            jsr point_at_tree_cell
            lda #PETSCII_TREE
            jsr write_cell
    tree_char_painted:
            rts

    paint_tree_color:
            sta tree_color
            ldx fading_tree
            lda tree_strip_low,x
            clc
            adc #<(PETSCII_STRIP_COLORS - PETSCII_STRIP)
            sta cell_write + 1
            lda tree_strip_high,x
            adc #>(PETSCII_STRIP_COLORS - PETSCII_STRIP)
            sta cell_write + 2
            lda tree_color
            jsr write_cell
            jsr tree_screen_row
            cmp #PETSCII_SCREEN_ROWS
            bcs tree_color_painted
            ldx #>PETSCII_COLOR_RAM
            jsr point_at_tree_cell
            lda tree_color
            jsr write_cell
    tree_color_painted:
            rts

    tree_screen_row:
            ldx fading_tree
            lda tree_rows,x
            sec
            sbc top_row
            rts

    point_at_tree_cell:
            stx cell_page
            tay
            ldx fading_tree
            lda row_offsets_low,y
            clc
            adc tree_columns,x
            sta cell_write + 1
            lda row_offsets_high,y
            adc cell_page
            sta cell_write + 2
            rts

    write_cell:
    cell_write:
            sta $ffff
            rts

    fill_hidden_screen:
            lda fill_source
            sta screen_copy.source + 1
            lda fill_source + 1
            sta screen_copy.source + 2
            lda #0
            sta screen_copy.target + 1
            ldx showing_screen_b
            lda hidden_screen_pages,x
            sta screen_copy.target + 2
            jsr screen_copy.copy
            clc
            lda fill_source
            adc #PETSCII_SCREEN_WIDTH
            sta fill_source
            bcc fill_source_ready
            inc fill_source + 1
    fill_source_ready:
            lda #1
            sta hidden_screen_ready
            rts

    copy_colors:
            lda color_source
            sta color_copy.source + 1
            lda color_source + 1
            sta color_copy.source + 2
            lda #<PETSCII_COLOR_RAM
            sta color_copy.target + 1
            lda #>PETSCII_COLOR_RAM
            sta color_copy.target + 2
            jmp color_copy.copy

    unpack_strip:
            lda #<packed_strip
            sta read_packed + 1
            lda #>packed_strip
            sta read_packed + 2
            lda #<PETSCII_STRIP
            sta write_unpacked + 1
            lda #>PETSCII_STRIP
            sta write_unpacked + 2
    unpack_next:
            jsr next_packed_byte
            cmp #PETSCII_RLE_ESCAPE
            bne unpack_literal
            jsr next_packed_byte
            beq unpack_done
            tax
            jsr next_packed_byte
    unpack_run:
            jsr put_unpacked_byte
            dex
            bne unpack_run
            jmp unpack_next
    unpack_literal:
            jsr put_unpacked_byte
            jmp unpack_next
    unpack_done:
            rts

    next_packed_byte:
    read_packed:
            lda $ffff
            inc read_packed + 1
            bne packed_byte_read
            inc read_packed + 2
    packed_byte_read:
            cmp #0
            rts

    put_unpacked_byte:
    write_unpacked:
            sta $ffff
            inc write_unpacked + 1
            bne unpacked_byte_written
            inc write_unpacked + 2
    unpacked_byte_written:
            rts

    screen_copy: PetsciiCopyKilobyte()
    color_copy: PetsciiCopyKilobyte()

    active:              .byte 0
    fill_requested:      .byte 0
    hidden_screen_ready: .byte 0
    showing_screen_b:    .byte 0
    fine_scroll:         .byte 0
    frames_until_pixel:  .byte 0
    top_row:             .byte 0
    fill_source:         .word 0
    next_tree:           .byte 0
    fading_tree:         .byte 0
    tree_fading:         .byte 0
    tree_fade_step:      .byte 0
    tree_fade_timer:     .byte 0
    tree_gap_timer:      .byte 0
    tree_color:          .byte 0
    cell_page:           .byte 0
    frame_counter:       .byte 0
    frames_to_wait:      .byte 0
    typed_index:         .byte 0
    color_source:        .word 0

    d018_values:
            .byte PETSCII_D018_A, PETSCII_D018_B
    hidden_screen_pages:
            .byte >PETSCII_SCREEN_B, >PETSCII_SCREEN_A
    visible_screen_pages:
            .byte >PETSCII_SCREEN_A, >PETSCII_SCREEN_B
    row_offsets_low:
            .fill PETSCII_SCREEN_ROWS, <(i * PETSCII_SCREEN_WIDTH)
    row_offsets_high:
            .fill PETSCII_SCREEN_ROWS, >(i * PETSCII_SCREEN_WIDTH)
    tree_fade_colors:
            .fill petsciiTreeFadeColors.size(), petsciiTreeFadeColors.get(i)
    tree_rows:
            .fill petsciiTrees.rows.size(), petsciiTrees.rows.get(i)
    tree_columns:
            .fill petsciiTrees.rows.size(), petsciiTrees.columns.get(i)
    tree_colors:
            .fill petsciiTrees.rows.size(), petsciiTrees.colors.get(i)
    tree_strip_low:
            .fill petsciiTrees.rows.size(), <(PETSCII_STRIP + petsciiTrees.rows.get(i) * PETSCII_SCREEN_WIDTH + petsciiTrees.columns.get(i))
    tree_strip_high:
            .fill petsciiTrees.rows.size(), >(PETSCII_STRIP + petsciiTrees.rows.get(i) * PETSCII_SCREEN_WIDTH + petsciiTrees.columns.get(i))
    settled_caption:
            .fill petsciiSettledCaptionCodes.size(), petsciiSettledCaptionCodes.get(i)
    typed_offsets_low:
            .fill petsciiTyped.chars.size(), <petsciiTyped.offsets.get(i)
    typed_offsets_high:
            .fill petsciiTyped.chars.size(), >petsciiTyped.offsets.get(i)
    typed_chars:
            .fill petsciiTyped.chars.size(), petsciiTyped.chars.get(i)
    typed_colors:
            .fill petsciiTyped.chars.size(), petsciiTyped.colors.get(i)
    typed_delays:
            .fill petsciiTyped.chars.size(), petsciiTyped.delays.get(i)

    packed_strip:
            .fill petsciiPacked.size(), petsciiPacked.get(i)
}
