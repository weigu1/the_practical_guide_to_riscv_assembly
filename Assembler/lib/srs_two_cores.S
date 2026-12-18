### srs_two_cores.S
### weigu.lu
### Here we collect subroutines to use both cores (cores)

### - wake_core1           - Wake core1 with SIO FIFO command sequence
### - sio_fifo_drain       - Drain the IN FIFO
### - sio_fifo_write       - Write a word to the Inter-processor FIFO
### - sio_fifo_read        - Read a word from the Inter-processor FIFO
###
### MEMORY (words/bytes)
### - tc_dbuff_index (1/4)
### - tc_dbuff0 (DOUBLE_BUFFER_SIZE/DOUBLE_BUFFER_SIZE*4)
### - tc_dbuff1 (DOUBLE_BUFFER_SIZE/DOUBLE_BUFFER_SIZE*4)
### - tc_shared_word (1/4)

#include "rp2350_definitions.S"

#ifndef DOUBLE_BUFFER_SIZE
        .equ DOUBLE_BUFFER_SIZE, 8
#endif

        .section .text              # Code section
        .balign 4

/* Subroutine wake_core1
   Parameter a0 = Address of entry point for core1
   Parameter a1 = Address of interrupt routine for core1
   Wake core1 with SIO FIFO command sequence.
   Command sequence: 0, 0, 1, Address ISR, Address stack core1, Address entry point core1
   Read 5.3. Launching code on Processor Core 1 in data sheet.
   Always drain the READ FIFO (from core 1) before sending zero. */
   .global wake_core1               # Make visible to linker (if needed)
wake_core1:     m_push_ra_a0___a3
                mv a3, a0           # Save address of entry point for core1
wake_h1_again:  jal sio_fifo_drain  # Drain the FIFO before sending data
                mv a0, zero         # Send 0
                jal sio_fifo_write
                jal sio_fifo_read   # Read the echo back
                bnez a0, wake_h1_again  # If wrong echo, start over
                jal sio_fifo_drain  # Drain the FIFO before sending data
                mv a0, zero         # Send 0
                jal sio_fifo_write
                jal sio_fifo_read   # Read the echo back
                bnez a0, wake_h1_again  # If wrong echo, start over
                li a2, 1
                mv a0, a2           # Send 1
                jal sio_fifo_write
                jal sio_fifo_read   # Read the echo back
                bne a0, a2, wake_h1_again # If wrong echo, start over
                mv a0, a1           # Address of interrupt routine for core1
                jal sio_fifo_write
                jal sio_fifo_read   # Read the echo back
                bne a0, a1, wake_h1_again # If wrong echo, start over
                la a2, __stack1_top # Load core1 stack pointer
                mv a0, a2
                jal sio_fifo_write
                jal sio_fifo_read   # Read the echo back
                bne a0, a2, wake_h1_again # If wrong echo, start over
                mv a0, a3           # Load address of entry point for core1
                jal sio_fifo_write
                jal sio_fifo_read   # Read the echo back
                bne a0, a3, wake_h1_again # If wrong echo, start over
                m_pop_ra_a0___a3
                ret

/* Subroutine sio_fifo_drain
   Parameter a0 = Word to write to the Inter-processor FIFO
   Drain the IN FIFO.
   We read from FIFO until the flag says that the FIFO is empty. */
        .global sio_fifo_drain      # Make visible to linker (if needed)
sio_fifo_drain: m_push_ra_a0___a2
                li a0, SIO_FIFO_RD  # FIFO read
                li a1, SIO_FIFO_ST
sio_fd_loop:    lw a2, 0(a0)        # Read a word from FIFO
                lw a2, 0(a1)        # Read the status flags
                andi a2, a2, M_SIO_FIFO_ST_VLD # Check Check SIO_FIFO_ST_VLD_BITS (Bit 0)
                bnez a2, sio_fw_loop # Loop until FIFO is empty (Flag = 0)
                # Force a wake-up event on core1 using "Send EVent" sev
                h3.unblock          # Macro replaces ARM sev command
                m_pop_ra_a0___a2
                ret

/* Subroutine sio_fifo_write
   Parameter a0 = Word to write to the Inter-processor FIFO
   Write a word to the Inter-processor FIFO. */
        .global sio_fifo_write      # Make visible to linker (if needed)
sio_fifo_write: m_push_ra_a1_a2
                li a1, SIO_FIFO_ST
sio_fw_loop:    lw a2, 0(a1)        # Read the status flags
                andi a2, a2, M_SIO_FIFO_ST_RDY # Check SIO_FIFO_ST_RDY_BITS (Bit 1)
                beqz a2, sio_fw_loop # Loop until FIFO not full (FIFO_WR ready for data)
                li a1, SIO_FIFO_WR
                sw a0, 0(a1)        # Write data
                # Force wake-up event core1 (sev) as core1 may be waiting for FIFO space
                h3.unblock          # Macro replaces ARM sev command
                m_pop_ra_a1_a2
                ret

/* Subroutine sio_fifo_read
   Return value a0 = Word from the Inter-processor FIFO
   Read a word from the Inter-processor FIFO using polling. */
        .global sio_fifo_read       # Make visible to linker (if needed)
sio_fifo_read:  m_push_ra_a1_a2
                li a1, SIO_FIFO_ST
sio_fr_loop:    lw a2, 0(a1)        # Read the status flags
                andi a2, a2, M_SIO_FIFO_ST_VLD # Check SIO_FIFO_ST_VLD_BITS (Bit 0)
                beqz a2, sio_fr_loop  # Loop until FIFO not empty (FIFO_RD valid)
                li a1, SIO_FIFO_RD
                lw a0, 0(a1)        # Read data
                m_pop_ra_a1_a2
                ret

        .section .bss.two_cores, "aw", @nobits # "@nobits" this takes 0 disk space
        .balign 4
        # Double word buffer with index word
tc_dbuff_index:
        .space 4
tc_dbuff0:
        .space DOUBLE_BUFFER_SIZE*4
tc_dbuff1:
        .space DOUBLE_BUFFER_SIZE*4
        # Shared word for communication with Global Exclusive Monitor
tc_shared_word:
        .space 4

        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4
