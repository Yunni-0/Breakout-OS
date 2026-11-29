MEMORY
{
  ROM : ORIGIN = 0x8000, LENGTH = 10240
}

SECTIONS
{
  .text :
  {
    #. = 0x8000
    *(.text)
  } > ROM
  .rodata :
  {
    *(.rodata)
  } > ROM
}

OUTPUT_FORMAT(binary)
OUTPUT_ARCH(i386)
OUTPUT(main.bin)