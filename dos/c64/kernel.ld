SECTIONS
{
  .text 0x0 : { *start.o(.text) *(.text) *(.rdata) *(.rdata$*) *(.data) . = ALIGN(16); }
  .bss : { __bss_start = .; *(.bss) *(COMMON) . = ALIGN(16); __bss_end = .; }
  /DISCARD/ : { *(.idata*) *(.drectve) *(.comment) *(.edata) *(.reloc) }
}
