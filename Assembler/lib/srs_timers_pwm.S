### srs_timers_pwm.S
### weigu.lu
### Here we collect all subroutines to use the timers including PWM
###
### - init_3_timers         - Init TIMER0, TIMER1 and RISC-V platform timer (1us)
### TIMER0
### - init_timer0           - Initialize TIMER0 (1us)
### - timer0_set_tick       - Start the system TIMER0 tick generator
### - timer0_clr            - Clear the counter (64 bit)
### - micros_32             - Return Timer0 32 lowest bit value
### - micros_64             - Return Timer0 64 bit value
### - millis_32             - Return Timer0 lowest word/1000
### - millis_64             - Return Timer0 64 bit value/1000
### TIMER1
### - init_timer1           - Initialize TIMER1 (1us)
### - timer1_set_tick       - Start the system TIMER1 tick generator
### RISC-V platform timer
### - init_timerr           - Initialize RISC-V platform timer (1us)
### - timerr_set_tick       - Start the RISC-V platform timer tick generator
### - timerr_set_fs         - Set the RISC-V platform timer to fullspeed (sys_clk)
### - timerr_read           - Read 64 bit MTIME value of the RISC-V platform timer
### - timerr_write          - Write 64 bit MTIME value to the RISC-V platform timer
### - timerr_clr            - Set RISC-V platform timer to zero
### - timerr_write_cmp      - Write 64 bit value to RISC-V timer compare register
### PWM
### - init_pwm              - Initialize PWM for GPIOx for RP2350A! (32 GPIO)
### - pwm_calc_ch_base      - Calculate the base address of CHx from GPIOx (RP2350A)
### - pwm_change_top        - PWM change top value (only RP2350A!)
### - pwm_change_comp       - PWM change CC value (only RP2350A!)
### - pwm_play_wt           - Play a wavetable

#include "rp2350_definitions.S"
#include "srs_math.S" /* Needed for millis_64 */

        .section .text              # Code section
        .balign 4

/* Subroutine init_3_timers
   No parameter
   Initialize TIMER0, TIMER1 and RISC-V platform timer (1us)
   Deassert resets for TIMER0 and TIMER1. Start 3 ticks generators (1us)
   for TIMER0, TIMER1 and RISC-V platform timer. */
        .global init_3_timers       # Make visible to linker (if needed)
init_3_timers:   m_push_ra
                jal handle_reset_timer0 # Deassert resets
                jal handle_reset_timer1
                jal timer0_set_tick # Start the system TIMER0 tick generator
                jal timer1_set_tick # Start the system TIMER1 tick generator
                jal timerr_set_tick # Start the RISC-V platform timer tick generator
                m_pop_ra
                ret

/****** TIMER0 ********************************************************************/

/* Subroutine init_timer0
   No parameter
   Initialize TIMER0 (1us)
   Deassert resets for TIMER0 and start its ticks generator (1us). */
        .global init_timer0         # Make visible to linker (if needed)
init_timer0:    m_push_ra
                jal handle_reset_timer0 # Deassert reset
                jal timer0_set_tick # Start the system TIMER0 tick generator
                m_pop_ra
                ret

/* Subroutine timer0_set_tick
   No parameter
   Enable the tick generator (1us) for the system timer 0.
   Stop the generator, set cycles to 12 (12MHz) and restart generator. */
        .global timer0_set_tick     # Make visible to linker (if needed)
timer0_set_tick: m_push_ra_a1_a2
                li a1, TICK_T0_CTRL_C # Disable tick generator
                li a2, 1 << B_TICK_ENABLE
                sw a2, 0(a1)
                li a1, TICK_T0_CYCLES_S
                li a2, 12           # Set to 1us (ref_clock/12 = 12MHz/12)
                sw a2, 0(a1)
                li a1, TICK_T0_CTRL_S # Enable tick generator
                li a2, 1 << B_TICK_ENABLE
                sw a2, 0(a1)
                m_pop_ra_a1_a2
                ret

/* Subroutine timer0_clr
   No parameter
   Clear the counter (64 bit). */
        .global timer0_clr            # Make visible to linker (if needed)
