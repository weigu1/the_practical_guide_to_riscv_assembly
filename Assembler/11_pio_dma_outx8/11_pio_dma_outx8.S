### Play a tone with DMA and PIO in parallel mode using 8 pins and a DAC
### 11_pio_dma_pio_outx8.S
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 115200
#define UART1_BAUDRATE 1000000

# Required for the RP2350 to recognize the binary as a valid RISC-V executable.
#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../data/wavetables_8_256_u.S"
#include "../data/midi_notes_luts.S"
#include "../data/midi_songs.S"
#include "../data/pio_sms_programs.S"
#include "../lib/srs_math.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_clocks.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_uarts.S"
#include "../lib/srs_adc.S"
#include "../lib/srs_timers_pwm.S"
#include "../lib/srs_interrupts.S"
#include "../lib/srs_midi.S"
#include "../lib/srs_pio.S"
#include "../lib/srs_dma.S"

        ### Global constants
        .equ PIN_LED,         25   # Onboard LED
        .equ PIN_PIO_OUT_BASE, 6   # LSPin of 8 output pins (GPIO6-GPIO13)
        .equ DELAY_MS,       100   # 100 = 5 Hz blink
        .equ PIO_SMX_NR,       0
        .equ PIO_PROG, pio_prog_dma_outx8

        .section .text              # Marks the start of the code section in memory
        .global _start              # Makes the symbol '_start' visible to the linker
        .balign 4
### Entry Point: _start
_start:         la sp, __stack_top   # Load the stack pointer with the top of the stack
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
_zero_bss_done: call main          # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_timer0     # Init TIMER0 1us
                jal init_timerr     # Init RISC-V platform timer 1us
                jal init_uart1      # Debug
                jal init_dma        # Deassert DMA reset
                # GPIOS
                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out
                li a0, PIN_PIO_OUT_BASE # Setup 8 pin as output (start: PIN_PIO_OUT_BASE)
                li a1, PIO_SMX_NR   # SMx number (0-11)
                li a2, 8            # 8 pins
                jal pio_smx_init_n_gpios
                # 2 DMA: DMA0 copy words (chain2DMA1), DMA1 control DMA0 (chain2DMA0)
                li a0, 0            # DMA channel
                li a1, 2            # DATA_SIZE (0 = byte, 1 = half-word, 2 = word)
                li a2, 1            # INCR_READ/WRITE (0x5=both, 0x1=read, 0x4=write)
                li a3, 0            # RING_SIZE (2^a3)
                li a4, 0            # RING_SEL
                li a5, 1            # CHAIN_TO DMA1
                li a6, DREQ_PIO0_TX0 # TREQ_SEL (DREQ = 0 for TX0 of PIO 0)
                jal init_dma_chx
                li a0, 1            # DMA channel
                li a1, 2            # DATA_SIZE (0 = byte, 1 = half-word, 2 = word)
                li a2, 0            # INCR_READ/WRITE (no increment = 0)
                li a3, 0            # RING_SIZE (2^a3)
                li a4, 0            # RING_SEL
                li a5, 0            # CHAIN_TO DMA0
                li a6, M_TREQ_PERMANENT # TREQ_SEL (Permament = maximum speed)
                jal init_dma_chx
                # Copy byte wavetable from FLASH to RAM
                la a1, byte_wt      # Get start address of RAM wavetable (2 parameter)
                la a0, byte_wt_addr # Get address of memory placeholder for start address
                sw a1, 0(a0)        # Copy wavetable address to memory placeholder
                la a0, wt_saw    # Wavetable address in Flash
                li a2, 256          # Bytes to copy
                jal copy_wt_b2b
                # Enable both DMA channels
                li a0, 0            # DMA channel 0
                jal dma_chx_enable  # Enable channel
                li a0, 1            # DMA Channel 1
                jal dma_chx_enable  # Enable channel
                # Config DMA 0 data
                li a0, 0            # DMA channel 0
                li a1, 0            # Number of the state machine (0-11)
                la a2, byte_wt      # Start address first memory block (wavetable)
                li a3, 64           # Number of values to send (words)
                jal dmax2_chx_send_m2pio
                # Config DMA 1 control
                li a0, 1            # DMA Channel 1
                la a1, byte_wt_addr # Address of word that contains address of wt in RAM
                jal dmax2_chx_ctrl_t
                # PIO
                li a0, PIO_SMX_NR   # SMx number (0-11)
                la a1, PIO_PROG     # Address of the PIO program
                jal init_pio_smx    # Initialize the state machine in the PIO block
                li a0, PIO_SMX_NR   # SMx number (0-11)
                jal pio_smx_enable  # Enable the state machine x
                li a0, 3000         # Play for a0 milliseconds
                jal delay_ms_t0

                li t0, 50           # Starting frequency
                li t1, 256          # 256 samples
                li t2, 10           # Add frequency delta
                li t3, 1000         # Stop frequency
        .balign 4
mainloop:       li a0, PIO_SMX_NR
                jal pio_smx_enable
                li a0, PIO_SMX_NR   # Number of the state machine (0-11)
                mul a1, t0, t1      # State machine frequency in Hz
                li a2, 0            # Use fractional part (0 = omit frac part, no jitter)
                li a3, 150000000    # System clock frequency (normally 150MHz for Pico2)
                jal pio_smx_set_freq # Set a new frequency
ml_stop_sound:  li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle
                li a0, DELAY_MS     # Kill some time
                jal delay_ms_t0
                add t0, t0, t2
                li a0, PIO_SMX_NR
                jal pio_smx_disable
                bgt t0, t3, ml_stop_sound
                j mainloop          # Jump mainloop forever
