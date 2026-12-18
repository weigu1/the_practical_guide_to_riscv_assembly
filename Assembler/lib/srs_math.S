### srs_math.S
### weigu.lu
### Here we collect subroutines for 64 bit math operations
###
### - sub64                 - Subroutine to subtract two 32 bit numbers
### - div64_by_1000         - Subroutine to divide a 64 bit number by 1000

#include "rp2350_definitions.S"

#ifndef SRS_MATH_S
#define SRS_MATH_S

        .section .text              # Code section
        .balign 4

/* Subroutine sub64
   Parameter a0 = Low 32 bits of the 64-bit Minuend (A)
   Parameter a1 = High 32 bits of the 64-bit Minuend (A)
   Parameter a2 = Low 32 bits of the 64-bit Subtrahend (B)
   Parameter a3 = High 32 bits of the 64-bit Subtrahend (B)
   Return value a0 = Low 32 bits of the 64-bit Difference (A - B)
   Return value a1 = High 32 bits of the 64-bit Difference (A - B)
   Subroutine to subtract two 32 bit numbers
   RISC-V does not have a dedicated "subtract with borrow" instruction, so must do this
   manually. */
        .global sub64               # Make visible to linker (if needed)
sub64:          m_push_ra_a2___a5
                sub a4, a0, a2      # Sub lower 32 bit (temporary low result)
                # Detect if a borrow occurred (source u. (a0) < subtracted val.(a2))
                sltu a5, a0, a2     # borrow a5 = (a0 < a2) ? 1 : 0
                sub a1, a1, a3      # a1 = a1 - a3
                sub a1, a1, a5      # a1 = a1 - borrow
                mv a0, a4           # a0 = final low 32 bits
                m_pop_ra_a2___a5
                ret

/* Subroutine div64_by_1000
   Parameter a0 = Low 32 bits of the 64-bit number
   Parameter a1 = High 32 bits of the 64-bit number
   Return value a0 = Low 32 bits of the Quotient (Number / 1000)
   Return value a1 = High 32 bits of the Quotient (Number / 1000)
   Return value a2 = Remainder (Number % 1000)
   Subroutine to divide a 64 bit number by 1000.
   The M extension does not provide a 64 bit division. Because the divisor (1000) is small, the running remainder never get's bigger than a single 32-bit register, so no complex multi-register subtraction math.*/
        .global div64_by_1000       # Make visible to linker (if needed)
div64_by_1000:  m_push_ra_a3___a5
                li a2, 0            # Initialize 32-bit remainder to 0
                li a3, 64           # Set loop counter to 64 bits
                li a4, 1000         # Load the constant divisor (1000)
div64_1000_loop: # 1. Shift the remainder left by 1 and pull in the (MSB) of a1
                slli a2, a2, 1      # remainder = remainder << 1
                srli a5, a1, 31     # Extract MSB from high register (a1)
                or a2, a2, a5       # Append MSB to remainder
                # 2. Shift the 64-bit register pair (a1:a0) left by 1 bit
                slli a1, a1, 1      # Shift high register left
                srli a5, a0, 31     # Extract MSB from low register (a0)
                or a1, a1, a5       # Insert low register's MSB into high register
                slli a0, a0, 1      # Shift low register left
                # 3. Check if the current running remainder >= 1000
                bltu a2, a4, div64_1000_ldec # If remainder < 1000, skip subtraction
                sub a2, a2, a4      # remainder = remainder - 1000
                ori a0, a0, 1       # Set the lowest bit of the quotient to 1
div64_1000_ldec: addi a3, a3, -1     # Decrement loop counter
                bnez a3, div64_1000_loop # Repeat until all 64 bits are processed
                m_pop_ra_a3___a5
                ret

# endif
