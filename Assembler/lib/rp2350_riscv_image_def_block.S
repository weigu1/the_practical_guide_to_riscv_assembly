### rp2350_definitions.S
### weigu.lu
###
### RP2350 Image Definition Block
### This block is required for the RP2350 to recognize the binary as a valid
### RISC-V executable. It must appear within the first 4 KB of the image.
### RP2350 data sheet: 5.9.1. Blocks and block loops
### 5.9.3. Image definition items, 5.9.3.4. ENTRY_POINT item
        .balign 8        # Align to 8-byte boundary (required for RP2350 image header)
        .word 0xffffded3 # Header magic number (identifies the image)
        .word 0x11010142 # Item 0 flags: 0b0001 0001 0000 0001 0000 0100 0010
                         # IMAGE_TYPE_EXE, EXE_SECURITY_UNSPECIFIED,
                         # EXE_CPU_RISC,  EXE_CHIP_RP2350
        .word 0x00000344 # Item 1: Block size = 3,
                         # Block type = PICOBIN_BLOCK_ITEM_1BS_ENTRY_POINT
        .word _start     # Item 2: Initial PC (runtime) address (aka entry point)
        .word __stack_top # Item 3: Initial SP address (aka stack pointer)
        .word 0x000004ff # Item 4: Optional SP limit address (aka stack limit)
        .word 0x00000000 # Link: Single block loop has 0 items
        .word 0xab123579 # Footer magic number