timer0_clr:     m_push_ra_a0
                li a0, TIMER0_TIMELW
                sw zero, 0(a0)
                li a0, TIMER0_TIMEHW
                sw zero, 0(a0)
                m_pop_ra_a0
                ret

/* Subroutine micros_32
   Return value a0 = Timer0 value (lowest 32 bit)
   Return Timer0 32 lowest bit value. */
        .global micros_32            # Make visible to linker (if needed)
micros_32:      m_push_ra_a1
                li a1, TIMER0_TIMELR
                lw a0, 0(a1)
                m_pop_ra_a1
                ret

/* Subroutine micros_64
   Return value a0 = Timer0 value (lowest 32 bit)
   Return value a1 = Timer0 value (highest 32 bit)
   Return Timer0 64 bit value. */
        .global micros_64            # Make visible to linker (if needed)
micros_64:      m_push_ra_a2
                li a2, TIMER0_TIMELR
                lw a0, 0(a2)
                li a2, TIMER0_TIMEHR
                lw a1, 0(a2)
                m_pop_ra_a2
                ret

/* Subroutine millis_32
   Return value a0 = Timer0 value/1000 (lowest 32 bit)
   Return Timer0 lowest word/1000. */
        .global millis_32            # Make visible to linker (if needed)
millis_32:      m_push_ra_a1
                li a1, TIMER0_TIMELR
                lw a0, 0(a1)
                li a1, 1000
                div a0, a0, a1
                m_pop_ra_a1
                ret

/* Subroutine millis_64
   Return value a0 = Timer0/1000 value (lowest 32 bit)
   Return value a1 = Timer0 value/1000 (highest 32 bit)
   Return Timer0 64 bit value/1000. */
        .global millis_64            # Make visible to linker (if needed)
millis_64:      m_push_ra_a2
                li a2, TIMER0_TIMELR
                lw a0, 0(a2)
                li a2, TIMER0_TIMEHR
                lw a1, 0(a2)
                jal div64_by_1000
                m_pop_ra_a2
                ret

/****** TIMER1 ********************************************************************/

/* Subroutine init_timer1
   No parameter
   Initialize TIMER1 (1us)
   Deassert resets for TIMER1 and start it_s ticks generators (1us). */
        .global init_timer1         # Make visible to linker (if needed)
init_timer1:    m_push_ra
                jal handle_reset_timer1 # Deassert reset
                jal timer1_set_tick # Start the system TIMER0 tick generator
                m_pop_ra
                ret

/* Subroutine timer1_set_tick
   No parameter
   Enable the tick generator (1us) for the system timer 1.
   Stop the generator, set cycles to 12 (12MHz) and restart generator. */
        .global timer1_set_tick     # Make visible to linker (if needed)
timer1_set_tick:  m_push_ra_a1_a2
                li a1, TICK_T1_CTRL_C # Disable tick generator
                li a2, 1 << B_TICK_ENABLE
                sw a2, 0(a1)
                li a1, TICK_T1_CYCLES_S
                li a2, 12           # Set to 1us (ref_clock/12 = 12MHz/12)
                sw a2, 0(a1)
                li a1, TICK_T1_CTRL_S # Enable tick generator
                li a2, 1 << B_TICK_ENABLE
                sw a2, 0(a1)
                m_pop_ra_a1_a2
                ret

/****** RISC-V platform timer *****************************************************/

/* Subroutine init_timerr
   No parameter
   Initialize RISC-V platform timer (1us)
   Call timerr_set_tick. */
        .global init_timerr         # Make visible to linker (if needed)
init_timerr:     m_push_ra
                 jal timerr_set_tick
                 m_pop_ra
                 ret

/* Subroutine timerr_set_tick
   No parameter
   Enable the tick generator (1us) for the RISC-V platform timer
   First set FULLSPEED to zero, so we use ticks. Than stop the generator,
   set cycles to 12 (12MHz) and restart generator. */
        .global timerr_set_tick     # Make visible to linker (if needed)
