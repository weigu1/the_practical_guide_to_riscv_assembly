### rp2350_macros.S
### weigu.lu
### Here we collect RP 2350 macros
###
### - h3.block            - h3.unblock
### - m_push_ra           - m_pop_ra
### - m_push_ra_a0        - m_pop_ra_a0
### - m_push_ra_a1        - m_pop_ra_a1
### - m_push_ra_a2        - m_pop_ra_a2
### - m_push_ra_a3        - m_pop_ra_a3
### - m_push_ra_a0_a1     - m_pop_ra_a0_a1
### - m_push_ra_a1_a2     - m_pop_ra_a1_a2
### - m_push_ra_a2_a3     - m_pop_ra_a2_a3
### - m_push_ra_a3_a4     - m_pop_ra_a3_a4
### - m_push_ra_a4_a5     - m_pop_ra_a4_a5
### - m_push_ra_a0___a2   - m_pop_ra_a0___a2
### - m_push_ra_a1___a3   - m_pop_ra_a1___a3
### - m_push_ra_a2___a4   - m_pop_ra_a2___a4
### - m_push_ra_a3___a5   - m_pop_ra_a3___a5
### - m_push_ra_a0___a3   - m_pop_ra_a0___a3
### - m_push_ra_a1___a4   - m_pop_ra_a1___a4
### - m_push_ra_a2___a5   - m_pop_ra_a2___a5
### - m_push_ra_a0___a4   - m_pop_ra_a0___a4
### - m_push_ra_a0___a5   - m_pop_ra_a0___a5
### - m_push_ra_a1___a6   - m_pop_ra_a1___a6
### - m_push_ra_a0___a6   - m_pop_ra_a0___a6
### - m_push_ra_a0___a7   - m_pop_ra_a0___a7
### - m_push_ra_a0___t0   - m_pop_ra_a0___t0
### - m_push_ra_a0___t1   - m_pop_ra_a0___t1
### - m_push_ra_a0___t2   - m_pop_ra_a0___t2
### - m_push_ra_a0___t3   - m_pop_ra_a0___t3
### - m_push_ra_a0___t4   - m_pop_ra_a0___t4
### - m_push_ra_a0___t5   - m_pop_ra_a0___t5
### - m_push_ra_a0___t6   - m_pop_ra_a0___t6

