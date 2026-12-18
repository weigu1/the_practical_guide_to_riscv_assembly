### Using UART0 for serial communication (1000000 bit/s and 8N1)
### 04_serial_echo.S
### weigu.lu
### If you want to use UART1, find/replace _uart0 with _uart1 and change the pins to
### GPIO4 and GPIO5

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 1000000
#define UART1_BAUDRATE 1000000

# Required for the RP2350 to recognize the binary as a valid RISC-V executable.
#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_clocks.S"
#include "../lib/srs_uarts.S"

        ### Global constants
        .equ PIN_LED,  25           # Onboard LED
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
                jal init_uart0
                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out
        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle
                jal uart0_read_byte # Read a byte and echo it
                jal uart0_write_byte
                j mainloop          # Jump mainloop forever
