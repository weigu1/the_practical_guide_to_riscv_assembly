### Copying data from memory to PWM with DMA (no cores involved) using ringbuffer
### 10_dma_m2pwm_ring.S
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

        ### Global constants (look also in srs_midi.S and srs_pico2pong.S)
        .equ PIN_LED,           25  # Onboard LED (output)
        .equ PIN_AUDIO,         10  # Output pin for Audio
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
                # GPIOs
                li a0, PIN_LED      # Setup GPIO LED and prepare toggle mask
                jal init_gpio_out
                li a0, PIN_AUDIO    # GPIO
                li a1, 255          # Top value
                li a2, 127            # Compare value
                jal init_pwm        # Init PWM
                # DMA
                li a0, 0            # DMA channel
                li a1, 2            # DATA_SIZE (0 = byte, 1 = half-word, 2 = word)
                li a2, 1            # INCR_READ/WRITE (0x5=both, 0x1=read, 0x4=write)
                li a3, 10           # RING_SIZE (2^a3)
                li a4, 0            # RING_SEL
                li a5, 0            # CHAIN_TO
                li a6, M_DREQ_PWM_WRAP5 # TREQ_SEL (DREQ = 37 for PWM channel 5 (GPIO10))
                jal init_dma_chx
                # Expand byte wavetable (FLASH) to word wavetable (RAM)
                la a0, wt_sine      # Get start address of Flash wavetable
                la a1, word_wt_256  # Get start address of RAM wavetable
                li a2, 256          # Bytes to expand
                jal pump_wt_b2dhw
                #la a0, word_wt_256
                #li a1, 1024
                #jal uart1_println_mem_hex
                li a0, 1000         # for the osci screenshot :)
                jal delay_us_t0
                # Start DMA transfers
                li a0, 0            # Channel 0
                jal dma_chx_enable  # Enable DMA
                li a1, PIN_AUDIO    # GPIO
                la a2, word_wt_256  # Start address first memory block (wavetable)
                li a3, 10*256       # Play wt 10 times (10*256)
                jal dma_chx_send_m2pwm_t

        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR) (I'm alive)
                jal gpio_toggle
                li a0, DELAY_MS
                jal delay_ms_t0
                j mainloop          # jump mainloop forever
