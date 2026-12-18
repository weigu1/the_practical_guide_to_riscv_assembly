### Toggle a GPIO pin
### 03_toggle_xosc_pll.S
### weigu.lu
### We switch from ring oscillator to crystal

# Required for the RP2350 to recognize the binary as a valid RISC-V executable.
#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_clocks.S"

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
main:
                jal init_clocks     # Initialize 5 clocks
                #jal init_xosc       # First, enable XOSC
                #jal init_pll_sys    # Then the PLL
                #jal init_pll_usb    # And PLL USB
                #jal init_peri_clk   # And the peripheral clock
                #jal init_adc_clk    # And the ADC clock
                li a0, M_CLK_GPOUT1_CTRL_CLK_SYS # Output system clock to GPIO15
                #li a0, M_CLK_GPOUT1_CTRL_CLK_USB # Output the USB clock to GPIO15
                #li a0, M_CLK_GPOUT1_CTRL_CLK_PERI # Output the peripheral clock to GPIO15
                #li a0, M_CLK_GPOUT1_CTRL_CLK_ADC  # Output the ADC clock to GPIO15
                jal clk_to_gpio15

                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out
        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle
                li a0, DELAY_MS     # Kill some time
                jal delay_ms
                j mainloop          # Jump mainloop forever
