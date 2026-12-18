### Interface to talk to WS2812b LEDs (Neopixel)
### 11_pio_ws2812b.S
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
#include "../lib/srs_ws2812b.S"

        ### Global constants
        .equ PIN_LED,         25   # Onboard LED
        .equ DELAY_MS,       500   # 100 = 5 Hz blink
        .equ PIN_WS2812b,      2
        .equ NR_WS2812b,       5   # Number of RGB LEDs
        .equ PIO_SMX_NR,       5
        .equ PIO_PROG, pio_prog_ws2812b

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
                # GPIOS
                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out
                li a0, PIN_WS2812b  # Setup 1 pin for data_in WS2812b
                li a1, PIO_SMX_NR   # SMx number (0-11)
                li a2, 1            # 1 pin
                jal pio_smx_init_n_gpios
#                li a0, PIO_SMX_NR   # SMx number (0-11)
#                jal pio_smx_disable # Disable the state machine x
                # PIO
                li a0, PIO_SMX_NR   # SMx number (0-11)
                la a1, PIO_PROG     # Address of the PIO program
                jal init_pio_smx    # Initialize the state machine in the PIO block
                li a0, PIO_SMX_NR   # SMx number (0-11)
                jal pio_smx_enable  # Enable the state machine x
                # Switch 5 RGB LEDs off
                li a0, PIO_SMX_NR   # State machine number (0-11)
                li a1, NR_WS2812b   # Number of LEDs
                la a2, ws2812b_x5_off # Load table start to switch LEDs off
                jal ws2812b_send    # Send the data to the LEDs
                li a0, 500
                jal delay_ms_t0
                #li t1, PIO0_TXF0    # Load PIO0_TXF0 base
        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle
                #li t0, 0x33000000   # Set green color (0xGGRRBB00)
                #sw t0, 0(t1)
                li a0, PIO_SMX_NR   # State machine number (0-11)
                li a1, NR_WS2812b   # Number of LEDs
                la a2, ws2812b_x5_off # Load table start
                jal ws2812b_send    # Send the data to the LEDs
                li a0, DELAY_MS     # Kill some time
                jal delay_ms_t0
                #li t0, 0x00330000   # Set red color Set (0xGGRRBB00)
                #sw t0, 0(t1)
                li a0, PIO_SMX_NR   # State machine number (0-11)
                li a1, NR_WS2812b   # Number of LEDs
                la a2, ws2812b_x5   # Load table start
                jal ws2812b_send    # Send the data to the LEDs
                li a0, DELAY_MS     # Kill some time
                jal delay_ms_t0
                j mainloop          # Jump mainloop forever


