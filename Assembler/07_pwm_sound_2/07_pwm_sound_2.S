### Create some sound with wavetables 2
### 07_pwm_sound_2.S
### weigu.lu
###
### We use the subroutine pwm_play_wt with the following parameter:
###    Parameter a0 = PWM pin (GPIOx)
###    Parameter a1 = Wavetable base address
###    Parameter a2 = Wavetable size
###    Parameter a3 = Wavetable repetitions
###    Parameter a4 = Delay in microseconds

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
main:           li a0, M_CLK_GPOUT1_CTRL_CLK_SYS
                jal clk_to_gpio15
                jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_timer0     # Init TIMER0 1us
                jal init_uart1
                jal init_adc
                # GPIOs
                li a0, PIN_LED      # Setup GPIO LED and prepare toggle mask
                jal init_gpio_out
                li a0, PIN_ADC0     # Setup PIN_ADC0 as analog input
                jal init_gpio_adc
                jal adc_select_input
                li a0, PIN_AUDIO    # GPIO
                li a1, 255          # Top value
                li a2, 127          # Compare value
                jal init_pwm        # Init PWM

        .balign 4
mainloop:       jal adc_read_once    # Get delay_us duration from potentiometer
                srli a4, a0, 7       # Divide pot value by 128 (0-4095/128 = 0-32) -> a4
                mv a3, a0            # Calculate repetitions (t0/trimmed_pot_val)
                addi a3, a3, 1       # Avoid division by zero
                li t0, 1000000       # Here you can change the time a wt is played
                div a3, t0, a3
                andi a3, a3, 2000    # Avoid too big numbers at pot end
                # SINE
                li a0, PIN_AUDIO     # PWM pin a0 (GPIOx)
                la a1, wt_sine       # Wavetable base address a1
                li a2, 256           # Wavetable size a2
                jal pwm_play_wt      # Play wavetable
                li a0, DELAY_MS      # Pause
                jal delay_ms_t0
                # SAWTOOTH
                li a0, PIN_AUDIO     # PWM pin a0 (GPIOx)
                la a1, wt_saw        # Wavetable base address a1
                li a2, 256           # Wavetable size a2
                jal pwm_play_wt      # Play wavetable
                li a0, DELAY_MS      # Pause
                jal delay_ms_t0
                # SQUARE
                li a0, PIN_AUDIO     # PWM pin a0 (GPIOx)
                la a1, wt_square     # Wavetable base address a1
                li a2, 256           # Wavetable size a2
                jal pwm_play_wt      # Play wavetable
                li a0, DELAY_MS      # Pause
                jal delay_ms_t0
                # SINE + SAWTOOTH
                li a0, PIN_AUDIO     # PWM pin a0 (GPIOx)
                la a1, wt_sine       # Wavetable base address a1
                li a2, 512           # Wavetable size a2
                srli a3, a3, 1       # Repetitions/2
                jal pwm_play_wt      # Play wavetable
                li a0, DELAY_MS      # Pause
                jal delay_ms_t0
                # SAWTOOTH + SQUARE
                li a0, PIN_AUDIO     # PWM pin a0 (GPIOx)
                la a1, wt_saw        # Wavetable base address a1
                li a2, 512           # Wavetable size a2
                jal pwm_play_wt      # Play wavetable
                li a0, DELAY_MS      # Pause
                jal delay_ms_t0
                # SINE + SAWTOOTH + SQUARE
                li a0, PIN_AUDIO     # PWM pin a0 (GPIOx)
                la a1, wt_sine       # Wavetable base address a1
                li a2, 768           # Wavetable size a2
                jal pwm_play_wt      # Play wavetable
                li a0, DELAY_MS      # Pause
                jal delay_ms_t0
                j mainloop          # Jump mainloop forever
