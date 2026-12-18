### srs_i2s.S
### weigu.lu
### Here we collect subroutines to use I2S with a PIO state machine and DMA ping pong

### - i2s_init_dmapp           - Initialize 2 DMA channels for ping pong
### - i2s_calc_offset_48k      - Calculate the phase offset for a frequency (48k)
### - i2s_calc_offset_384k     - Calculate the phase offset for a frequency (384k)
### - i2s_calc_mhz_offset_48k  - Calculate the phase offset for a frequency in mHz (48k)
### - i2s_calc_mhz_offset_96k  - Calculate the phase offset for a frequency in mHz (96k)
### - i2s_calc_mhz_offset_192k - Calculate the phase offset for a frequency in mHz (192k)
### - i2s_calc_mhz_offset_384k - Calculate the phase offset for a frequency in mHz (384k)
### - i2s_fill_buff_1wt        - Fill a buffer with DDS data from 1 wavetable (mono)
### - i2s_fill_buff_2wt        - Fill a buffer with DDS data from 2 wavetables (stereo)
###
### MEMORY (words/bytes)
### - i2s_buffer_0 (I2S_BUFFER_SIZE/I2S_BUFFER_SIZE*4)
### - i2s_buffer_1 (I2S_BUFFER_SIZE/I2S_BUFFER_SIZE*4)
### - i2s_pp_flag (1/4)
### - i2s_phase_accu_r (1/4)
### - i2c_phase_offset_r (1/4)
### - i2s_phase_accu_l (1/4)
### - i2c_phase_offset_l (1/4)

#include "rp2350_definitions.S"

.equ I2S_BUFFER_SIZE, 256
.equ I2S_WAVETABLE_SIZE, 2048

        .section .text              # Code section
        .balign 4

/* Subroutine i2s_init_dmapp
   Parameter a0 = First DMA Channel number (Second is +1)
   Initialize 2 DMA channels for ping pong. */
        .global i2s_init_dmapp      # Make visible to linker (if needed)
i2s_init_dmapp: m_push_ra_a0___a6
                li a0, 0            # DMA channel
                li a1, 2            # DATA_SIZE (0 = byte, 1 = half-word, 2 = word)
                li a2, 1            # INCR_READ/WRITE (0x5=both, 0x1=read, 0x4=write)
                li a3, 0            # RING_SIZE (2^a3)
                li a4, 0            # RING_SEL
                li a5, 1            # CHAIN_TO DMA1
                li a6, DREQ_PIO0_TX0 # TREQ_SEL
                jal init_dma_chx
                addi a0, a0, 1      # Second DMA channel = First + 1
                li a5, 0            # CHAIN_TO DMA0
                jal init_dma_chx
                m_pop_ra_a0___a6
                ret

/* Subroutine i2s_calc_offset_48k
   Parameter a0 = Frequency in Hz
   Return value a0 = Word for phase offset (Sample rate 48k)
   Calculate the phase offset to get a certain frequency (48k).
   Phase offset = frequency * 2^32 / sample_rate = frequency * 89478.48533. We use a
   math trick called a partial-product high-multiply avoid division and get a faster
   subroutine! Scaled constant = 2^64^ / sample_rate = 0x15d867c3ece2a. */
        .global i2s_calc_offset_48k    # Make visible to linker (if needed)
i2s_calc_offset_48k: m_push_ra_a1_a2
                li a1, 0x7c3ece2a      # Corrected Lower 32 bits
                li a2, 0x00015d86      # Upper 32 bits
                mulhu   a1, a0, a1     # Multiplicate high 32 bits
                mul     a2, a0, a2     # Multiplicate low 32 bits
                add     a0, a1, a2     # Sum partial products into the return register
                m_pop_ra_a1_a2
                ret

/* Subroutine i2s_calc_offset_384k
   Parameter a0 = Frequency in Hz
   Return value a0 = Word for phase offset (Sample rate 384k)
   Calculate the phase offset to get a certain frequency (384k)
   Phase offset = frequency * 2^32 / sample_rate = frequency * 11184,8107
   We use a math trick called a partial-product high-multiply avoid division and get a
   faster subroutine! Scaled constant = 2^64^ / sample_rate = 0x2bb0cf87d9c5. */
        .global i2s_calc_offset_384k    # Make visible to linker (if needed)
i2s_calc_offset_384k: m_push_ra_a1_a2
                li a1, 0xcf87d9c5      # Corrected Lower 32 bits
                li a2, 0x00002bb0      # Upper 32 bits
                mulhu   a1, a0, a1     # Multiplicate high 32 bits
                mul     a2, a0, a2     # Multiplicate low 32 bits
                add     a0, a1, a2     # Sum partial products into the return register
                m_pop_ra_a1_a2
                ret

