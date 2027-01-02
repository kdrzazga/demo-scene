.filenamespace anniversary

.const KEYBOARD_ROWS = $dc00
.const KEYBOARD_COLUMNS = $dc01
.const CONTROL_KEY_ROW = %01111111
.const CONTROL_KEY = %00000100
.const LEFT_SHIFT_ROW = %11111101
.const LEFT_SHIFT_KEY = %10000000
.const RIGHT_SHIFT_ROW = %10111111
.const RIGHT_SHIFT_KEY = %00010000
.const C_KEY_ROW = %11111011
.const M_KEY_ROW = %11101111
.const C_OR_M_KEY = %00010000
.const SHORTCUT_NONE = 0
.const SHORTCUT_CREDITS = 1
.const SHORTCUT_MATH = 2
.const STACK_TOP = $ff

checkShortcuts:
    lda #CONTROL_KEY_ROW
    sta KEYBOARD_ROWS
    lda KEYBOARD_COLUMNS
    and #CONTROL_KEY
    beq !modifierPressed+
    lda #LEFT_SHIFT_ROW
    sta KEYBOARD_ROWS
    lda KEYBOARD_COLUMNS
    and #LEFT_SHIFT_KEY
    beq !modifierPressed+
    lda #RIGHT_SHIFT_ROW
    sta KEYBOARD_ROWS
    lda KEYBOARD_COLUMNS
    and #RIGHT_SHIFT_KEY
    bne !noShortcut+
!modifierPressed:
    ldx #SHORTCUT_CREDITS
    lda #C_KEY_ROW
    sta KEYBOARD_ROWS
    lda KEYBOARD_COLUMNS
    and #C_OR_M_KEY
    beq !shortcutPressed+
    ldx #SHORTCUT_MATH
    lda #M_KEY_ROW
    sta KEYBOARD_ROWS
    lda KEYBOARD_COLUMNS
    and #C_OR_M_KEY
    beq !shortcutPressed+
!noShortcut:
    ldx #SHORTCUT_NONE
    stx heldShortcut
!keepPlaying:
    lda #CONTROL_KEY_ROW
    sta KEYBOARD_ROWS
    rts
!shortcutPressed:
    cpx heldShortcut
    beq !keepPlaying-
    stx heldShortcut
    dex
    stx startWithMath
    ldx #STACK_TOP
    txs
    jmp startAnniversary

heldShortcut: .byte SHORTCUT_NONE
