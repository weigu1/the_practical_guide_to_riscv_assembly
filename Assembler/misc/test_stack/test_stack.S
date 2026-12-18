                li a1, 0x01020311
                li a2, 0x01020322
                li a3, 0x01020333
                li a4, 0x01020344

                mv a0, sp
                jal uart1_println_4byte_hex
                addi sp, sp, -16    # Allocate space on the stack
                sw a1, 12(sp)       # Save the return address of the outer subroutine
                sw a2, 8(sp)       # Save the return address of the outer subroutine
                sw a3, 4(sp)       # Save the return address of the outer subroutine
                sw a4, 0(sp)       # Save the return address of the outer subroutine

                mv a0, sp
                li a1, 20
                jal uart1_print_mem_hex
