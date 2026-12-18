### Using timers to measure time
### 07_timers.S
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
        .equ PIN_PB1,      17       # Push-Button 2 (digital 2 in)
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
                jal init_timer0     # Init TIMER0 1us (needed for delays and micros!)
                #jal init_timer1    # Init TIMER1 1us
                jal init_timerr     # Init RISC-V timer 1us
                #jal timerr_set_fs  # Init RISC-V timer full speed (sys_clk)

                jal init_uart1
                li a0, PIN_LED      # Setup GPIO LED and prepare toggle mask
                jal init_gpio_out

        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle

                li t1, TIMER1_TIMELR # Read TIMER1 (t1)
                lw t2, 0(t1)
                li a0, DELAY_MS     # Kill some time (DELAY_MS)
                jal delay_ms
                lw t3, 0(t1)        # Read TIMER1 (t2)
                sub a0, t3, t2      # tdiff = t2-t1
                jal uart1_print_4byte # Print time difference (check DELAY_MS)
                jal uart1_printsp

                jal micros_32       # Read TIMER0 with 'micros_32' (t1)
                mv t0, a0
                li a0, 100          # Kill some time (100ms)
                jal delay_ms
                jal micros_32       # Read TIMER0 with 'micros_32' (t2)
                sub a0, a0, t0      # tdiff = t2-t1
                jal uart1_print_4byte # Print time difference (check 100000us)
                jal uart1_printsp
                jal millis_32       # Read TIMER0 with 'millis_32' (t1)
                mv t0, a0
                li a0, 200          # Kill some time (200ms)
                jal delay_ms
                jal millis_32       # Read TIMER0 with 'millis_32' (t2)
                sub a0, a0, t0      # tdiff = t2-t1
                jal uart1_print_2byte # Print time difference t2-t1 (check 200ms)
                jal uart1_printsp

                jal micros_64       # Read TIMER0 with 'micros_64' (t1)
                mv a2, a0
                mv a3, a1
                li a0, 100          # Kill some time (100ms)
                jal delay_ms
                jal micros_64       # Read TIMER0 with 'micros_64' (t2)
                jal sub64           # Calculate micros difference (t2-t1)
                mv t0, a0
                mv a0, a1
                jal uart1_print_4byte # Print time difference 64 bit (check 100000us)
                mv a0, t0
                jal uart1_print_4byte
                jal uart1_printsp
                jal millis_64       # Read TIMER0 with 'millis_64' (t1)
                mv a2, a0
                mv a3, a1
                li a0, 200          # Kill some time (200ms)
                jal delay_ms
                jal millis_64       # Read TIMER0 with 'millis_64' (t2)
                jal sub64           # Calculate millis difference (t2-t1)
                mv t0, a0
                mv a0, a1
                jal uart1_print_4byte # Print time difference (check 200ms)
                mv a0, t0
                jal uart1_println_4byte
                jal timerr_read    # Read RISC-V platform timer (t1)
                mv t0,a0
                li a0, 100         # Kill some time (100us)
                jal delay_us_t0
                jal timerr_read    # Read RISC-V platform timer (t2)
                sub a0, a0, t0     # Time difference tdiff = t2-t1
                jal uart1_println_2byte # Print time difference (check 100us)
                j mainloop          # Jump mainloop forever