timerr_set_tick: m_push_ra_a1_a2
                li a1, MTIME_CTRL   # Set FULLSPEED to zero (AND mask)
                lw a2, 0(a1)
                andi a2, a2, ~(1<< B_MTIME_CTRL_FULLSPEED)
                sw a2, 0(a1)
                li a1, TICK_RPT_CTRL_C # Disable tick generator
                li a2, 1 << B_TICK_ENABLE
                sw a2, 0(a1)
                li a1, TICK_RPT_CYCLES_S
                li a2, 12           # Set to 1us (ref_clock/12 = 12MHz/12)
                sw a2, 0(a1)
                li a1, TICK_RPT_CTRL_S # Enable tick generator
                li a2, 1 << B_TICK_ENABLE
                sw a2, 0(a1)
                m_pop_ra_a1_a2
                ret

/* Subroutine timerr_set_fs
   No parameter
   Set the RISC-V platform timer to fullspeed  (system clock). */
        .global timerr_set_fs      # Make visible to linker (if needed)
timerr_set_fs:  m_push_ra_a1_a2
                li a1, MTIME_CTRL
                lw a2, 0(a1)
                ori a2, a2, 1<< B_MTIME_CTRL_FULLSPEED
                sw a2, 0(a1)
                m_pop_ra_a1_a2
                ret

/* Subroutine timerr_read
   No parameter
   Return value a0 = MTIME
   Return value a1 = MTIMEH
   Read 64 bit MTIME value of the RISC-V platform timer.
   Use procedure from data sheet (3.1.8.). */
        .global timerr_read         # Make visible to linker (if needed)
timerr_read:   m_push_ra_a2___a4
                li a2, MTIMEH
                li a3, MTIME
timerr_r_loop:  lw a4, 0(a2)        # Read content MTIMEH
                lw a0, 0(a3)        # Read content MTIME
                lw a1, 0(a2)        # Read again content MTIMEH
                bne a4, a1, timerr_r_loop # If 2 cont. MTIMEH not equal, stay in loop
                m_pop_ra_a2___a4
                ret

/* Subroutine timerr_write
   Parameter a0 = MTIME
   Parameter a1 = MTIMEH
   Write 64 bit MTIME value to the RISC-V platform timer. */
        .global timerr_write        # Make visible to linker (if needed)
timerr_write:   m_push_ra_a2_a3
                li a2, MTIMEH
                li a3, MTIME
                sw a1, 0(a2)        # Save value MTIMEH
                sw a0, 0(a3)        # Save value MTIME
                m_pop_ra_a2_a3
                ret

/* Subroutine timerr_clr
   No parameter
   Set RISC-V platform timer to zero. */
        .global timerr_clr          # Make visible to linker (if needed)
timerr_clr:     m_push_ra_a0_a1
                mv a0, zero
                mv a1, zero
                jal timerr_write
                m_pop_ra_a0_a1
                ret

/* Subroutine timerr_write_cmp
   Parameter a0 = MTIMECMP
   Parameter a1 = MTIMECMPH
   Write 64 bit value to RISC-V platform timer compare register. */
        .global timerr_write_cmp    # Make visible to linker (if needed)
timerr_write_cmp: m_push_ra_a2_a3
                li a2, MTIMECMP
                li a3, 0xFFFFFFFF
                sw a3, 0(a2)
                li a3, MTIMECMPH
                sw a1, 0(a3)
                sw a0, 0(a2)
                m_pop_ra_a2_a3
                ret

/****** PWM ***********************************************************************/

/* Subroutine init_pwm
   Parameter a0 = GPIOx
   Parameter a1 = TOP (top value)
   Parameter a2 = CC (compare value)
   Initialize PWM for GPIOx for RP2350A! (32 GPIO)
   Deassert reset and initialize GPIO for function PWM. Calculate channel base address
   and set the TOP and CC values. Enable PWM. */
        .global init_pwm            # Make visible to linker (if needed)
init_pwm:       m_push_ra_a0___a4
                mv a3, a1           # Save TOP and CC to a3, a4
                mv a4, a2
                jal handle_reset_pwm # Deassert reset
                li a1, M_GPIO_CTRL_FUNCSEL_PWM
                jal gpio_set_function # Init GPIOx for PWM
                jal pwm_calc_ch_base # Calculate the channel base
                sw a3, M_OFFSET_TOP(a2) # Set TOP (wrap) value
                beqz a1, init_pwm_A # Check if channel A (0)  or B (1)
                slli a4, a4, 16     # CC compare value for B in bits 16:31
