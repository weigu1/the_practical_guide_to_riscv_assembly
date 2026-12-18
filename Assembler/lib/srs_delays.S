### srs_delays.S
### weigu.lu
### Here we collect delay subroutines
###
### - delay_ms       - Sleep for a0 milliseconds
### - delay_us_t0    - Sleep for a0 microseconds using Timer0
### - delay_ms_t0    - Sleep for a0 milliseconds using Timer0

#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine delay_ms
   Parameter a0 = delay in ms
   Check if XOSC or PLL. Calculate counter and decrement to zero.
   With 1000000 we got 3 MHz (167ms). So we need to multiply with
   1000000/166.6667 = 6000. For 150MHz (PLL) it is 12.5 times more (75000)   */
        .global delay_ms            # Make visible to linker (if needed)
delay_ms:       li a5, CLK_SYS_CTRL # Load the address of CLK_SYS_CTRL
                lw a6, 0(a5)        # Read current value
                li a5, 6000         # factor = 1000000/166.667 = 6000
                li a7, 1 << B_CLK_SYS_CTRL_SRC # check bit 0 (source)
                and a6, a6, a7      # clear other bits
                bne a6, a7, delay_ms_mul # if 1 PLL else XOSC
                li a5, 75000        # factor = 75000 (for 150MHz)
delay_ms_mul:   mul a0, a0, a5      # counter = factor*delay in ms
        .balign 4
                nop
delay_ms_loop:  addi a0, a0, -1     # Decrement a0
                bnez a0, delay_ms_loop # Stay in loop until counter = 0
                ret

/* Subroutine delay_us_t0
   Parameter a0 = delay in us
   Subroutine delay_us using Timer0
   Get time, and add a0, wait until timer reaches sum */
        .global delay_us_t0          # Make visible to linker (if needed)
delay_us_t0:    m_push_ra_a0___a2
                li a1, TIMER0_TIMELR
                lw a2, 0(a1)        # Get time
                add a0, a0, a2      # Add time in us (a0), sum in a0
delay_ust0_loop: lw a2, 0(a1)
                blt a2, a0, delay_ust0_loop # short timeout if time+a0 has wrapped
                m_pop_ra_a0___a2
                ret

/* Subroutine delay_ms_t0
   Parameter a0 = delay in ms
   Jumps to delay_us and uses that code */
        .global delay_ms_t0         # Make visible to linker (if needed)
delay_ms_t0:    m_push_ra_a0___a2
                li a1, 1000
                mul a0, a0, a1
                li a1, TIMER0_TIMELR
                lw a2, 0(a1)        # Get time
                add a0, a0, a2      # Add time in us (a0), sum in a0
delay_must0_loop: lw a2, 0(a1)
                blt a2, a0, delay_must0_loop # short timeout if time+a0 has wrapped
                m_pop_ra_a0___a2
                ret
