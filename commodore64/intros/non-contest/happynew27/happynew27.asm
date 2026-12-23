.const PACKED_HEADER_SIZE = 4
.var packedFile = LoadBinary("happynew27.packed")
.const LOAD_ADDRESS = packedFile.uget(0) + packedFile.uget(1) * 256
.const ENTRY = packedFile.uget(2) + packedFile.uget(3) * 256
.const PACKED_SIZE = packedFile.getSize() - PACKED_HEADER_SIZE
.const PACKED_TARGET = $10000 - PACKED_SIZE

.const PROCESSOR_PORT = $01
.const ALL_RAM = $34
.const BASIC_KERNAL_AND_IO = $37
.const DECRUNCHER = $0334
.const DECRUNCHER_END = $0400
.const END_OF_DATA = 255
.const target = $f7
.const matchSource = $f9
.const matchLength = $fb
.const bitBuffer = $fc
.const offsetHigh = $fd

BasicUpstart2(start)
start:
    sei
    lda #ALL_RAM
    sta PROCESSOR_PORT
    ldx #0
copyDecruncher:
    lda decruncherData,x
    sta DECRUNCHER,x
    inx
    cpx #decruncherEnd - decrunch
    bne copyDecruncher
copyPacked:
    lda copyFrom: packedData
    sta copyTo: PACKED_TARGET
    inc copyFrom
    bne sourceAdvanced
    inc copyFrom + 1
sourceAdvanced:
    inc copyTo
    bne copyPacked
    inc copyTo + 1
    bne copyPacked
    jmp decrunch

decruncherData:
.pseudopc DECRUNCHER {
decrunch:
    lda #<LOAD_ADDRESS
    sta target
    lda #>LOAD_ADDRESS
    sta target + 1
    lda #$80
    sta bitBuffer
nextItem:
    jsr readBit
    bcs copyMatch
    jsr readByte
    ldy #0
    sta (target),y
    inc target
    bne nextItem
    inc target + 1
    bne nextItem
copyMatch:
    jsr readGamma
    sta matchLength
    jsr readGamma
    cmp #END_OF_DATA
    beq decrunched
    sta offsetHigh
    jsr readByte
    eor #$ff
    clc
    adc target
    sta matchSource
    lda target + 1
    adc #0
    sec
    sbc offsetHigh
    sta matchSource + 1
    ldy #0
    ldx matchLength
    inx
copyMatchByte:
    lda (matchSource),y
    sta (target),y
    iny
    dex
    bne copyMatchByte
    sec
    lda target
    adc matchLength
    sta target
    bcc nextItem
    inc target + 1
    bne nextItem
decrunched:
    lda #BASIC_KERNAL_AND_IO
    sta PROCESSOR_PORT
    cli
    jmp ENTRY

readGamma:
    lda #1
readGammaBit:
    jsr readBit
    bcc gammaRead
    jsr readBit
    rol
    bne readGammaBit
gammaRead:
    rts

readBit:
    asl bitBuffer
    bne bitRead
    pha
    jsr readByte
    rol
    sta bitBuffer
    pla
bitRead:
    rts

readByte:
    lda packedPointer: PACKED_TARGET
    inc packedPointer
    bne byteRead
    inc packedPointer + 1
byteRead:
    rts
decruncherEnd:
}
.assert "Decruncher must fit into the cassette buffer", decruncherEnd <= DECRUNCHER_END, true

packedData:
    .fill PACKED_SIZE, packedFile.get(i + PACKED_HEADER_SIZE)
.assert "Packed data must load below its decrunching position", * <= PACKED_TARGET, true

.disk [filename="happynew27-single.d64", name="HAPPY NEW 2027", id="27"] {
    [name="HAPPYNEW27", type="prg", segments="Default"],
}
