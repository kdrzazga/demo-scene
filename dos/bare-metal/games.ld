SECTIONS
{
  .text 0x0 : { *(.text) *(.data) *(.rdata) . = ALIGN(16); }
  /DISCARD/ : { *(.bss) *(.idata*) *(.drectve) *(.comment) *(.edata) *(.reloc) }
}