init_pwm_A:     sw a4, M_OFFSET_CC(a2) # Set CC compare value
                lw a0, 0(a2)        # Content of CSR to a0
                li a1, 1 << B_CHXCSR_EN # Enable PWM
                or a0, a0, a1
                sw a0, 0(a2)
                m_pop_ra_a0___a4
                ret

/* Subroutine pwm_calc_ch_base
   Parameter a0 = GPIOx
   Return value a0 = slice (0-7)
   Return value a1 = channel A/B (0/1)
   Return value a2 = channel base address (CSR)
   Calculate the base address of CHx from GPIOx (RP2350A).
   If GPIOx below 16 substract 16. Check if GPIO is odd or even (A/B) and calculate
   slice number (/2). Calculate offset slice*0x14 and add to the PWM base address. */
        .global pwm_calc_ch_base    # Make visible to linker (if needed)
pwm_calc_ch_base: m_push_ra_a3
                li a1,16            # Calculate slice to use in a0, A/B (0/1) in a1
                blt a0, a1, pwm_calc_chb_lt16
                sub a0, a0, a1      # GPIOx below 16 substract 16
pwm_calc_chb_lt16: li a1, 1         # Check if odd or even (a1)
                and a1, a0, a1
                srli a0, a0, 1      # Divide by 2 to get slice in a0
                li a3, 0x14         # Offset to calculate CHx base *0x14 (5*4)
                mul a3, a0, a3      # Slice (0-7) * offset
                li a2, PWM_BASE
                add a2, a2, a3      # CHx base address of this slice in a2
                m_pop_ra_a3
                ret

/* Subroutine pwm_change_top
   Parameter a0 = GPIOx
   Parameter a1 = Top value
   PWM change top value (only RP2350A!) */
        .global pwm_change_top      # Make visible to linker (if needed)
pwm_change_top: m_push_ra_a0___a3
                mv a3, a1           # Save TOP value
                jal pwm_calc_ch_base # Calculate the channel base
                sw a3, M_OFFSET_TOP(a2) # Set top value
                m_pop_ra_a0___a3
                ret

/* Subroutine pwm_change_comp
   Parameter a0 = GPIOx
   Parameter a1 = CC (compare) value
   PWM change CC value (only RP2350A!). */
        .global pwm_change_comp     # Make visible to linker (if needed)
pwm_change_comp: m_push_ra_a0___a3
                mv a3, a1           # Save CC value
                jal pwm_calc_ch_base # Calculate the channel base
                beqz a1, pwm_changec_A
                slli a3, a3, 16     # Compare value for B in bits 16:31
pwm_changec_A:  sw a3, M_OFFSET_CC(a2) # Set compare value
                m_pop_ra_a0___a3
                ret

/* Subroutine pwm_play_wt
   Parameter a0 = PWM pin (GPIOx)
   Parameter a1 = Wavetable base address
   Parameter a2 = Wavetable size
   Parameter a3 = Wavetable repetitions
   Parameter a4 = Delay in microseconds
   Subroutine to play a wavetable
   Increment a pointer in a loop to get the right address. Load the wavetable bytes
   into the compare value register. After playing the wavetable (loop) decrement the
   repetitions counter and restart if not zero. */
        .global pwm_play_wt         # Make visible to linker (if needed)
pwm_play_wt:    m_push_ra_a0___t0
                mv a7, a0           # Save PWM pin
                mv t0, a1           # Save wavetable base address to t0
pwm_pwt_start:  li a5, 0            # Wavetable byte pointer
pwm_pwt_loop:   add a6, t0, a5      # Address = base address + pointer
                mv a0, a7           # Restore PWM pin (GPIOx)
                lbu a1, 0(a6)       # Get byte from memory
                jal pwm_change_comp # PWM set compare level
                addi a5, a5, 1      # Increment pointer
                mv a0, a4           # Delay time from potentiometer 0-127
                jal delay_us_t0     # Delay
                blt a5, a2, pwm_pwt_loop # If pointer less than wt size, stay in loop
                addi a3, a3, -1     # Decrement repetitions counter
                bnez a3, pwm_pwt_start # If not zero, restart
                m_pop_ra_a0___t0
                ret
