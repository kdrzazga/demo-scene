.const GREETING_LETTERS = 14
.const GREETING_FIRST_WORD_LETTERS = 5
.const GREETING_LETTER_ROWS = 6
.const GREETING_ROM_CHARS = 64
.const GREETING_CHARSET_SIZE = 1000

.macro GreetingLetters() {
greetingRows:
    .byte $05, $05, $05, $05, $05, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d
greetingColumns:
    .byte $09, $0e, $12, $16, $1a, $03, $06, $09, $0d, $0f, $14, $17, $1c, $20
greetingWidths:
    .byte $05, $04, $04, $04, $05, $03, $03, $04, $02, $05, $03, $05, $04, $05
greetingColors:
    .byte $02, $00, $04, $04, $02, $04, $05, $04, $06, $00, $06, $02, $02, $00
greetingMapsLow:
    .byte <greetingMapM, <greetingMapE, <greetingMapR, <greetingMapR, <greetingMapY, <greetingMapC, <greetingMapH, <greetingMapR, <greetingMapI, <greetingMapS, <greetingMapT, <greetingMapM, <greetingMapA, <greetingMapS
greetingMapsHigh:
    .byte >greetingMapM, >greetingMapE, >greetingMapR, >greetingMapR, >greetingMapY, >greetingMapC, >greetingMapH, >greetingMapR, >greetingMapI, >greetingMapS, >greetingMapT, >greetingMapM, >greetingMapA, >greetingMapS
greetingMapM:
    .byte $20, $20, $20, $20, $20
    .byte $40, $41, $42, $43, $44
    .byte $45, $46, $46, $46, $47
    .byte $48, $49, $4a, $4b, $4c
    .byte $20, $4d, $20, $4e, $20
    .byte $20, $20, $20, $20, $20
greetingMapE:
    .byte $20, $20, $20, $20
    .byte $4f, $50, $51, $20
    .byte $52, $53, $54, $55
    .byte $56, $57, $58, $20
    .byte $59, $5a, $5b, $20
    .byte $20, $20, $20, $20
greetingMapR:
    .byte $5c, $20, $20, $20
    .byte $5d, $5e, $5f, $20
    .byte $60, $61, $62, $20
    .byte $63, $64, $65, $20
    .byte $66, $67, $68, $69
    .byte $20, $6a, $20, $20
greetingMapY:
    .byte $20, $20, $6b, $20, $20
    .byte $6c, $6d, $6e, $6f, $70
    .byte $71, $72, $46, $73, $20
    .byte $74, $75, $76, $77, $20
    .byte $78, $79, $7a, $20, $20
    .byte $20, $20, $20, $20, $20
greetingMapC:
    .byte $20, $20, $20
    .byte $7b, $7c, $7d
    .byte $7e, $7f, $80
    .byte $81, $82, $20
    .byte $83, $84, $85
    .byte $20, $20, $20
greetingMapH:
    .byte $86, $20, $20
    .byte $46, $87, $88
    .byte $89, $8a, $8b
    .byte $8c, $8d, $8e
    .byte $20, $20, $20
    .byte $20, $20, $20
greetingMapI:
    .byte $6b, $20
    .byte $8f, $90
    .byte $91, $92
    .byte $93, $94
    .byte $20, $20
    .byte $20, $20
greetingMapS:
    .byte $20, $20, $20, $20, $20
    .byte $20, $95, $96, $97, $98
    .byte $99, $9a, $9b, $20, $20
    .byte $9c, $9d, $9e, $9f, $a0
    .byte $a1, $a2, $a3, $20, $20
    .byte $20, $20, $20, $20, $20
greetingMapT:
    .byte $a4, $20, $20
    .byte $a5, $a6, $a7
    .byte $a8, $a9, $aa
    .byte $ab, $ac, $20
    .byte $ad, $ae, $20
    .byte $20, $20, $20
greetingMapA:
    .byte $20, $20, $20, $20
    .byte $af, $b0, $20, $20
    .byte $b1, $b2, $b3, $b4
    .byte $b5, $b6, $b7, $b8
    .byte $b9, $ba, $bb, $bc
    .byte $20, $20, $20, $20
}

