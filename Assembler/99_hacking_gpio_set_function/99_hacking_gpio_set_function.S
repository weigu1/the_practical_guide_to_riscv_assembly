### Hacking a function setting GPIO for UART1 from SDK
### 99_hacking_gpio_set_function.S
### weigu.lu

        ### RP2350 Image Definition Block
        .balign 8        # Align to 8-byte boundary
        .word 0xffffded3 # Header magic number (identifies the image)
        .word 0x11010142 # Item 0 flags: 0b0001 0001 0000 0001 0000 0100 0010
        .word 0x00000344 # Item 1: Block size = 3,
        .word _start     # Item 2: Initial PC (runtime) address (aka entry point)
        .word __stack_top # Item 3: Initial SP address (aka stack pointer)
        .word 0x000004ff # Item 4: Optional SP limit address (aka stack limit)
        .word 0x00000000 # Link: Single block loop has 0 items
        .word 0xab123579 # Footer magic number

        .section .text              # Code section
        .global _start              # Makes the symbol '_start' visible to the linker

### Entry Point: _start
_start:         la sp, __stack_top  # Load the stack pointer with the top of the stack
                call main           # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # Safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
main:           li      a1,2        # Function 2
                li      a0,4        # GPIO nr 4 (TX)
                jal     gpio_set_function
                li      a1,2        # Function 2
                li      a0,5        # GPIO nr 5 (RX)
                jal     gpio_set_function
mainloop:       j mainloop          # jump mainloop forever

gpio_set_function:
                lui     a5,0x40038  # load PADS_BANK0_BASE address
                addi    a5,a5,4     # PADS_BANK0_BASE+4 = 0x40038004 (addr. GPIO0 PAD)
                sh2add  a5,a0,a5    # add GPIO nr*4 (shift 2) to PADS_BANK0_BASE+4
                lw      a4,0(a5)    # load  content of GPIO PAD reg. to a4 (mask)
                lui     a3,0x1      # 0x1000 atomic XOR on write (toggle)
                add     a3,a3,a5    # add atomic offset to GPIO PAD reg.
                xori    a4,a4,64    # toggle bit 6 input enable to prepare mask
                andi    a4,a4,192   # set bits in mask to 0 except OD and IE
                lui     a2,0x40028  # load IO_BANK0_BASE address
                sw      a4,0(a3)    # atomic XOR to GPIO PAD reg.
                sh3add  a0,a0,a2    # IO_BANK0_BASE addr. + GPIO nr*8 to a0
                lui     a4,0x3      # 0x3000 atomic bitmask clear on write
                add     a5,a5,a4    # add atomic clr bitmask to GPIO PAD reg.
                sw      a1,4(a0)    # Copy a1 (function 2) to GPIO_CTRL (offset +4)
                li      a4,256      # mask to clear ISO bit (bit 8)
                sw      a4,0(a5)    # clear ISO bit in GPIO PAD reg.
                ret

#gpio_set_function:
                # Set Input enable in Pad register
#                lui     a5,0x40038  # load PADS_BANK0_BASE address
#                addi    a5,a5,4     # PADS_BANK0_BASE+4 = 0x40038004 (addr. GPIO0 PAD)
#                sh2add  a5,a0,a5    # add GPIO nr*4 (shift 2) to PADS_BANK0_BASE+4
#                lw      a4,0(a5)    # load  content of GPIO PAD reg. to a4 (mask)
#                lui     a3,0x1      # 0x1000 atomic XOR on write (toggle)
#                add     a3,a3,a5    # add atomic offset to GPIO PAD reg.
#                xori    a4,a4,0x40  # toggle bit 6 input enable to prepare mask
#                andi    a4,a4,0xC0  # set bits in mask to 0 except OD and IE
#                sw      a4,0(a3)    # atomic XOR to GPIO PAD reg.
#                # Set function 2 in GPIO_CTRL register
#                lui     a2,0x40028  # load IO_BANK0_BASE address
#                sh3add  a0,a0,a2    # IO_BANK0_BASE addr. + GPIO nr*8 to a0
#                sw      a1,4(a0)    # atomic CLR mask (a1) to GPIO_CTRL (offset +4)
#                # Clr ISO bit in GPIO PAD register
#                lui     a4,0x3      # 0x3000 atomic bitmask clear on write
#                add     a5,a5,a4    # add atomic clr bitmask to GPIO PAD reg.
#                li      a4,0x100    # mask to clear ISO bit (bit 8)
#                sw      a4,0(a5)    # clear ISO bit in GPIO PAD reg.
#                ret