/* Subroutine i2s_calc_mhz_offset_48k
   Parameter a0 = Frequency in mHz
   Return value a0 = Word for phase offset (Sample rate 48000000mHz)
   Calculate the phase offset to get a certain frequency
   Phase offset = frequency * 2^32 / sample_rate = frequency * 89.47848533
   We use a math trick called a partial-product high-multiply avoid division and get a
   faster subroutine! Scaled constant = 2^64^ / sample_rate (mHz) = 0x597a7e03ca. */
        .global i2s_calc_mhz_offset_48k # Make visible to linker (if needed)
i2s_calc_mhz_offset_48k: m_push_ra_a1_a2
                li a1, 0x7a7e03ca      # Corrected Lower 32 bits
                li a2, 0x00000059      # Upper 32 bits
                mulhu   a1, a0, a1     # Multiplicate high 32 bits
                mul     a2, a0, a2     # Multiplicate low 32 bits
                add     a0, a1, a2     # Sum partial products into the return register
                m_pop_ra_a1_a2
                ret

/* Subroutine i2s_calc_mhz_offset_96k
   Parameter a0 = Frequency in mHz
   Return value a0 = Word for phase offset (Sample rate 96000000mHz)
   Calculate the phase offset to get a certain frequency
   Phase offset = frequency * 2^32 / sample_rate = frequency * 44.73924266
   We use a math trick called a partial-product high-multiply avoid division and get a
   faster subroutine! Scaled constant = 2^64^ / sample_rate (mHz) = 0x2cbd3f01e5. */
        .global i2s_calc_mhz_offset_96k # Make visible to linker (if needed)
i2s_calc_mhz_offset_96k: m_push_ra_a1_a2
                li a1, 0xbd3f01e5      # Corrected Lower 32 bits
                li a2, 0x0000002c      # Upper 32 bits
                mulhu   a1, a0, a1     # Multiplicate high 32 bits
                mul     a2, a0, a2     # Multiplicate low 32 bits
                add     a0, a1, a2     # Sum partial products into the return register
                m_pop_ra_a1_a2
                ret

/* Subroutine i2s_calc_mhz_offset_192k
   Parameter a0 = Frequency in mHz
   Return value a0 = Word for phase offset (Sample rate 192000000mHz)
   Calculate the phase offset to get a certain frequency
   Phase offset = frequency * 2^32 / sample_rate = frequency * 22.36962133
   We use a math trick called a partial-product high-multiply avoid division and get a
   faster subroutine! Scaled constant = 2^64^ / sample_rate (mHz) = 0x165e9f80f2. */
        .global i2s_calc_mhz_offset_192k # Make visible to linker (if needed)
i2s_calc_mhz_offset_192k: m_push_ra_a1_a2
                li a1, 0x5e9f80f2      # Corrected Lower 32 bits
                li a2, 0x00000016      # Upper 32 bits
                mulhu   a1, a0, a1     # Multiplicate high 32 bits
                mul     a2, a0, a2     # Multiplicate low 32 bits
                add     a0, a1, a2     # Sum partial products into the return register
                m_pop_ra_a1_a2
                ret

/* Subroutine i2s_calc_mhz_offset_384k
   Parameter a0 = Frequency in Hz
   Return value a0 = Word for phase offset (Sample rate 384k)
   Calculate the phase offset to get a certain frequency (384k)
   Phase offset = frequency * 2^32 / sample_rate = frequency * 11,1848107
   We use a math trick called a partial-product high-multiply avoid division and get a
   faster subroutine! Scaled constant = 2^64^ / sample_rate  (mHz) = 0xb2f4fc079. */
        .global i2s_calc_mhz_offset_384k    # Make visible to linker (if needed)
i2s_calc_mhz_offset_384k: m_push_ra_a1_a2
                li a1, 0x2f4fc079      # Corrected Lower 32 bits
                li a2, 0x0000000b      # Upper 32 bits
                mulhu   a1, a0, a1     # Multiplicate high 32 bits
                mul     a2, a0, a2     # Multiplicate low 32 bits
                add     a0, a1, a2     # Sum partial products into the return register
                m_pop_ra_a1_a2
                ret

/* Subroutine i2s_fill_buff_1wt
   Parameter a0 = Address (pointer) to buffer
   Parameter a1 = Address (pointer) to wavetable
   Fill a buffer with DDS data from 1 wavetable (mono).
   We use one wavetable to calculate DDS values for the buffer. The value is duplicated
   and used for both stereo channels. */
        .global i2s_fill_buff_1wt   # Make visible to linker (if needed)
