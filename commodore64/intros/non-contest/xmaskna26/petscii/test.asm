#import "petscii_scroll.asm"

.const IRQ_LINE = 250
.const KERNAL_IRQ_RETURN = $ea81

BasicUpstart2(start)

start:
        sei
        lda #$7f
        sta $dc0d
        lda $dc0d
        lda #<irq
        sta $0314
        lda #>irq
        sta $0315
        lda #IRQ_LINE
        sta $d012
        lda $d011
        and #%01111111
        sta $d011
        lda #1
        sta $d01a
        sta $d019
        cli
        jsr scroller.run
idle:
        jmp idle

irq:
        lda #1
        sta $d019
        jsr scroller.tick
        jmp KERNAL_IRQ_RETURN

scroller: PetsciiScroll()
