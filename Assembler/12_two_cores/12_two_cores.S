### Two cores blinking the same onboard LED (blocking)
### 12_two_cores.S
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
#include "../lib/srs_dma.S"
#include "../lib/srs_pio.S"
#include "../lib/srs_two_cores.S"

        ### Global constants
        .equ PIN_LED,          25   # Onboard LED
        .equ DELAY_MS,        200   # 100 = 5 Hz blink
        .equ TOGGLE_CNT,        8   # Blinks TOGGLE_CNT/2
        .equ PAUSE_MS,        500   # Pause between blinks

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
                sw zero, 0(a0)      # Store zero to RAMs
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
                jal init_uart1      # Debug
                # GPIOS
                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out
                jal gpio_set_low
                # Wake core1
                la a0, core1_entry  # Address of entry point
                la a1, 0x200a000    # Address of ISR (here dummy value)
                jal wake_core1
                .balign 4
mainloop:       #li a0, 0            # Debug: core0 is working
                #jal uart1_println_byte
                li a0, PIN_LED      # Toggle LED
                li a1, DELAY_MS     # Delay time in ms between toggles
                li a2, TOGGLE_CNT   # Toggle loop counter
                jal gpio_toggle_loop
                li a0, PAUSE_MS     # Pause between toggles
                jal delay_ms_t0
                li a0, 0x11112222   # Hand off control to core1 by sending a dummy token
                jal sio_fifo_write
#                li a1, SIO_CPUID    # Use this to check which hard is running
#                lw a0, 0(a1)        # a0 = 0 for core0, a0 = 1 for core1
#                jal uart1_println_byte
                jal sio_fifo_read   # Wait for core1 to complete its sequence
                j mainloop
core1_entry:
core1_loop:     jal sio_fifo_read # Wait for core0 to send the execution token
                # core1 BLINK CODE
                li a0, PIN_LED      # Toggle LED
                li a1, DELAY_MS/2   # Delay time in ms between toggles
                li a2, TOGGLE_CNT   # Toggle loop counter
                jal gpio_toggle_loop
                li a0, PAUSE_MS
                jal delay_ms_t0
#                li a1, SIO_CPUID    # Use this to check witch hard is running
#                lw a0, 0(a1)        # a0 = 0 for core0, a0 = 1 for core1
#                jal uart1_println_byte
                li a0, 0x33334444    # # Hand back control to core0 (send return token)
                jal ra, sio_fifo_write
                j core1_loop
