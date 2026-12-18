### srs_dma.S
### weigu.lu
### Here we collect subroutines to use Direct Memory Access

### - init_dma                  - Deasserts DMA reset
### - init_dma_chx              - Initialize DMA channel x
### - dma_chx_enable            - Enable DMA channel x
### - dma_chx_disable           - Disable DMA channel x
### - dma_chx_set_datasize      - Set the data size of DMA channel x
### - dma_chx_copy_m2m          - DMA channel x copy values from memory to memory
### - dma_chx_send_m2pwm_t      - DMA chx, send values from memory to PWM ch. (+ trigger)
### - dmax2_chx_send_m2pwm      - DMAx2: Send values from memory to PWM ch. (no trig.)
### - dmax2_chx_ctrl_t          - DMAx2: Control DMA channel x and start transfer
### - dmax2_chx_send_m2pio      - DMAx2: Send values from memory to PIO (no trigger)
### - dmax2_chx_send_m2pio_t    - DMAx2: Send values from memory to PIO (+ trigger)
### - dma_chx_refresh_raddr_cnt - Refresh the CHx_READ ADDR and the CHx_TRANS_COUNT reg.
### - dma_chx_set_int0          - Enable INT0 for DMA channel x
### - dma_chx_clr_int0          - Disable INT0 for DMA channel x
###
### HELPER
### - fill_mem_byte          - Fill a part of the memory with a byte value
### - fill_mem_hword         - Fill a part of the memory with a half-word value
### - fill_mem_word          - Fill a part of the memory with a word value
### - pump_wt_b2dhw          - Expand byte wt (FLASH) to double half-word wt (RAM)
### - copy_wt_b2b            - 1:1 Copy of byte wavetable to SRAM
### - pump_wt_hw2dhw         - Expand half-word wt (FLASH) to double half-word wt (RAM)
###
### MEMORY (words/bytes)
### - dma_table_1 (64/256)
### - dma_table_2 (64/256)
### - byte_wt (64/256)
### - word_wt_256 (256/1024)
### - word_wt_2048 (2048/8192)
### - word_wt_2048_2 (2048/8192)
### - byte_wt_addr (1/4)
### - word_wt_addr (1/4)
### - word_wt_addr_2 (1/4)

#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine init_dma
   No parameter
   Deasserts DMA reset.
   Needed before accessing e.g. DMA interrupt register!! */
        .global init_dma            # Make visible to linker (if needed)
init_dma:       m_push_ra
                jal handle_reset_dma
                m_pop_ra
                ret


/* Subroutine init_dma_chx
   Parameter a0 = DMA channel (0-15)
   Parameter a1 = DATA_SIZE (0 = byte, 1 = half-word, 2 = word)
   Parameter a2 = INCR_READ/WRITE (0x5 = both, 0x1 = read, 0x4 = write)
   Parameter a3 = RING_SIZE (2^a3)
   Parameter a4 = RING_SEL
   Parameter a5 = CHAIN_TO
   Parameter a6 = TREQ_SEL
   Initialize DMA channel x.
   Create the word for the control register with 6 parameter. */
        .global init_dma_chx        # Make visible to linker (if needed)
init_dma_chx:   m_push_ra_a0___t0
                jal handle_reset_dma
                li a7, 0x40         # Calculate offset for channel register
                mul a0, a0, a7
                li a7, DMA_CH0_AL1_CTRL_C # Calculate channel Ctrl reg. AL1 address
                add a7, a7, a0      # We use alias 1 (no triggering) and atomic clear
                li t0, DMA_CH0_AL1_CTRL_S # Calculate channel Ctrl reg. AL1 address
                add t0, t0, a0      # We use alias 1 (no triggering) and atomic set
                li a0, 0x03ffffff   # Clear bits (spare flags and reserved bits)
                sw a0, 0(a7)        # Atomic clear
                slli a1, a1, 2      # DATA_SIZE to the right place
                slli a2, a2, 4      # INCR_READ/WRITE to the right place
                slli a3, a3, 8      # RING_SIZE to the right place
                slli a4, a4, 12     # RING_SIZE to the right place
                slli a5, a5, 13     # CHAIN_TO to the right place
                slli a6, a6, 17     # TREQ_SEL to the right place
                add a6, a6, a1      # Sum everything up
                add a6, a6, a2
                add a6, a6, a3
                add a6, a6, a4
                add a6, a6, a5
                sw a6, 0(t0)        # Set the bits (atomic set)
                m_pop_ra_a0___t0
                ret

/* Subroutine dma_chx_enable
   Parameter a0 = DMA channel (0-15)
   Enable DMA channel x. */
        .global dma_chx_enable      # Make visible to linker (if needed)