i2s_fill_buff_1wt: m_push_ra_a0___a6
                li a2, I2S_BUFFER_SIZE # Counter
i2s_fill_b1w_loop: la a3, i2s_phase_accu_r
                la a5, i2c_phase_offset_r
                lw a4, 0(a3)        # Get value of i2s_phase_accu_r
                lw a6, 0(a5)        # Get value of i2c_phase_offset_r
                add a4, a4, a6      # Phase_accu = phase_accu + phase_offset
                sw a4, 0(a3)        # Store new phase_accu value back
                srli a3, a4, 21     # Address pointer a3 = phase_accumulator >> 21
                slli a3, a3, 1      # *2 for adjustment for half-words (integer)
                add a4, a1, a3      # Next table address = wt address Base + pointer
                lhu a5, 0(a4)       # Get half-word from table unsigned
                mv a6, a5           # For mono we duplicate audio half-word
                slli a6, a6, 16     # To upper 16 bit copy half-word << 16
                add a5, a5, a6      # Add both half-words to form a word
                sw a5, 0(a0)        # Save to buffer
                addi a0, a0, 4      # Increment buffer address
                addi a2, a2, -1     # Decrement buffer counter
                bnez a2, i2s_fill_b1w_loop # If not zero, stay in loop
                m_pop_ra_a0___a6
                ret

/* Subroutine i2s_fill_buff_2wt
   Parameter a0 = address (pointer) to buffer
   Parameter a1 = address (pointer) to wavetable for the right channel
   Parameter a2 = address (pointer) to wavetable for the left channel
   Fill a buffer with DDS data from 2 wavetables (stereo)
   We use two wavetables, one per channel, to calculate DDS values for the buffer. */
        .global i2s_fill_buff_2wt     # Make visible to linker (if needed)
i2s_fill_buff_2wt: m_push_ra_a0___t0
                li a3, I2S_BUFFER_SIZE # Counter
i2s_fill_b2w_loop: la a4, i2s_phase_accu_r # Process wavetable 0
                la a6, i2c_phase_offset_r
                lw a5, 0(a4)        # Get value of i2s_phase_accu_r
                lw a7, 0(a6)        # Get value of i2c_phase_offset_r
                add a5, a5, a7      # Phase_accu = phase_accu + phase_offset
                sw a5, 0(a4)        # Store new phase_accu value back
                srli a4, a5, 21     # Address pointer a4 = phase_accumulator >> 21
                slli a4, a4, 1      # *2 for adjustment for half-words (integer)
                add a5, a1, a4      # Next table address = wt address Base + pointer
                lhu a6, 0(a5)       # Get half-word wave table 0 from table unsigned (a6)
                la a4, i2s_phase_accu_l # Process wavetable 1
                la t0, i2c_phase_offset_l
                lw a5, 0(a4)        # Get value of i2s_phase_accu_l
                lw a7, 0(t0)        # Get value of i2c_phase_offset_l
                add a5, a5, a7      # Phase_accu = phase_accu + phase_offset
                sw a5, 0(a4)        # Store new phase_accu value back
                srli a4, a5, 21     # Address pointer a4 = phase_accumulator >> 21
                slli a4, a4, 1      # *2 for adjustment for half-words (integer)
                add a5, a2, a4      # Next table address = wt address Base + pointer
                lhu t0, 0(a5)       # Get half-word wave table 1 from table unsigned (t0)
                slli t0, t0, 16     # To upper 16 bit copy half-word << 16
                add a6, a6, t0      # Add both half-words to form a word
                sw a6, 0(a0)        # Save to buffer
                addi a0, a0, 4      # Increment buffer address
                addi a3, a3, -1     # Decrement buffer counter
                bnez a3, i2s_fill_b2w_loop # If not zero, stay in loop
                m_pop_ra_a0___t0
                ret

        .section .bss.i2s, "aw", @nobits # "@nobits" tells ass. this takes 0 disk space
        .balign 1024
         # Two I2S buffers with I2S_BUFFER_SIZE words for I2S
i2s_buffer_0:
        .space I2S_BUFFER_SIZE*4
i2s_buffer_1:
        .space I2S_BUFFER_SIZE*4
        .balign 4
        # Flag used by the ISR to signalize which buffer needs a refill
i2s_pp_flag:
        .space 4
        # Two phase_accu and phase offset variables for both stereo channels
i2s_phase_accu_r:
        .space 4
i2c_phase_offset_r:
        .space 4
i2s_phase_accu_l:
        .space 4
i2c_phase_offset_l:
        .space 4

        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4

