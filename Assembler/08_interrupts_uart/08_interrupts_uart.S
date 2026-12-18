### RISC-V platform timer interrupt, GPIO interrupt and UART interrupt
### 08_interrupts_uart.S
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
#define IFLAG_GPIO s1
#define IFLAG_UART1 s2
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
                li a0, PIN_PB0     # Setup PIN_PB0 as input with PU
                li a1, PULLUP
                jal init_gpio_in
                li a0, PIN_AUDIO    # Set GPIO for sound
                li a1, 255          # Top value (same as Pot values 0-4095)
                li a2, 127          # Compare value
                jal init_pwm        # Init PWM
                # Interrupts
                li a1, 0xFFFFFFFF   # Make sure no RPT interrupt happens
                jal timerr_write_cmp
                li a0, PIN_PB0     # Enable GPIO input interrupt (INTE)
                li a1, EDGE_LOW
                jal gpio_set_int
                jal gpio_int_ack    # Avoid first interrupt by acknowledging it
                jal uart1_disable_fifo # Disable UART1 FIFO for interrupts
                jal uart1_set_rx_int # Enable UART1 receive interrupt
                la t0, isr          # Load address of the Interrupt service routine
                csrw MTVEC, t0      # Set MTVEC to point to the ISR
                li a0, IO_IRQ_BANK0 # Set BANK0 GPIOs interrupt in MEIEA
                jal mset_meiea
                li a0, IO_IRQ_BANK0    # Set the priority for the BANK0 GPIOs Int. to 7
                li a1, 7
                jal mset_meipra
                li a0, UART1_IRQ    # Set UART1 interrupt in MEIEA
                jal mset_meiea
                li a0, UART1_IRQ    # Set the priority for the UART1 Int. to 10
                li a1, 10
                jal mset_meipra
                jal mset_timerri    # Enable RISC-V timer interrupt (MIE)
                jal mset_exti       # Enable External interrupts (MIE)
                jal mseti           # Enable interrupts globally (MSTATUS)
                mv IFLAG_RPT, zero  # Initialize flags
                mv IFLAG_GPIO, zero
                mv IFLAG_UART1, zero

        .balign 4
mainloop:
ml_test_flags:  bnez IFLAG_RPT, ml_alarm # Check the RISC-V platform timer int. flag
                bnez IFLAG_GPIO, ml_gpio_pressed # Check the GPIO interrupt flag
                bnez IFLAG_UART1, ml_uart1_msg # Check the UART1 interrupt flag
                j mainloop          # Jump mainloop forever
ml_alarm:       li a0, PIN_AUDIO    # PWM pin a0 (GPIOx)
                la a1, wt_saw       # Wavetable base address a1
                li a2, 512          # Wavetable size a2
                li a3, 100          # Wavetable repetitions a3
                li a4, 10           # Small delay in µs a4
                jal pwm_play_wt     # Play wavetable
                li a0, DELAY_MS     # Pause
                jal delay_ms_t0
                li a0, PIN_AUDIO    # PWM pin a0 (GPIOx)
                jal pwm_play_wt     # Play wavetable
                li a0, DELAY_MS     # Pause
                jal delay_ms_t0
                mv IFLAG_RPT, zero  # Clear the rpt interrupt flag
                j mainloop          # Jump mainloop forever
ml_gpio_pressed: jal timerr_clr     # Clear MTIME (RISC-V platform timer)
                li a0, ALARM_US     # Set the alarm time MTIMECMP
                mv a1, zero
                jal timerr_write_cmp
                li a0, 100          # Delay to avoid push-button bouncing (optional)
                jal delay_ms
                mv IFLAG_GPIO, zero # Clear the GPIO interrupt flag
                j mainloop          # Jump mainloop forever

ml_uart1_msg:   mv a0, IFLAG_UART1
                jal uart1_write_byte
                jal uart1_printsp
                mv IFLAG_UART1, zero  # Clear the GPIO interrupt flag
                j mainloop          # Jump mainloop forever

        .balign 4
/* Core0 interrupt service routine */
isr:            m_push_ra_a0___a3
                csrr a0, MCAUSE     # MSB in MCAUSE is 1 if interrupt (neg. number)
                bgez a0, isr_ret    # If mcause >= 0: exception, not an interrupt, out
                #jal uart1_print_4byte_hex
                #jal uart1_printsp
                andi a0, a0, 0x00F  # Mask nibble
                li a1, 3            # Check interrupt source 3 = software interrupt
                beq a0, a1, isr_handle_soft
                li a1, 7            # 7 = timer interrupt
                beq a0, a1, isr_handle_rpt
                li a1, 11           # 11 = external interrupt
                beq a0, a1, isr_handle_ext
                j isr_ret
isr_handle_soft: # Code for software interrupt
                j isr_ret           # Get out
isr_handle_rpt: li IFLAG_RPT, 1     # Set the global IFLAG_RPT for alarm in mainloop
                li a1, 0xFFFFFFFF   # Needed to clear pending int. MTIP in MIP
                jal timerr_write_cmp
                #jal mclr_timerri    # Disable RISC-V_timer interrupt
                j isr_ret           # Get out
isr_handle_ext: csrr a0, MEINEXT    # Returns ext. interrupt number shifted by 2
                andi a0, a0, 0x0FF
                #jal uart1_print_byte_hex
                #jal uart1_printsp
                li a1, IO_IRQ_BANK0 # GPIO interrupt 21 = 0x15
                slli a1, a1, 2      # Shift by 2 (0x54)
                beq a0, a1, isr_handle_gpio
                li a1, UART1_IRQ    # UART1 interrupt 34 = 0x22
                slli a1, a1, 2      # Shift by 2 (0x88)
                beq a0, a1, isr_handle_uart1
                j isr_ret           # Get out
isr_handle_gpio: li IFLAG_GPIO, 1   # Set the global IFLAG_GPIO
                li a0, PIN_PB0     # Acknowledge Interrupt
                li a1, EDGE_LOW
                jal gpio_int_ack
                j isr_ret           # Get out
isr_handle_uart1: jal uart1_read_byte
                mv IFLAG_UART1, a0  # Set the global IFLAG_UART1
isr_ret:        m_pop_ra_a0___a3
                mret                # Return from interrupt
