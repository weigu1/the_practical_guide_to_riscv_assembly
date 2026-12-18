### srs_resets.S
### weigu.lu
### Here we collect all subroutines to manipulate resets
###
### - handle_resets_gpio    - Handle_resets for GPIO
### - handle_reset_pll_sys  - Handle_reset for SYSTEM PLL
### - handle_reset_pll_usb  - Handle_reset for USB PLL
### - handle_reset_uart0    - Handle_reset for UART0
### - handle_reset_uart1    - Handle_reset for UART1
### - handle_reset_adc      - Handle_reset for ADC
### - handle_reset_timer0   - Handle_reset for TIMER0
### - handle_reset_timer1   - Handle_reset for TIMER1
### - handle_reset_pwm      - Handle_reset for PWM
### - handle_reset_dma      - Handle_reset for PIO0
### - handle_reset_pio0     - Handle_reset for PIO0
### - handle_reset_pio1     - Handle_reset for PIO1
### - handle_reset_pio2     - Handle_reset for PIO2
### - set_clr_resets        - Set and unset subsystem resets in mask (a0)

#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine handle_resets_gpio
   No parameter */
                .global handle_resets_gpio
handle_resets_gpio: m_push_ra_a0
                li a0, (1 << B_RESET_IO_BANK0) | (1 << B_RESET_PADS_BANK0)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_pll_sys
   No parameter */
                .global handle_reset_pll_sys
handle_reset_pll_sys: m_push_ra_a0
                li a0, (1 << B_RESET_PLL_SYS)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_pll_usb
   No parameter */
                .global handle_reset_pll_usb
handle_reset_pll_usb: m_push_ra_a0
                li a0, (1 << B_RESET_PLL_USB)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_uart0
   No parameter */
                .global handle_reset_uart0
handle_reset_uart0: m_push_ra_a0
                li a0, (1 << B_RESET_UART0)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_uart1
   No parameter */
                .global handle_reset_uart1
handle_reset_uart1: m_push_ra_a0
                li a0, (1 << B_RESET_UART1)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_adc
   No parameter */
                .global handle_reset_adc
handle_reset_adc: m_push_ra_a0
                li a0, (1 << B_RESET_ADC)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_timer0
   No parameter */
                .global handle_reset_timer0
handle_reset_timer0: m_push_ra_a0
                li a0, (1 << B_RESET_TIMER0)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_timer1
   No parameter */
                .global handle_reset_timer1
handle_reset_timer1: m_push_ra_a0
                li a0, (1 << B_RESET_TIMER1)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_pwm
   No parameter */
                .global handle_reset_pwm
handle_reset_pwm: m_push_ra_a0
                li a0, (1 << B_RESET_PWM)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_dma
   No parameter */
                .global handle_reset_dma
handle_reset_dma: m_push_ra_a0
                li a0, (1 << B_RESET_DMA)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_pio0
   No parameter */
                .global handle_reset_pio0
handle_reset_pio0: m_push_ra_a0
                li a0, (1 << B_RESET_PIO0)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_pio1
   No parameter */
                .global handle_reset_pio1
handle_reset_pio1: m_push_ra_a0
                li a0, (1 << B_RESET_PIO1)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine handle_reset_pio2
   No parameter */
                .global handle_reset_pio2
handle_reset_pio2: m_push_ra_a0
                li a0, (1 << B_RESET_PIO2)
                jal set_clr_resets # Call subroutine to set+clr the resets, mask in a0
                m_pop_ra_a0
                ret

/* Subroutine set_clr_resets
   Parameter a0 (29 bit) mask with bit set for subsystems to reset
   Set and unset subsystem resets in mask (a0)
   (see rp2350_definitions.S). Check if RESET deasserted. If not reset subsystem
   components (re- and unset subs. resets) and wait for RESET_DONE */
        .global set_clr_resets
set_clr_resets: m_push_ra_a1_a2
                li a1, RESET_DONE       # Load the address of the RESET_DONE reg.
                lw a2, 0(a1)            # Load the current value of RESET_DONE
                and a2, a2, a0          # Mask bits not used
                beq a2, a0, ret_sc_resets # If mask = RESET_DONE we are good, return
                # reset subsystem components
                li a1, RESET_S          # Load the address of the RESET_SET (atomic)
                sw a0, 0(a1)            # Set the bits (atomic)
                # unreset subsystem components
                li a1, RESET_C          # Load the address of the RESET_CLR (atomic)
                sw a0, 0(a1)            # Clr the bit (atomic)
deassert_check: # Check if reset is done
                li a1, RESET_DONE       # Load the address of the RESET_DONE reg.
                lw a2, 0(a1)            # Load the current value of RESET_DONE
                and a2, a2, a0          # Mask bits not used
                bne a2, a0, deassert_check # Wait until rests are deasserted
ret_sc_resets:  m_pop_ra_a1_a2
                ret