#ifndef MACROS_S
#define MACROS_S

        .section .text              # Code section
        .balign 4

        /****** MACROS *******/

        /****** SEV and WFE commands ************************************************/
        /* Replaces ARM wfe command (mapped to unused instruction spaces) */
        .macro h3.block
                slt x0, x0, x0      # Replaces ARM wfe command
        .endm

        /* Replaces ARM sev command (mapped to unused instruction spaces) */
        .macro h3.unblock
                slt x0, x0, x1      # Replaces ARM sev command
        .endm

        /****** Push Pop return address *********************************************/

        /* Save return address (ra) to stack (alignment 16 byte) */
        .macro  m_push_ra
                addi sp, sp, -16    # Allocate space on the stack
                sw ra, 12(sp)       # Save the return address of the outer subroutine
        .endm

        /* Load return address (ra) from stack (alignment 16 byte) */
        .macro  m_pop_ra
                lw ra, 12(sp)       # Restore the return address
                addi sp, sp, 16     # Deallocate space on the stack
        .endm

        /****** Push Pop return address and 1 register ******************************/

        /* Save return address (ra) and a0 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0
                m_push_ra           # Save ra
                sw a0, 8(sp)        # Save a0
        .endm

        /* Load return address (ra) and a0 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0
                lw a0, 8(sp)        # Restore a0
                m_pop_ra            # Restore ra
        .endm

        /* Save return address (ra) and a1 to stack (alignment 16 byte) */
        .macro  m_push_ra_a1
                m_push_ra           # Save ra
                sw a1, 8(sp)        # Save a1
        .endm

        /* Load return address (ra) and a1 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a1
                lw a1, 8(sp)        # Restore a1
                m_pop_ra            # Restore ra
        .endm

        /* Save return address (ra) and a2 to stack (alignment 16 byte) */
        .macro  m_push_ra_a2
                m_push_ra           # Save ra
                sw a2, 8(sp)        # Save a2
        .endm

        /* Load return address (ra) and a2 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a2
                lw a2, 8(sp)        # Restore a2
                m_pop_ra            # Restore ra
        .endm

        /* Save return address (ra) and a3 to stack (alignment 16 byte) */
        .macro  m_push_ra_a3
                m_push_ra           # Save ra
                sw a3, 8(sp)        # Save a3
        .endm

        /* Load return address (ra) and a3 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a3
                lw a3, 8(sp)        # Restore a3
                m_pop_ra            # Restore ra
        .endm

        /****** Push Pop return address and 2 register ******************************/

        /* Save return address (ra) and a0, a1 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0_a1
                m_push_ra_a0        # Save ra and a0
                sw a1, 4(sp)        # Save a1
        .endm

        /* Load return address (ra) and a0, a1 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0_a1
                lw a1, 4(sp)        # Restore a1
                m_pop_ra_a0         # Restore a0 and ra
        .endm

        /* Save return address (ra) and a1, a2 to stack (alignment 16 byte) */
        .macro  m_push_ra_a1_a2
                m_push_ra_a1        # Save ra and a1
                sw a2, 4(sp)        # Save a2
        .endm

        /* Load return address (ra) and a1, a2 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a1_a2
                lw a2, 4(sp)        # Restore a2
                m_pop_ra_a1         # Restore a1 and ra
        .endm

        /* Save return address (ra), a2 and a3 to stack (alignment 16 byte) */
        .macro  m_push_ra_a2_a3
                m_push_ra_a2        # Save ra and a2
                sw a3, 4(sp)        # Save a3

        .endm

        /* Load return address (ra), a2 and a3 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a2_a3
                lw a3, 4(sp)        # Restore a3
                m_pop_ra_a2         # Restore a2 and ra
        .endm

        /* Save return address (ra), a3 and a4 to stack (alignment 16 byte) */
        .macro  m_push_ra_a3_a4
                m_push_ra           # Save ra
                sw a3, 8(sp)        # Save a3
                sw a4, 4(sp)        # Save a4

        .endm

        /* Load return address (ra), a2 and a3 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a3_a4
                lw a4, 4(sp)        # Restore a4
                lw a3, 8(sp)        # Restore a3
                m_pop_ra            # Restore ra
        .endm

        /* Save return address (ra), a4 and a5 to stack (alignment 16 byte) */
        .macro  m_push_ra_a4_a5
                m_push_ra           # Save ra
                sw a4, 8(sp)        # Save a4
                sw a5, 4(sp)        # Save a5

        .endm

        /* Load return address (ra), a4 and a5 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a4_a5
                lw a5, 4(sp)        # Restore a5
                lw a4, 8(sp)        # Restore a4
                m_pop_ra            # Restore ra
        .endm

        /****** Push Pop return address and 3 register ******************************/

        /* Save return address (ra) and a0-a2 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___a2
                m_push_ra_a0_a1     # Save ra, a0 and a1
                sw a2, 0(sp)        # Save a2
        .endm

        /* Load return address (ra) and a0-a2 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___a2
                lw a2, 0(sp)        # Restore a2
                m_pop_ra_a0_a1      # Restore a1, a0 and ra

        .endm

        /* Save return address (ra) and a1-a3 to stack (alignment 16 byte) */
        .macro  m_push_ra_a1___a3
                m_push_ra_a1_a2     # Save ra, a1 and a2
                sw a3, 0(sp)        # Save a3
        .endm

        /* Load return address (ra) and a1-a3 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a1___a3
                lw a3, 0(sp)        # Restore a3
                m_pop_ra_a1_a2      # Restore a2, a1 and ra
        .endm

        /* Save return address (ra) and a2-a4 to stack (alignment 16 byte) */
        .macro  m_push_ra_a2___a4
                m_push_ra_a2_a3     # Save ra, a2 and a2
                sw a4, 0(sp)        # Save a4
        .endm

        /* Load return address (ra) and a2-a4 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a2___a4
                lw a4, 0(sp)        # Restore a4
                m_pop_ra_a2_a3      # Restore a3, a2 and ra
        .endm

        /* Save return address (ra) and a3-a5 to stack (alignment 16 byte) */
        .macro  m_push_ra_a3___a5
                m_push_ra_a3_a4     # Save ra, a3 and a4
                sw a5, 0(sp)        # Save a5
        .endm

        /* Load return address (ra) and a3-a5 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a3___a5
                lw a5, 0(sp)        # Restore a5
                m_pop_ra_a3_a4      # Restore a3, a4 and ra
        .endm

        /****** Push Pop return address and 4 register ******************************/

        /* Save return address (ra) and a0-a3 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___a3
                addi sp, sp, -32    # Allocate space on the stack
                sw ra, 28(sp)       # Save the return address of the outer subroutine
                sw a0, 24(sp)       # Save a0
                sw a1, 20(sp)       # Save a1
                sw a2, 16(sp)       # Save a2
                sw a3, 12(sp)       # Save a3
        .endm

        /* Load return address (ra) and a0-a3 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___a3
                lw a3, 12(sp)       # Restore a3
                lw a2, 16(sp)       # Restore a2
                lw a1, 20(sp)       # Restore a1
                lw a0, 24(sp)       # Restore a0
                lw ra, 28(sp)       # Restore the return address
                addi sp, sp, 32     # Deallocate space on the stack
        .endm

        /* Save return address (ra) and a1-a4 to stack (alignment 16 byte) */
        .macro  m_push_ra_a1___a4
                addi sp, sp, -32    # Allocate space on the stack
                sw ra, 28(sp)       # Save the return address of the outer subroutine
                sw a1, 24(sp)       # Save a1
                sw a2, 20(sp)       # Save a2
                sw a3, 16(sp)       # Save a3
                sw a4, 12(sp)       # Save a4
        .endm

        /* Load return address (ra) and a1-a4 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a1___a4
                lw a4, 12(sp)       # Restore a4
                lw a3, 16(sp)       # Restore a3
                lw a2, 20(sp)       # Restore a2
                lw a1, 24(sp)       # Restore a1
                lw ra, 28(sp)       # Restore the return address
                addi sp, sp, 32     # Deallocate space on the stack
        .endm

        /* Save return address (ra) and a2-a5 to stack (alignment 16 byte) */
        .macro  m_push_ra_a2___a5
                addi sp, sp, -32    # Allocate space on the stack
                sw ra, 28(sp)       # Save the return address of the outer subroutine
                sw a2, 24(sp)       # Save a2
                sw a3, 20(sp)       # Save a3
                sw a4, 16(sp)       # Save a4
                sw a5, 12(sp)       # Save a5
        .endm

        /* Load return address (ra) and a2-a5 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a2___a5
                lw a5, 12(sp)       # Restore a5
                lw a4, 16(sp)       # Restore a4
                lw a3, 20(sp)       # Restore a3
                lw a2, 24(sp)       # Restore a2
                lw ra, 28(sp)       # Restore the return address
                addi sp, sp, 32     # Deallocate space on the stack
        .endm

        /****** Push Pop return address and 5 register ******************************/

        /* Save return address (ra) and a0-a4 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___a4
                 m_push_ra_a0___a3
                 sw a4, 8(sp)        # Save a4
        .endm

        /* Load return address (ra) and a0-a4 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___a4
                lw a4, 8(sp)        # Restore a4
                m_pop_ra_a0___a3
        .endm

        /****** Push Pop return address and 6 register ******************************/

        /* Save return address (ra) and a0-a5 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___a5
                 m_push_ra_a0___a4
                 sw a5, 4(sp)        # Save a5
        .endm

        /* Load return address (ra) and a0-a5 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___a5
                lw a5, 4(sp)        # Restore a5
                m_pop_ra_a0___a4
        .endm

                /* Save return address (ra) and a1-a6 to stack (alignment 16 byte) */
        .macro  m_push_ra_a1___a6
                addi sp, sp, -32    # Allocate space on the stack
                sw ra, 28(sp)       # Save the return address of the outer subroutine
                sw a1, 24(sp)       # Save a1
                sw a2, 20(sp)       # Save a2
                sw a3, 16(sp)       # Save a3
                sw a4, 12(sp)       # Save a4
                sw a5, 8(sp)        # Save a5
                sw a6, 4(sp)        # Save a6
        .endm

        /* Load return address (ra) and a1-a6 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a1___a6
                lw a6, 4(sp)       # Restore a6
                lw a5, 8(sp)       # Restore a5
                lw a4, 12(sp)       # Restore a4
                lw a3, 16(sp)       # Restore a3
                lw a2, 20(sp)       # Restore a2
                lw a1, 24(sp)       # Restore a1
                lw ra, 28(sp)       # Restore the return address
                addi sp, sp, 32     # Deallocate space on the stack
        .endm


        /****** Push Pop return address and 7 register ******************************/

        /* Save return address (ra) and a0-a6 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___a6
                 m_push_ra_a0___a5
                 sw a6, 0(sp)        # Save a6
        .endm

        /* Load return address (ra) and a0-a6 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___a6
                lw a6, 0(sp)        # Restore a6
                m_pop_ra_a0___a5
        .endm

        /****** Push Pop return address and 8 register ******************************/

        /* Save return address (ra) and a0-a7 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___a7
                addi sp, sp, -48    # Allocate space on the stack
                sw ra, 44(sp)       # Save the return address of the outer subroutine
                sw a0, 40(sp)       # Save a0
                sw a1, 36(sp)       # Save a1
                sw a2, 32(sp)       # Save a2
                sw a3, 28(sp)       # Save a3
                sw a4, 24(sp)       # Save a4
                sw a5, 20(sp)       # Save a5
                sw a6, 16(sp)       # Save a6
                sw a7, 12(sp)       # Save a7
        .endm

        /* Load return address (ra) and a0-a7 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___a7
                lw a7, 12(sp)       # Restore a7
                lw a6, 16(sp)       # Restore a6
                lw a5, 20(sp)       # Restore a5
                lw a4, 24(sp)       # Restore a4
                lw a3, 28(sp)       # Restore a3
                lw a2, 32(sp)       # Restore a2
                lw a1, 36(sp)       # Restore a1
                lw a0, 40(sp)       # Restore a0
                lw ra, 44(sp)       # Restore the return address
                addi sp, sp, 48     # Deallocate space on the stack
        .endm

        /****** Push Pop return address and 9 register ******************************/

        /* Save return address (ra) and a0-a7 and t0 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___t0
                m_push_ra_a0___a7
                sw t0, 8(sp)       # Save t0
        .endm

        /* Load return address (ra) and a0-a7 and t0 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___t0
                lw t0, 8(sp)       # Restore t0
                m_pop_ra_a0___a7
        .endm

        /****** Push Pop return address and 10 register *****************************/

        /* Save return address (ra) and a0-a7 and t0-t1 to stack (al. 16 byte) */
        .macro  m_push_ra_a0___t1
                m_push_ra_a0___t0
                sw t1, 4(sp)       # Save t1
        .endm

        /* Load return address (ra) and a0-a7 fand t0-t1 from stack (al. 16 byte) */
        .macro  m_pop_ra_a0___t1
                lw t1, 4(sp)       # Restore t1
                m_pop_ra_a0___t0
        .endm

        /****** Push Pop return address and 11 register *****************************/

        /* Save return address (ra) and a0-a7 and t0-t2 to stack (al. 16 byte) */
        .macro  m_push_ra_a0___t2
                m_push_ra_a0___t1
                sw t2, 0(sp)       # Save t2
        .endm

        /* Load return address (ra) and a0-a7 fand t0-t2 from stack (al. 16 byte) */
        .macro  m_pop_ra_a0___t2
                lw t2, 0(sp)       # Restore t2
                m_pop_ra_a0___t1
        .endm

        /****** Push Pop return address and 12 register ******************************/

        /* Save return address (ra) and a0-t3 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___t3
                addi sp, sp, -64    # Allocate space on the stack
                sw ra, 60(sp)       # Save the return address of the outer subroutine
                sw a0, 56(sp)       # Save a0
                sw a1, 52(sp)       # Save a1
                sw a2, 48(sp)       # Save a2
                sw a3, 44(sp)       # Save a3
                sw a4, 40(sp)       # Save a4
                sw a5, 36(sp)       # Save a5
                sw a6, 32(sp)       # Save a6
                sw a7, 28(sp)       # Save a7
                sw t0, 24(sp)       # Save t0
                sw t1, 20(sp)       # Save t1
                sw t2, 16(sp)       # Save t2
                sw t3, 12(sp)       # Save t3
        .endm

        /* Load return address (ra) and a0-t3 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___t3
                lw t3, 12(sp)       # Restore t3
                lw t2, 16(sp)       # Restore t2
                lw t1, 20(sp)       # Restore t1
                lw t0, 24(sp)       # Restore t0
                lw a7, 28(sp)       # Restore a7
                lw a6, 32(sp)       # Restore a6
                lw a5, 36(sp)       # Restore a5
                lw a4, 40(sp)       # Restore a4
                lw a3, 44(sp)       # Restore a3
                lw a2, 48(sp)       # Restore a4
                lw a1, 52(sp)       # Restore a5
                lw a0, 56(sp)       # Restore a0
                lw ra, 60(sp)       # Restore the return address
                addi sp, sp, 64     # Deallocate space on the stack
        .endm

        /****** Push Pop return address and 13 register ******************************/

        /* Save return address (ra) and a0-t4 to stack (alignment 16 byte) */
        .macro  m_push_ra_a0___t4
                m_push_ra_a0___t3
                sw t4, 8(sp)       # Save t4
        .endm

        /* Load return address (ra) and a0-t4 from stack (alignment 16 byte) */
        .macro  m_pop_ra_a0___t4
                lw t4, 8(sp)       # Restore t4
                m_pop_ra_a0___t3
        .endm

        /****** Push Pop return address and 14 register *****************************/

        /* Save return address (ra) and a0-t5 to stack (al. 16 byte) */
        .macro  m_push_ra_a0___t5
                m_push_ra_a0___t4
                sw t5, 4(sp)       # Save t5
        .endm

        /* Load return address (ra) and a0-t5 from stack (al. 16 byte) */
        .macro  m_pop_ra_a0___t5
                lw t5, 4(sp)       # Restore t5
                m_pop_ra_a0___t4
        .endm

        /****** Push Pop return address and 15 register *****************************/

        /* Save return address (ra) and a0-t6 to stack (al. 16 byte) */
        .macro  m_push_ra_a0___t6
                m_push_ra_a0___t5
                sw t5, 0(sp)       # Save t5
        .endm

        /* Load return address (ra) and a0-t6 from stack (al. 16 byte) */
        .macro  m_pop_ra_a0___t6
                lw t5, 0(sp)       # Restore t5
                m_pop_ra_a0___t5
        .endm
#endif
