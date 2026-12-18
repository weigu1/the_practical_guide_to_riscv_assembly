### Change the brightness of the on board LED with a potentiometer
### 07_pwm_led.S
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 115200
#define UART1_BAUDRATE 1000000

#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../lib/srs_math.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_clocks.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_uarts.S"
#include "../lib/srs_adc.S"
#include "../lib/srs_timers_pwm.S"

        ### Global constants
        .equ PIN_LED,      25       # Onboard LED (output)
        .equ PIN_PB0,      14       # Push-Button 1 (digital 1 in)
        .equ PIN_ADC0,     26       # Potentiometer 1 (analog in)
        .equ DELAY_MS,     100      # 100 = 5 Hz blink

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
main:           li a0, M_CLK_GPOUT1_CTRL_CLK_ADC
                jal clk_to_gpio15
                jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_timer0     # Init TIMER0 1us
                jal init_adc
                jal init_uart1
                li a0, PIN_ADC0     # Setup PIN_ADC0 as analog input
                jal init_gpio_adc
                li a0, PIN_LED      # GPIO number
                li a1, 4095         # Top value (same as Pot values 0-4095)
                li a2, 2048         # Compare value
                jal init_pwm        # Init PWM
        .balign 4
mainloop:       li a0, DELAY_MS     # Kill some time
                jal delay_ms_t0
                li a0, PIN_ADC0     # Read Potentiometer to set brightness LED
                jal adc_select_input
                jal adc_read_once
                jal uart1_println_4byte
                mv a1, a0           # ADC value to a1
                li a0, PIN_LED      # GPIO
                jal pwm_change_comp # PWM set compare level
                j mainloop          # Jump mainloop forever
