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

                # GPIO
                li a0, PIN_LED      # Setup GPIO LED and prepare toggle mask
                jal init_gpio_out

                # mv a0, sp           # Print the stackpointer before push
                # jal uart1_println_4byte_hex
                # li a0, 0x44332211   # Initialize a0 and a1 with recognizable values
                # li a1, 0x88776655
                # m_push_ra_a0_a1     # PUSH
                # mv a0, sp           # Print the stack pointer after push
                # jal uart1_println_4byte_hex
                # li a1, 16           # Print 16 bytes of stack
                # jal uart1_println_mem_hex
                # m_pop_ra_a0_a1      # POP
                # jal uart1_println_4byte_hex
                # mv a0, a1           # Print a0 and a1 after pop to check if unchanged
                # jal uart1_println_4byte_hex
                # mv a0, sp           # Print stack pointer after pop
                # jal uart1_println_4byte_hex

                jal uart1_println_memory_map

                la a0, ai_joke_1
                li a1, 64
                jal uart1_println_mem_hex
                jal uart1_println

                la a0, __data_load_addr
                li a1, 64
                jal uart1_println_mem_hex
                jal uart1_println

                la a0, ai_joke_2
                li a1, 64
                jal uart1_println_mem_hex
                jal uart1_println

                la a0, my_not_needed_bss_table
                li a1, 64
                jal uart1_println_mem_hex


        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR) (I'm alive)
                jal gpio_toggle
                li a0, 1000
                jal delay_ms_t0
                j mainloop          # jump mainloop forever

        ### .rodata ###
        .section .rodata.joke_1, "a" # "a" means Allocatable (Read-Only)
        .balign 4
ai_joke_1:
        .ascii   "In RISC-V, the stack grows down, the heap grows up, and your"
        .asciz   "sanity grows thin as you try to keep them from colliding.\n"

        ### .data ###
        .section .data.joke_2, "aw"   # "aw" means Allocatable and Writable
        .balign 4
ai_joke_2:
        .ascii   "RISC-V memory is like a game of Tetris: the stack drops down, "
        .ascii   "the heap rises up, and you're just praying the blocks don't collide"
        .asciz   "before you hit 'game over'.\n"

        ### .bss ###
        .section .bss.table, "aw", @nobits # "@nobits" this takes 0 disk space
        .balign 1024
my_not_needed_bss_table:
        .space 4096*4