dma_chx_enable: m_push_ra_a0_a1
                li a1, 0x40         # Calculate offset for channel register
                mul a0, a0, a1
                li a1, DMA_CH0_AL1_CTRL_S # Calculate channel Ctrl reg. AL1 address
                add a1, a1, a0      # We use alias 1 (no triggering)
                li a0, 1
                sw a0, 0(a1)        # Set the bits
                m_pop_ra_a0_a1
                ret

/* Subroutine dma_chx_disable
   Parameter a0 = DMA channel (0-15)
   Disable DMA channel x. */
        .global dma_chx_disable     # Make visible to linker (if needed)
dma_chx_disable: m_push_ra_a0_a1
                li a1, 0x40         # Calculate offset for channel register
                mul a0, a0, a1
                li a1, DMA_CH0_AL1_CTRL_C # Calculate channel Ctrl reg. AL1 address
                add a1, a1, a0      # We use alias 1 (no triggering)
                li a0, 1
                sw a0, 0(a1)        # Set the bits
                m_pop_ra_a0_a1
                ret

/* Subroutine dma_chx_set_datasize
   Parameter a0 = DMA channel (0-15)
   Parameter a1 = Data size (0 = byte, 1 = half-words, 2 = words)
   Set the data size of DMA channel x. */
        .global dma_chx_set_datasize # Make visible to linker (if needed)
dma_chx_set_datasize: m_push_ra_a0___a3
                li a2, 0x40         # Calculate offset for channel register
                mul a0, a0, a2
                li a2, DMA_CH0_AL1_CTRL_C # Calculate channel Ctrl reg. AL1 address
                add a2, a2, a0      # Atomic CLR, we use alias 1 (no triggering)
                li a3, DMA_CH0_AL1_CTRL_S # Calculate channel Ctrl reg. AL1 address
                add a3, a3, a0      # Atomic SET, we use alias 1 (no triggering)
                li a0, 0x0000000c   # Clear 2 data bits
                sw a0, 0(a2)
                slli a1, a1, 2      # DATA_SIZE to the right place
                sw a1, 0(a3)
                m_pop_ra_a0___a3
                ret

/* Subroutine dma_chx_copy_m2m
   Parameter a0 = DMA channel x
   Parameter a1 = Start address first memory block
   Parameter a2 = Start address second memory block
   Parameter a3 = Number of values to copy
   DMA channel x, copy values from memory to memory.
   The values datatype can be bytes, half-words or words (defined in DMA Ctrl reg.). */
        .global dma_chx_copy_m2m       # Make visible to linker (if needed)
dma_chx_copy_m2m: m_push_ra_a0___a4
                li a4, 0x40         # Calculate offset for channel register
                mul a0, a0, a4
                li a4, DMA_CH0_READ_ADDR
                add a4, a4, a0      # Calculate DMA chx register
                sw a1, 0(a4)
                li a4, DMA_CH0_WRITE_ADDR
                add a4, a4, a0      # Calculate DMA chx register
                sw a2, 0(a4)
                li a4, DMA_CH0_AL1_TRANS_COUNT_TRIG # We use alias 1 to trigger DMA
                add a4, a4, a0      # Calculate DMA chx register
                sw a3, 0(a4)
                m_pop_ra_a0___a4
                ret

/* Subroutine dma_chx_send_m2pwm_t
   Parameter a0 = DMA channel x
   Parameter a1 = GPIOx
   Parameter a2 = Start address first memory block (wavetable)
   Parameter a3 = Number of values to copy
   DMA channel x, send values from memory to PWM channel and trigger DMA transfer. */
        .global dma_chx_send_m2pwm_t # Make visible to linker (if needed)
dma_chx_send_m2pwm_t: m_push_ra_a0___a4
                li a4, 0x40         # Calculate offset for channel register
                mul a0, a0, a4
                li a4, DMA_CH0_READ_ADDR
                add a4, a4, a0      # Calculate chx register
                sw a2, 0(a4)
                li a4, DMA_CH0_TRANS_COUNT
                add a4, a4, a0      # Calculate chx register
                sw a3, 0(a4)
                li a4, DMA_CH0_AL2_WRITE_ADDR_TRIG # Use alias to start (trigger)
                add a4, a4, a0      # Calculate chx register
                mv a0, a1           # GPIOx to a0
                jal pwm_calc_ch_base # Ret: a1 = ch A/B (0/1), pwm chx base addr.in a2
                addi a2, a2, 0xc    # Add 3*4= 12 (0xc) to reach CC register
                sw a2, 0(a4)
                m_pop_ra_a0___a4
                ret

