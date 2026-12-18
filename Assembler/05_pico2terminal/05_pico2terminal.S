### Using UART1 for serial communication (155200 bit/s and 8N1) with am HDMI monitor
### and an USB keyboard
### 05_pico2terminal.S
### weigu.lu
### If you want to Use UART0, find/replace _uart1 with _uart0.
### Check also PIN_TX and PIN_RX

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 115200
#define UART1_BAUDRATE 1000000

#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_clocks.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_uarts.S"

        ### Global constants
        .equ PIN_LED,   25          # Onboard LED
        .equ DELAY_MS, 100          # 100 = 5 Hz blink

        .section .text              # Marks the start of the code section in memory
        .global _start              # Makes the symbol '_start' visible to the linker
        .balign 4
### Entry Point: _start
_start:         la sp, __stack_top  # Load the stack pointer with the top of the stack
                call main           # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # Safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           li a0, M_CLK_GPOUT1_CTRL_CLK_SYS
                #li a0, M_CLK_GPOUT1_CTRL_CLK_PERI
                jal clk_to_gpio15
                jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_uart1

                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out
        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle
                li a0, DELAY_MS     # Kill some time
                jal delay_ms
                #jal uart0_read_byte # Read a byte and echo it
                #jal uart0_write_byte

                #li a0, 1234567891
                #jal uart1_println_4byte
                #la a0, text1
                #li a1, 80
                #jal uart1_print_mem_hex
                #li a0, UART1_BASE
                #li a1, 100
                #jal uart1_print_mem_4b_hex
                #la a0, main
                #li a1, 400
                #jal uart1_print_mem_2b_hex
                jal uart1_terminal
                j mainloop          # Jump mainloop forever


        .section .rodata            # Start of the read only data section in memory
        .balign 4
text1:
        .asciz   "Hi, great that you've made it this far!\n"
