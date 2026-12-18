### srs_interrupts.S
### weigu.lu
### Here we collect subroutines to use interrupts
###
### - mseti              - Set global interrupt bit (MIE) in MSTATUS
### - mclri              - Clear global interrupt bit (MIE) in MSTATUS
### - mset_timerri       - Set rpt interrupt bit (MTIE) in Machine Int. Enable (MIE)
### - mclr_timerri       - Clear rpt interrupt bit (MTIE) in Machine Int. Enable (MIE)
### - mset_exti          - Set external int. bit (MEIE) in Machine Int. Enable (MIE)
### - mclr_exti          - Clear external int. bit (MEIE) in Machine Int. Enable (MIE)
### - mset_meiea         - Set external interrupt bit in the register array (MEIEA)
### - mclr_meiea         - Clear external interrupt bit in the register array (MEIEA)
### - mset_meipra        - Write the priority to the MEIPRA register array
###
### HELPER
### - calc_array         - Calculate word to access an int. in MEIEA, MEIPA or MEIFA

#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine mseti
   No parameter
   Set global interrupt bit (MIE) in MSTATUS (enable interrupts globally). */
        .global mseti               # Make visible to linker (if needed)
mseti:          m_push_ra_a1
                li a1, 1 << B_MSTATUS_MIE # Bit Enable Interrupts globally
                csrs MSTATUS, a1    # Set the interrupt
                m_pop_ra_a1
                ret

/* Subroutine mclri
   No parameter
   Clear global interrupt bit (MIE) in MSTATUS (disable interrupts globally). */
        .global mclri               # Make visible to linker (if needed)
mclri:          m_push_ra_a1
                li a1, 1 << B_MSTATUS_MIE # Bit Enable Interrupts globally
                csrc MSTATUS, a1    # Clear the interrupt
                m_pop_ra_a1
                ret

/* Subroutine mset_timerri
   No parameter
   Set Rpt interrupt bit (MTIE) in Machine Interrupt Enable (MIE). */
        .global mset_timerri        # Make visible to linker (if needed)
mset_timerri:   m_push_ra_a1
                li a1, 1 << B_MIE_MTIE # Bit Rpt Interrupt Enable
                csrs MIE, a1        # Set the interrupt
                m_pop_ra_a1
                ret

/* Subroutine mclr_timerri
   No parameter
   Clear Rpt interrupt bit (MTIE) in Machine Interrupt Enable (MIE). */
        .global mclr_timerri        # Make visible to linker (if needed)
mclr_timerri:   m_push_ra_a1
                li a1, 1 << B_MIE_MTIE # Bit Rpt Interrupt Enable
                csrc MIE, a1        # Clear the interrupt
                m_pop_ra_a1
                ret

/* Subroutine mset_exti
   No parameter
   Set external interrupt bit (MEIE) in Machine Interrupt Enable (MIE). */
        .global mset_exti           # Make visible to linker (if needed)
mset_exti:      m_push_ra_a1
                li a1, 1 << B_MIE_MEIE # Bit Machine External Interrupt Enable
                csrs MIE, a1        # Set the interrupt
                m_pop_ra_a1
                ret

/* Subroutine mclr_exti
   No parameter
   Clear external interrupt bit (MEIE) in Machine Interrupt Enable (MIE). */
        .global mclr_exti           # Make visible to linker (if needed)
mclr_exti:      m_push_ra_a1
                li a1, 1 << B_MIE_MEIE # Bit Machine External Interrupt Enable
                csrc MIE, a1        # Clear the interrupt
                m_pop_ra_a1
                ret

/* Subroutine mset_meiea
   Parameter a0 = External interrupt number (0-51)
   Set external interrupt bit in the register array (MEIEA). */
        .global mset_meiea          # Make visible to linker (if needed)
mset_meiea:     m_push_ra_a0
                jal calc_array      # Calculate the word to access MEIEA
                csrs MEIEA, a0      # Set bit in MEIEA
                m_pop_ra_a0
                ret

/* Subroutine mclr_meiea
   Parameter a0 = External interrupt number (0-51)
   Clear external interrupt bit in the register array (MEIEA). */
        .global mclr_meiea          # Make visible to linker (if needed)
mclr_meiea:     m_push_ra_a0
                jal calc_array      # Calculate the word to access MEIEA
                csrc MEIEA, a0      # Clear bit in MEIEA
                m_pop_ra_a0
                ret

/* Subroutine mset_meipra
   Parameter a0 = External interrupt number (0-51)
   Parameter a1 = Priority value (0-15)
   Write the priority to the MEIPRA register array.
   Set and clear the 4 bits atomically. */
        .global mset_meipra         # Make visible to linker (if needed)
mset_meipra:    m_push_ra_a0___a6
                li a2, 4            # 4 values per window
                div a3, a0, a2      # Get index
                rem a4, a0, a2      # Get remain
                slli a4, a4, 2      # Remain*4
                sll a5, a1, a4      # Window value = priority value << remain*4
                slli a5, a5, 16     # Shift window to upper half word
                add a6, a3, a5      # Add window to index to get word to write
                csrs MEIPRA, a6     # Set bits of the priority in MEIPRA
                not a1, a1          # Get priority value mask to clear bits
                andi a1, a1, 0x00F
                sll a5, a1, a4      # Window value = priority value mask << remain*4
                slli a5, a5, 16     # Shift window to upper half word
                add a6, a3, a5      # Add window to index to get word to write
                csrc MEIPRA, a6     # Clear bits of the priority in MEIPRA
                m_pop_ra_a0___a6
                ret

/*------ Helper functions-----------------------------------------------------------*/

/* Subroutine calc_array
   Parameter a0 = External interrupt number (0-51)
   Return parameter a0 = access word with window and index
   Calculate the word to access an interrupt in MEIEA, MEIPA or MEIFA. */
        .global calc_array        # Make visible to linker (if needed)
calc_array:     m_push_ra_a1___a4
                li a1, 16           # 16 interrupts per window
                div a2, a0, a1      # Get index
                rem a3, a0, a1      # Get remain
                li a4, 1
                sll a3, a4, a3      # Window value = 1 << remain
                slli a3, a3, 16     # Shift window to upper half word
                add a2, a2, a3      # Add window to index to get word to write
                mv a0, a2
                m_pop_ra_a1___a4
                ret
