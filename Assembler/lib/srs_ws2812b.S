### srs_ws2812b.S
### weigu.lu
### Here we collect subroutines to use WS2812b (Neopixel) RGB LEDs

### - ws2812b_send        - Send color information from a table to a number of LEDs

#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine ws2812b_send
   Parameter a0 = Number of the state machine (0-11)
   Parameter a1 = Number of LEDs (counter)
   Parameter a2 = Address of table with 5 LED values with the format 0xGGRRBB00
   Send color information from a table to a number of LEDs.
   We need the address of the PIOx_TXFn register, so we calculate the PIOx offset and
   the SMn offset which is for this register not the same as for the other SMn register.
   The offset between the PIOx_TXFn register is only 4 byte. Then we load the words in a
   loop from a table and pass them to the state machine FIFO. */
        .global ws2812b_send        # Make visible to linker (if needed)
ws2812b_send:   m_push_ra_a0___a5
                mv a4, a1           # Save counter to a4
                mv a5, a2           # Save table address to a5
                jal pio_smx_calc_piox_smn # Calculate PIOx (a1) and SMn (a2)
                mv a3, a2
                jal pio_smx_calc_offsets # Calculate offsets PIOx in a1, SMn in a2
                slli a3, a3, 2      # SMn*4 = Offset to TXF0
                li a2, PIO0_TXF0    # Load PIO0_TXF0 base
                add a2, a2, a1      # Add the PIOx offset
                add a2, a2, a3      # Add the SMn offset: Address PIOxTXFn
                slli a3, a4, 5      # Calculate delay time from LED number (nr*32µs)
ws2812b_s_loop: lw a0, 0(a5)        # Load from table
                sw a0, 0(a2)        # Push to FIFO
                addi a5, a5, 4      # Increment table pointer
                addi a4, a4, -1     # Decrement counter
                bnez a4, ws2812b_s_loop
                mv a0, a3           # Kill some time
                addi a0, a0, 80     # Add 80µs reset time
                jal delay_us_t0
                m_pop_ra_a0___a5
                ret

        .section .data.ws2812b, "aw" # "aw" means Allocatable and Writable
        .balign 4
        # 0xGGRRBB00
        # GRB0 PB1 (red), POT2 (green), POT1 (red), POT0 (yellow), PB0 (yellow)
ws2812b_x5:
        .word   0x00330000, 0x33000000, 0x00330000, 0x33330000, 0x33330000
ws2812b_x5_off:
        .word   0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x00000000

        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4