/* Subroutine dmax2_chx_send_m2pwm
   Parameter a0 = DMA channel x
   Parameter a1 = GPIOx
   Parameter a2 = Start address first memory block (wavetable)
   Parameter a3 = Number of values to copy
   DMAx2: Send values from memory to PWM channel (no trigger). */
        .global dmax2_chx_send_m2pwm # Make visible to linker (if needed)
dmax2_chx_send_m2pwm: m_push_ra_a0___a4
                li a4, 0x40         # Calculate offset for channel register
                mul a0, a0, a4
                li a4, DMA_CH0_READ_ADDR
                add a4, a4, a0      # Calculate DMA chx register
                sw a2, 0(a4)
                li a4, DMA_CH0_TRANS_COUNT
                add a4, a4, a0      # Calculate DMA chx register
                sw a3, 0(a4)
                li a4, DMA_CH0_WRITE_ADDR
                add a4, a4, a0      # Calculate DMA chx register
                mv a0, a1
                jal pwm_calc_ch_base # Slice in a0, pwm ch. base address in a2
                addi a2, a2, 0xc    # Add 3*4= 12 (0xc) to reach CC register
                sw a2, 0(a4)
                m_pop_ra_a0___a4
                ret

/* Subroutine dmax2_chx_ctrl_t
   Parameter a0 = DMA channel x
   Parameter a1 = Memory address of 1 word containing the address of the wavetable
   DMAx2: Configure a control DMA channel and start the DMA transfer. */
        .global dmax2_chx_ctrl_t      # Make visible to linker (if needed)
dmax2_chx_ctrl_t: m_push_ra_a0___a3
                li a3, 0x40         # Calculate offset for channel register
                mul a0, a0, a3
                li a3, DMA_CH0_READ_ADDR  # Load base
                add a3, a3, a0      # Calculate DMA chx register
                sw a1, 0(a3)
                li a2, DMA_CH0_READ_ADDR  # DMA_CH0_READ_ADDR = 0x50000000
                li a3, DMA_CH0_WRITE_ADDR # Load base
                add a3, a3, a0      # Calculate DMA chx register
                sw a2, 0(a3)        # DMA_CH1_WRITE_ADDR = DMA_CH0_READ_ADDR
                li a2, 1            # Write only 1 value (WT start address)
                li a3, DMA_CH0_AL1_TRANS_COUNT_TRIG # Use alias to start (trigger)
                add a3, a3, a0      # Calculate chx register
                sw a2, 0(a3)
                m_pop_ra_a0___a3
                ret

/* Subroutine dmax2_chx_send_m2pio
   Parameter a0 = DMA channel x
   Parameter a1 = Number of the state machine (0-11)
   Parameter a2 = Start address first memory block (wavetable)
   Parameter a3 = Number of values to copy
   DMAx2: Send values from memory to PWM channel (no trigger). */
        .global dmax2_chx_send_m2pio # Make visible to linker (if needed)
dmax2_chx_send_m2pio: m_push_ra_a0___a5
                li a4, 0x40         # Calculate offset for channel register
                mul a0, a0, a4
                li a4, DMA_CH0_READ_ADDR
                add a4, a4, a0      # Calculate DMA chx register
                sw a2, 0(a4)
                li a4, DMA_CH0_TRANS_COUNT
                add a4, a4, a0      # Calculate DMA chx register
                sw a3, 0(a4)
                li a4, DMA_CH0_WRITE_ADDR
                add a4, a4, a0      # Calculate DMA chx register
                li a5, 4            # Calculate address of PIOx_TXFn
                div a2, a1, a5      # Get PIO number
                rem a3, a1, a5      # Get state machine number in PIOx SMn (0-3)
                slli a2, a2, 20     # Get PIOx_BASE offset from PIO number (a2)
                li a1, 24           # 6 register x 4 byte per SM (0x18)
                mul a1 ,a3, a1      # Get offset for SMn in PIO block (a1)
                li a3, PIO0_TXF0    # Get base address
                add a3, a3, a2      # Add PIOx_BASE offset
                add a3, a3, a1      # Add SMn_base offset
                sw a3, 0(a4)        # Save PIOx_TXFn to DMA_CHx_WRITE_ADDR
                m_pop_ra_a0___a5
                ret

/* Subroutine dmax2_chx_send_m2pio_t
   Parameter a0 = DMA channel x
   Parameter a1 = Number of the state machine (0-11)
   Parameter a2 = Start address first memory block (wavetable)
   Parameter a3 = Number of values to copy
   DMAx2: Send values from memory to PWM channel (no trigger) */
        .global dmax2_chx_send_m2pio_t # Make visible to linker (if needed)