.macro GreetingCharset() {
    .byte $00, $00, $00, $00, $00, $ff, $ff, $7f, $00, $00, $00, $00, $00, $80, $ff, $ff
    .byte $00, $00, $00, $00, $00, $00, $ff, $ff, $00, $00, $00, $00, $00, $00, $e0, $ff
    .byte $00, $00, $00, $00, $00, $00, $00, $f0, $7f, $3f, $3f, $3f, $1f, $1f, $0f, $0f
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $f0, $f0, $e0, $e0, $e0, $e0, $c0
    .byte $0f, $07, $07, $03, $03, $03, $01, $01, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fe
    .byte $ff, $ff, $ff, $df, $9f, $0e, $0c, $04, $ff, $ff, $ff, $bf, $3f, $1f, $1f, $0f
    .byte $c0, $c0, $c0, $c0, $80, $80, $80, $80, $fc, $fc, $f8, $70, $70, $20, $20, $00
    .byte $07, $07, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $01, $01, $01
    .byte $00, $00, $00, $c0, $f8, $ff, $ff, $ff, $00, $00, $00, $00, $00, $00, $f0, $fe
    .byte $03, $03, $03, $07, $07, $07, $0f, $0f, $ff, $ff, $ff, $ff, $ff, $f8, $f8, $fe
    .byte $ff, $ff, $ff, $f8, $80, $00, $00, $00, $c0, $f0, $80, $00, $00, $00, $00, $00
    .byte $0f, $0f, $1f, $1f, $1f, $3f, $3f, $3f, $ff, $ff, $ff, $ff, $fe, $f8, $c0, $f0
    .byte $80, $e0, $f0, $c0, $00, $00, $00, $00, $7f, $7f, $7f, $ff, $ff, $ff, $00, $00
    .byte $fc, $ff, $ff, $ff, $ff, $c0, $00, $00, $00, $00, $c0, $f0, $f8, $00, $00, $00
    .byte $00, $00, $00, $00, $00, $00, $00, $c0, $f0, $7e, $7f, $7f, $7f, $3f, $3f, $3f
    .byte $00, $00, $80, $f0, $fc, $ff, $3f, $0f, $00, $00, $00, $00, $00, $00, $e0, $f8
    .byte $3f, $1f, $1f, $1f, $0f, $0f, $0f, $0f, $8f, $9f, $bf, $ff, $ff, $ff, $fc, $f0
    .byte $fe, $fc, $f8, $f0, $c0, $00, $00, $00, $07, $07, $07, $07, $03, $03, $03, $01
    .byte $f8, $fc, $ff, $ff, $ff, $ff, $ff, $ff, $00, $00, $00, $80, $c0, $e0, $f0, $fc
    .byte $01, $01, $01, $00, $00, $00, $00, $00, $ff, $fe, $fc, $fc, $f8, $f8, $f0, $70
    .byte $fe, $ff, $0f, $01, $00, $00, $00, $00, $00, $00, $80, $80, $00, $00, $00, $00
    .byte $60, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $01
    .byte $00, $0f, $0f, $0f, $07, $07, $03, $03, $00, $e0, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $01, $03, $c3, $c3, $e3, $e7, $f7, $f7, $80, $f0, $fc, $ff, $ff, $ff, $ff, $ff
    .byte $00, $00, $00, $80, $e0, $c0, $c0, $80, $03, $01, $01, $00, $00, $00, $00, $00
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $7f, $7f, $ff, $ff, $fe, $fc, $fc, $f8, $f0, $f0
    .byte $00, $00, $00, $f0, $ff, $ff, $ff, $ff, $3f, $3f, $3f, $1f, $df, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $fe, $fe, $e0, $e0, $c0, $80, $80, $00, $00, $00
    .byte $ff, $7f, $7f, $7f, $7f, $7f, $00, $00, $ff, $ff, $ff, $ff, $ff, $ff, $00, $00
    .byte $fc, $f8, $f8, $f0, $e0, $e0, $40, $00, $00, $00, $00, $e0, $ff, $ff, $7f, $7f
    .byte $00, $00, $00, $00, $e0, $ff, $ff, $ff, $00, $00, $00, $00, $00, $e0, $f0, $e0
    .byte $7f, $7f, $7f, $7f, $7f, $3f, $3f, $3f, $ff, $fc, $f0, $c0, $00, $00, $00, $00
    .byte $80, $00, $00, $00, $00, $00, $00, $00, $3f, $3f, $3f, $3f, $1f, $1f, $1f, $1f
    .byte $00, $00, $00, $00, $00, $c0, $f0, $fc, $1f, $1f, $1f, $0f, $0f, $0f, $00, $00
    .byte $ff, $ff, $ff, $ff, $fc, $00, $00, $00, $00, $c0, $f0, $f0, $00, $00, $00, $00
    .byte $00, $00, $00, $00, $00, $00, $00, $f8, $d8, $de, $df, $df, $8f, $8f, $ef, $ff
    .byte $00, $00, $80, $80, $c0, $c0, $e0, $e0, $ff, $ff, $7f, $7f, $7f, $7f, $7f, $7f
    .byte $ff, $ff, $ff, $ff, $ff, $df, $8f, $8f, $f0, $f0, $f8, $f8, $fc, $fc, $fc, $fc
    .byte $7f, $7f, $7f, $7f, $7f, $00, $00, $00, $cf, $e7, $e7, $f7, $f3, $03, $00, $00
    .byte $fc, $fc, $fc, $f0, $c0, $00, $00, $00, $01, $01, $03, $03, $03, $07, $07, $07
    .byte $00, $80, $80, $80, $80, $c0, $c0, $c0, $0f, $0f, $0f, $1f, $1f, $1f, $3f, $3f
    .byte $c0, $e0, $e0, $e0, $e0, $f0, $f0, $f0, $3f, $7f, $7f, $7f, $ff, $fc, $60, $00
    .byte $f0, $f8, $f8, $e0, $00, $00, $00, $00, $00, $00, $00, $00, $00, $01, $07, $0f
    .byte $02, $0f, $1f, $3f, $ff, $ff, $ff, $ff, $00, $80, $f0, $fe, $ff, $ff, $ff, $ff
    .byte $00, $00, $00, $00, $80, $f0, $fc, $00, $00, $00, $00, $03, $07, $0f, $3f, $7f
    .byte $1f, $7f, $ff, $ff, $ff, $ff, $ff, $ff, $fe, $c0, $80, $80, $00, $00, $80, $f0
    .byte $0f, $00, $00, $00, $00, $00, $00, $00, $ff, $7f, $03, $00, $00, $00, $01, $07
    .byte $fe, $ff, $ff, $1f, $1f, $7f, $ff, $ff, $00, $c0, $f8, $ff, $ff, $ff, $f8, $c0
    .byte $00, $00, $00, $00, $c0, $00, $00, $00, $00, $00, $01, $07, $1f, $7e, $b0, $00
    .byte $1f, $7f, $ff, $f8, $c0, $00, $00, $00, $fe, $f0, $00, $00, $00, $00, $00, $00
    .byte $00, $00, $00, $00, $00, $00, $30, $3c, $3f, $3f, $3f, $7f, $7f, $7f, $7f, $7f
    .byte $00, $c0, $f8, $fe, $ff, $ff, $ff, $ff, $00, $00, $00, $00, $80, $e0, $f8, $fe
    .byte $7f, $ff, $ff, $f0, $01, $01, $03, $03, $ff, $fe, $f0, $f0, $f0, $f0, $f8, $f8
    .byte $f0, $00, $00, $00, $00, $00, $00, $00, $03, $07, $07, $0f, $0f, $1f, $1f, $3f
    .byte $f8, $f8, $fc, $fc, $fc, $fc, $fe, $fe, $3f, $07, $00, $00, $00, $00, $00, $00
    .byte $fe, $fe, $7f, $07, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $f0, $7f
    .byte $00, $00, $00, $00, $00, $00, $00, $fc, $7f, $3f, $3f, $3f, $1f, $1f, $1f, $0f
    .byte $ff, $ff, $ff, $ff, $f8, $f8, $f8, $fc, $ff, $ff, $ff, $3f, $3f, $3f, $1f, $1f
    .byte $00, $f8, $f8, $f8, $f8, $f8, $f0, $f0, $0f, $07, $07, $07, $03, $03, $01, $01
    .byte $fc, $fc, $ff, $ff, $ff, $fe, $fe, $fe, $3f, $ff, $ff, $ff, $c7, $07, $03, $03
    .byte $f0, $f0, $f0, $f0, $f0, $f0, $f0, $f0, $01, $00, $00, $00, $00, $00, $00, $00
    .byte $fe, $fe, $fc, $fc, $7c, $7c, $30, $00, $03, $03, $01, $01, $01, $00, $00, $00
    .byte $e0, $e0, $e0, $e0, $e0, $c0, $00, $00
}
