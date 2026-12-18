### RISC-V platform timer interrupt triggered with a push-button
### 08_interrupts_rpt_2.S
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
#include "../lib/srs_interrupts.S"

        ### Global constants and variables
#define IFLAG_RPT s0
        .equ PIN_LED,      25       # Onboard LED (output)
        .equ PIN_AUDIO,    10       # Output pin for Audio
        .equ PIN_PB0,      14       # Push-Button 1 (digital 1 in)
        .equ DELAY_MS,     100      # 100 = 5 Hz blink
        .equ ALARM_US,     2000000  # 5 s

        .section .text              # Marks the start of the code section in memory
        .global _start              # Makes the symbol '_start' visible to the linker
        .balign 4
### Entry Point: _start
_start:         la sp, __stack_top  # Load the stack pointer with the top of the stack
                call main           # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_uart1
                jal init_timer0     # Init TIMER0 1us
                jal init_timerr     # Init RISC-V platform timer 1us
                # GPIOs
                li a0, PIN_PB0      # Setup PIN_PB0 as input with PU
                li a1, PULLUP
                jal init_gpio_in
                li a0, PIN_AUDIO    # Set GPIO for sound
                li a1, 255          # Top value
                li a2, 127          # Compare value
                jal init_pwm        # Init PWM
                # Interrupts
                li a1, 0xFFFFFFFF   # Make sure no RPT interrupt happens
                jal timerr_write_cmp
                la t0, isr          # Load address of the Interrupt service routine
                csrw MTVEC, t0      # Set MTVEC to point to the ISR
                jal mseti           # Enable interrupts globally (MSTATUS)
                jal mset_timerri    # Enable RISC-V timer interrupt (MIE)
                mv IFLAG_RPT, zero  # Initialize flag

        .balign 4
mainloop:       li a0, PIN_PB0      # Read push_button 0
                jal gpio_in_read
                bnez a0, ml_test_flag # Branch if not pressed (neg. logic) to test_flag
                jal timerr_clr      # Clear MTIME (RISC-V platform timer)
                li a0, ALARM_US     # Set the alarm time MTIMECMP
                mv a1, zero
                jal timerr_write_cmp
                #jal mset_timerri    # Enable RISC-V platform interrupt
ml_test_flag:   beqz IFLAG_RPT, mainloop # Check the RISC-V platform timer int. flag
ml_alarm:       li a0, PIN_AUDIO    # PWM pin a0 (GPIOx)
                la a1, wt_saw       # Wavetable base address (a1)
                li a2, 512          # Wavetable size (a2)
                li a3, 100          # Wavetable repetitions (a3)
                li a4, 10           # Small delay in us in (a4)
                jal pwm_play_wt     # Play wavetable
                li a0, DELAY_MS     # Pause
                jal delay_ms_t0
                li a0, PIN_AUDIO    # PWM pin a0 (GPIOx)
                jal pwm_play_wt     # Play wavetable
                li a0, DELAY_MS     # Pause
                jal delay_ms_t0
                mv IFLAG_RPT, zero  # Clear the rpt interrupt flag
                j mainloop          # Jump mainloop forever

        .balign 4
/* Core0 interrupt service routine */
isr:            m_push_ra_a0___a3
                csrr a0, MCAUSE     # MSB in MCAUSE is 1 if interrupt (neg. number)
                bgez a0, isr_ret    # If mcause >= 0: exception, not an interrupt, out
                #jal uart1_print_4byte_hex
                #jal uart1_printsp
                andi a0, a0, 0x00F  # Mask nibble (3 = soft, 7 = timer, 11 = ext.)
                li a1, 3
                beq a0, a1, isr_handle_soft
                li a1, 7
                beq a0, a1, isr_handle_rpt
                li a1, 11
                beq a0, a1, isr_handle_ext
                j isr_ret
isr_handle_soft: # Code for software interrupt
                j isr_ret           # Get out
isr_handle_rpt: li IFLAG_RPT, 1     # Set the global IFLAG_RPT for alarm in mainloop
                li a1, 0xFFFFFFFF   # Needed to clear pending int. MTIP in MIP
                jal timerr_write_cmp
                #jal mclr_timerri    # Disable RISC-V_timer interrupt
                j isr_ret           # Get out
isr_handle_ext: # Code for external interrupts
isr_ret:        m_pop_ra_a0___a3
                mret                # Return from interrupt
