### Copying data with DMA (no cores involved)
### 10_dma_m2m.S
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 1000000
#define UART1_BAUDRATE 1000000

#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../data/wavetables_8_256_u.S"
#include "../lib/srs_math.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_clocks.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_uarts.S"
#include "../lib/srs_adc.S"
#include "../lib/srs_timers_pwm.S"
#include "../lib/srs_interrupts.S"
#include "../lib/srs_dma.S"

        ### Global constants
        .equ PIN_LED,           25  # Onboard LED (output)
        .equ DELAY_MS,         100  # Duration to play a note in ms
        .equ ALARM_US,           1  # 1us for RPT interrupt (DDS)

        .section .text              # Marks the start of the code section in memory
        .global _start              # Makes the symbol '_start' visible to the linker
        .balign 4
### Entry Point: _start
_start:         la sp, __stack_top  # Load the stack pointer with the top of the stack
                # Copy .data from Flash to RAM
                la a0, __data_load_addr # Source: .data in Flash (LMA)
                la a1, __data_start # Destination: .data in RAM (VMA)
                la a2, __data_end   # End of .data in RAM
_copy_data_loop: beq a1, a2, _copy_data_done # If dest == end, we're done
                lw a3, 0(a0)        # Load word from Flash
                sw a3, 0(a1)        # Store word to RAM
                addi a0, a0, 4      # Increment source address pointer (word)
                addi a1, a1, 4      # Increment destination address pointer (word)
                j _copy_data_loop   # Stay in loop
                # Zero-initialize .bss
_copy_data_done: la a0, __bss_start # Start of .bss
                la a1, __bss_end    # End of .bss
_zero_bss_loop: beq a0, a1, _zero_bss_done # If start == end, we're done
                sw zero, 0(a0)      # Store zero to RAM
                addi a0, a0, 4      # Increment address pointer
                j _zero_bss_loop    # Stay in loop
_zero_bss_done: call main           # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_timer0     # Init TIMER0 1us
                jal init_uart1      # Debug
                jal init_dma        # Deassert DMA reset
                # GPIO
                li a0, PIN_LED      # Setup GPIO LED and prepare toggle mask
                jal init_gpio_out
                # DMA
                li a0, 0            # DMA channel
                li a1, 2            # DATA_SIZE (0 = byte, 1 = half-word, 2 = word)
                li a2, 5            # INCR_READ/WRITE (0x5=both, 0x1=read, 0x4=write)
                li a3, 0            # RING_SIZE (2^a3)
                li a4, 0            # RING_SEL
                li a5, 0            # CHAIN_TO DMA0
                li a6, M_TREQ_PERMANENT # TREQ_SEL (0x3f = maximum speed)
                jal init_dma_chx
                # Fill 2 memory blocks with predefined values
                la a0, dma_table_1  # Start address first memory block
                li a1, 256          # Block of 256 bytes
                li a2, 0x01         # Store value 0x01 to all 256 bytes
                jal fill_mem_byte
                la a0, dma_table_2  # Start address second memory block
                li a1, 256          # Block of 256 bytes
                li a2, 0x02         # Store value 0x02 to all 256 bytes
                jal fill_mem_byte
                # Display both tables (Uart1)
                #la a0, dma_table_1
                #li a1, 512
                #jal uart1_println_mem_hex
                #jal uart1_println
                li a0, 0
                jal dma_chx_enable
                # Copy 16 bytes, 16 half-words and 16 words to the second block
                li a0, 0            # DMA channel 0
                la a1, dma_table_1  # Start address first memory block
                la a2, dma_table_2  # Start address second memory block
                li a3, 16           # Number of words
                jal dma_chx_copy_m2m # Copy words from memory to memory
                li a0, 0
                li a1, 1            # Switch to half-words
                jal dma_chx_set_datasize
                la a1, dma_table_1  # Start address first memory block
                add a2, a2, 0x50    # Add offset
                li a3, 16           # Number of words
                jal dma_chx_copy_m2m # Copy half-words from memory to memory
                li a0, 0
                li a1, 0            # Switch to bytes
                jal dma_chx_set_datasize
                la a1, dma_table_1  # Start address first memory block
                add a2, a2, 0x30    # Add offset
                li a3, 16           # Number of words
                jal dma_chx_copy_m2m # Copy bytes from memory to memory
                # Copy 64 bytes of a wavetable to the second block (offset 0xb0)
                la a1, wt_sine      # Start address first memory block
                add a2, a2, 0x20    # Add offset
                li a3, 80           # Number of bytes
                jal dma_chx_copy_m2m # Copy bytes from memory to memory
                li a0, 10           # Give the DMA enough time before disable
                jal delay_us_t0
                li a0, 0
                jal dma_chx_disable
                la a0, dma_table_2  # Print the table
                li a1, 256
                jal uart1_println_mem_hex
                jal uart1_println

        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR) (I'm alive)
                jal gpio_toggle
                li a0, DELAY_MS
                jal delay_ms_t0
                j mainloop          # jump mainloop forever
