### Create some sound with wavetables
### 07_pwm_sound.S
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 115200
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


        ### Global constants
        .equ PIN_LED,      25       # Onboard LED (output)
        .equ PIN_AUDIO,    10       # Output pin for Audio
        .equ PIN_ADC0,     26       # Potentiometer 1 (analog in)
        .equ DELAY_MS,    100       # 100 = 5 Hz blink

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
                jal clk_to_gpio15
                jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_timer0     # Init TIMER0 1us
                jal init_adc
                jal init_uart1


                li a0, PIN_LED      # Setup GPIO LED and prepare toggle mask
                jal init_gpio_out
                li a0, PIN_ADC0    # Setup PIN_ADC0 as analog input
                jal init_gpio_adc
                jal adc_select_input

                li a0, PIN_AUDIO    # GPIO
                li a1, 255          # Top value
                li a2, 127          # Compare value
                jal init_pwm        # Init PWM
                li t1, 256          # Wavetable size (t1)
                la t2, wt_saw       # Load the wavetable base address (t2)

        .balign 4
mainloop:       jal adc_read_once   # Read ADC0
                srli a0, a0, 5      # and divide by 32 (0-4095/32 = 0-127)
                mv t4, a0           # Save ADC value (t4)
                #jal uart1_println_2byte
                li t0, 0            # Wavetable byte counter (pointer)
ml_wt_loop:     add t3, t2, t0      # Calculate the next table address
                lbu a1, 0(t3)       # Get byte from table unsigned
                li a0, PIN_AUDIO    # Pass GPIOx number to calculate base address
                jal pwm_change_comp # PWM set compare level
                addi t0, t0, 1      # Increment pointer
                mv a0, t4           # Get ADC value
                jal delay_us_t0     # Small delay
                blt t0, t1, ml_wt_loop # Check if end of table
                j mainloop          # Jump mainloop forever