dmax2_chx_send_m2pio_t: m_push_ra_a0___a5
                li a4, 0x40         # Calculate offset for channel register
                mul a0, a0, a4
                li a4, DMA_CH0_READ_ADDR
                add a4, a4, a0      # Calculate DMA chx register
                sw a2, 0(a4)
                li a4, DMA_CH0_TRANS_COUNT
                add a4, a4, a0      # Calculate DMA chx register
                sw a3, 0(a4)
                li a4, DMA_CH0_AL2_WRITE_ADDR_TRIG
                add a4, a4, a0      # Calculate DMA chx register
                li a5, 4            # Calculate address of PIOx_TXFn
                div a2, a1, a5      # Get PIO number
                rem a3, a1, a5      # Get state machine number in PIOx SMn (0-3)
                slli a2, a2, 20     # Get PIOx_BASE offset from PIO number (a2)
                li a1, 24           # 6 register x 4 byte per SM (0x18)
                mul a1 ,a3, a1      # Get offset for SMn in PIO block (a1)
                li a3, PIO0_TXF0    # Get base address
                add a3, a3, a2      # Add PIOx_BASE offset
                add a3, a3, a1      # Add SMn_base offset
                sw a3, 0(a4)        # Save PIOx_TXFn to DMA_CHx_WRITE_ADDR
                m_pop_ra_a0___a5
                ret

/* Subroutine dma_chx_refresh_raddr_cnt
   Parameter a0 = DMA channel x
   Parameter a1 = Start address first memory block (wavetable)
   Parameter a2 = Number of values to copy
   Refresh the CHx_READ ADDR and the CHx_TRANS_COUNT register. */
        .global dma_chx_refresh_raddr_cnt # Make visible to linker (if needed)
dma_chx_refresh_raddr_cnt: m_push_ra_a0___a3
                li a3, 0x40         # Calculate offset for channel register
                mul a0, a0, a3
                li a3, DMA_CH0_READ_ADDR
                add a3, a3, a0      # Calculate DMA chx register
                sw a1, 0(a3)        # Refresh CHx_READ ADDR
                li a3, DMA_CH0_TRANS_COUNT
                add a3, a3, a0      # Calculate DMA chx register
                sw a2, 0(a3)        # Refresh CHx_TRANS_COUNT
                m_pop_ra_a0___a3
                ret


/* Subroutine dma_chx_set_int0
   Parameter a0 = DMA channel x
   Enable INT0 for DMA channel x. */
        .global dma_chx_set_int0        # Make visible to linker (if needed)
dma_chx_set_int0: m_push_ra_a0_a1
                li a1, 1
                sll a0, a1, a0      # Mask for interrupt register
                li a1, DMA_INTE0_S
                sw a0, 0(a1)        # Set GPIO Interrupt
                m_pop_ra_a0_a1
                ret

/* Subroutine dma_chx_clr_int0
   Parameter a0 = DMA channel x
   Disable INT0 for DMA channel x. */
        .global dma_chx_clr_int0        # Make visible to linker (if needed)
dma_chx_clr_int0: m_push_ra_a0_a1
                li a1, 1
                sll a0, a1, a0      # Mask for interrupt register
                li a1, DMA_INTE0_C
                sw a0, 0(a1)        # Set GPIO Interrupt
                m_pop_ra_a0_a1
                ret



/*------ Helper functions-----------------------------------------------------------*/

/* Subroutine fill_mem_byte
   Parameter a0 = Address (pointer) to memory start
   Parameter a1 = Number of bytes to fill (also counter)
   Parameter a2 = Fill byte (e.g. 0x00, 0x01, 0xFF)
   Fill a part of the memory with a byte value. */
        .global fill_mem_byte       # Make visible to linker (if needed)
fill_mem_byte:  m_push_ra_a0_a1
fill_mb_loop:   sb a2, 0(a0)
                addi a0, a0, 1      # Increment address
                addi a1, a1, -1     # Decrement counter
                bnez a1, fill_mb_loop # Stay in loop until counter = 0
                m_pop_ra_a0_a1
                ret

/* Subroutine fill_mem_hword
   Parameter a0 = Address (pointer) to memory start
   Parameter a1 = Number of half-words to fill (also counter)
   Parameter a2 = Fill halfword
   Fill a part of the memory with a half-word value. */
        .global fill_mem_hword      # Make visible to linker (if needed)
