SECTIONS
{
  .text 0x100 : { *(.text) *(.data) *(.rdata) }
  /DISCARD/ : { *(.bss) *(.idata*) *(.drectve) *(.comment) *(.edata) *(.reloc) }
}
