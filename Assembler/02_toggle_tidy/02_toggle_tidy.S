### Toggle a GPIO pin (minimal tidy version)
### 02_toggle_tidy.S
### weigu.lu
### We use more files and include them to get a tidy version :)

# Required for the RP2350 to recognize the binary as a valid RISC-V executable.
#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_resets.S"

#define LED_ONBOARD

        ### Global constants
        #ifdef LED_ONBOARD
          .equ PIN_OUT, 25          # Pin to use, needed for the register def.
        #else
          .equ PIN_OUT, 15          # Pin to use, needed for the register def.
        #endif
        .equ DELAY_MS, 250          # 250ms = 2Hz blink

        .section .text              # Marks the start of the code section in memory
        .global _start              # Makes the symbol '_start' visible to the linker
        .balign 4
### Entry Point: _start
_start:         la sp, __stack_top   # Load the stack pointer with the top of the stack
                call main           # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # Safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           # Setup GPIO and prepare toggle mask
                li a0, PIN_OUT      # Pass pin number as parameter
                jal init_gpio_out   # Call subroutine init_gpio_out
        .balign 4
mainloop:       # Main Loop: Toggle output on GPIOx
                li a0, PIN_OUT      # Pass pin number as parameter
                jal gpio_toggle     # Call subroutine gpio_toggle
                #ifdef LED_ONBOARD
                  li a0, DELAY_MS   # Set counter for delay loop (parameter a0)
                  jal delay_ms      # Call subprogram delay_ms
                #endif
                j mainloop          # Jump mainloop forever