fill_mem_hword: m_push_ra_a0_a1
fill_mh_loop:   sh a2, 0(a0)
                addi a0, a0, 2      # Increment address
                addi a1, a1, -1     # Decrement counter
                bnez a1, fill_mh_loop # Stay in loop until counter = 0
                m_pop_ra_a0_a1
                ret

/* Subroutine fill_mem_word
   Parameter a0 = Address (pointer) to memory start
   Parameter a1 = Number of words to fill (also counter)
   Parameter a2 = Fill word
   Fill a part of the memory with a word value. */
        .global fill_mem_word       # Make visible to linker (if needed)
fill_mem_word: m_push_ra_a0_a1
fill_mw_loop:   sw a2, 0(a0)
                addi a0, a0, 4      # Increment address
                addi a1, a1, -1     # Decrement counter
                bnez a1, fill_mw_loop # Stay in loop until counter = 0
                m_pop_ra_a0_a1
                ret

/* Subroutine copy_wt_b2b
   Parameter a0 = Address (pointer) to wavetable start
   Parameter a1 = Address (pointer) to byte table in SRAM
   Parameter a2 = Number of bytes to fill (also counter)
   1:1 Copy of byte wavetable to SRAM. */
        .global copy_wt_b2b         # Make visible to linker (if needed)
copy_wt_b2b:  m_push_ra_a0___a3
copy_wtb2b_loop: lbu a3, 0(a0)      # Get byte
                sb a3, 0(a1)        # Save byte
                addi a0, a0, 1      # Increment address wt
                addi a1, a1, 1      # Increment address RAM wt
                addi a2, a2, -1     # Decrement counter
                bnez a2, copy_wtb2b_loop # Stay in loop until counter = 0
                m_pop_ra_a0___a3
                ret

/* Subroutine pump_wt_b2dhw
   Parameter a0 = Address (pointer) to wavetable start
   Parameter a1 = Address (pointer) to new word wavetable
   Parameter a2 = Number of bytes to fill (also counter)
   Expand byte wavetable (FLASH) to double half-word wavetable (RAM).
   Creates a new word table from a byte table. Needed for the PWM compare register
   that works with half-words channel A on pos. 15:0 and channel B on pos: 31:16. */
        .global pump_wt_b2dhw       # Make visible to linker (if needed)
pump_wt_b2dhw:  m_push_ra_a0___a3
pump_wtb2dhw_loop: lbu a3, 0(a0)
                mv a4, a3
                slli a4, a4, 16
                add a3, a3, a4
                sw a3, 0(a1)
                addi a0, a0, 1      # Increment address wt
                addi a1, a1, 4      # Increment address new word wt
                addi a2, a2, -1     # Decrement counter
                bnez a2, pump_wtb2dhw_loop # Stay in loop until counter = 0
                m_pop_ra_a0___a3
                ret

/* Subroutine pump_wt_hw2dhw
   Parameter a0 = Address (pointer) to wavetable start
   Parameter a1 = Address (pointer) to byte table in SRAM
   Parameter a2 = Number of bytes to fill (also counter)
   Expand half-word wavetable (FLASH) to double half-word wavetable (RAM). */
        .global pump_wt_hw2dhw      # Make visible to linker (if needed)
pump_wt_hw2dhw:  m_push_ra_a0___a3
pump_wthw2dw_loop: lhu a3, 0(a0)
                mv a4, a3
                slli a4, a4, 16
                add a3, a3, a4
                sw a3, 0(a1)
                addi a0, a0, 2      # Increment address hw wt
                addi a1, a1, 4      # Increment address new word wt
                addi a2, a2, -1     # Decrement counter
                bnez a2, pump_wthw2dw_loop # Stay in loop until counter = 0
                m_pop_ra_a0___a3
                ret

        .section .bss.dma, "aw", @nobits # "@nobits" tells ass. this takes 0 disk space
        .balign 4
        # First table with 256 bytes
dma_table_1:
        .space 256
        # Second table with 256 bytes
dma_table_2:
        .space 256
        # Wavetable with 256 bytes
byte_wt:
        .space 256
        # Wavetable with 256 words (1024 bytes); must be aligned to 1024 for ring transf.
        .balign 1024
word_wt_256:
        .space 256*4
        # Wavetable with 2048 words
        .balign 8192
word_wt_2048:
        .space 2048*4
        # Second wavetable with 2048 words
word_wt_2048_2:
        .space 2048*4
        .balign 4
        # Address of a byte wavetable (1 word).
byte_wt_addr:
        .space 4
        # Address of a wavetable (1 word)
word_wt_addr:
        .space 4
        # Address of a wavetable (1 word)
word_wt_addr_2:
        .space 4

        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4
