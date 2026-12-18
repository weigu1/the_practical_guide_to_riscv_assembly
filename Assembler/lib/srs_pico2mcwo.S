### srs_mcwo.S
### weigu.lu
### Here we collect subroutines for the mcwo
###
### - mcwo_get_pb_state      - Read pbs every debounce time (debounce) and set state
### - mcwo_handle_pb_leds    - Set the words for the LEDs according to the pb state
### - mcwo_detune_halfnote   - Detune an incoming freq. by ± one half-note (128 steps)
### - mcwo_ring_bell         - Pass a word from core1 to core0 using a doorbell int.
### - mcwo_copy_rainbow      - Copy RGB LED color from rainbow to mcwo_ws2812b table
### - mcwo_i2s_buff_2wt      - Fill a buffer with I2S DDS data from 2 wavetables (stereo)
###
### MEMORY (words/bytes)
### - mcwo_state (1/4)
### - pb_prev_values (2/8)
### - pb_prev_millis (2/8)
### - mcwo_ws2812b (5/20)

#include "rp2350_definitions.S"
# Needed for sub64
#include "srs_math.S"


#ifndef PIN_PB0
        .equ PIN_PB0,        19    # Push-Button 0 (neg logic, left, OSC0)
#endif
#ifndef PIN_PB1
        .equ PIN_PB1,         3    # Push-Button 1 (neg logic, right, OSC1)
#endif
#ifndef DEBOUNCE_MS
        .equ DEBOUNCE_MS,   250    # Wait this time to avoid bouncing
#endif

        .equ YELLOW,         0x33330000
        .equ RED,            0x00330000

        .equ LED_PB1_OFFSET,          0
        .equ LED_POT2_OFFSET,         4
        .equ LED_POT2_OFFSET,         8
        .equ LED_POT0_OFFSET,        12
        .equ LED_PB0_OFFSET,         16

        .section .text              # Code section
        .balign 4

/* Subroutine mcwo_get_pb_state
   No Parameter (input and output in tables)
   Return value a0 state
   Read push-buttons every debounce time (debounce) and set state accordingly.
   This routine is non-blocking and uses millis_64 routine relying on timer 0.
   The state is changed when a push-button is pressed longer than the debounce time. */
        .global mcwo_get_pb_state # Make visible to linker (if needed)
mcwo_get_pb_state: m_push_ra_a1___a6
                la a4, mcwo_state    # Word in memory containing state
                la a5, pb_prev_values # 2 word in memory containing previous pb value
                la a6, pb_prev_millis # 2 word in memory containing previous millis
                # Check if debounce time reached
                lw a2, 0(a6)         # Get previous millis (lowest 32 bit)
                lw a3, 4(a6)         # Get previous millis (highest 32 bit)
                jal millis_64        # Get millis a0 = lowest 32 bit, a1 = highest 32 b.
                jal sub64            # Calculate millis difference (A-B)
                li a2, DEBOUNCE_MS
                blt a0, a2, mcwo_gpbs_ret # If DEBOUNCE_MS not reached, get out
                jal millis_64        # Get millis a0 = lowest 32 bit, a1 = highest 32 b.
                sw a0, 0(a6)         # Save millis (2 words) to previous
                sw a1, 4(a6)
                li a0, PIN_PB0       # Read push-button 0
                jal gpio_in_read
                bnez a0, mcwo_gpbs_pb1 # Not pressed, go on PB1
                lw a1, 0(a5)         # Get previous push-button value
                beq a0, a1, mcwo_gpbs_pb0p # If still pressed, change the state
                sw a0, 0(a5)         # First press: save pressed value (0) to previous
                j mcwo_gpbs_pb1
mcwo_gpbs_pb0p: li a0, 1             # Reset previous value to not pressed (neg. logic)
                sw a0, 0(a5)
                lw a0, 0(a4)
                binvi a0, a0, 0      # Toggle bit 0
                sw a0, 0(a4)
mcwo_gpbs_pb1:  li a0, PIN_PB1       # Read push_button 1
                jal gpio_in_read
                bnez a0, mcwo_gpbs_ret # Not pressed, get out
                lw a1, 4(a5)         # Get previous push-button value
                beq a0, a1, mcwo_gpbs_pb1p # If still pressed, change the state
                sw a0, 4(a5)         # First press: save pressed value (0) to previous
                j mcwo_gpbs_ret
mcwo_gpbs_pb1p: li a0, 1             # Reset previous value to not pressed (neg. logic)
                sw a0, 4(a5)
                lw a0, 0(a4)         # Get state
                binvi a0, a0, 1      # Toggle bit 1
                sw a0, 0(a4)
mcwo_gpbs_ret:  lw a0, 0(a4)         # State to a0
                m_pop_ra_a1___a6
                ret

/* Subroutine mcwo_handle_pb_leds
   Parameter a0 = Push-buttons state
   Set the words for the RGB LEDs (WS2812b) according to the push-button state.
   For state 1 the left push-button LED is YELLOW, for state 2 the right push-button
   LED is RED, and for state 3 both LEDs are on in their color. */
        .global mcwo_handle_pb_leds # Make visible to linker (if needed)
mcwo_handle_pb_leds: m_push_ra_a1___a4
                la a2, mcwo_ws2812b # Get RGB LED table address
core1_l_pbleds: bexti a1, a0, 0     # Bit Extract Immediate
                beqz a1, mcwo_hpbl0off # If 0 LED is off
                li a1, YELLOW       # Else set LED to YELLOW
                sw a1, LED_PB0_OFFSET(a2)
                j mcwo_hpbl1
mcwo_hpbl0off:  sw zero, LED_PB0_OFFSET(a2) # LED off
mcwo_hpbl1:     bexti a1, a0, 1
                beqz a1, mcwo_hpbl1off # If 0 LED is off
                li a1, RED          # Else set LED to RED
                sw a1, LED_PB1_OFFSET(a2)
                j mcwo_hpbl_ret
mcwo_hpbl1off:  sw zero, LED_PB1_OFFSET(a2) # LED off
mcwo_hpbl_ret:  m_pop_ra_a1___a4
                ret

/* Subroutine mcwo_detune_halfnote
   Parameter a0 = Potentiometer value (0-127)
   Parameter a1 = Base frequency in mHz (e.g. 440000)
   Return value a0 = Shifted frequency in mHz
   Detune an incoming frequency by ± one half-note (128 steps).
   To preserve accuracy in 32-bit integer math, the multipliers in the LUT are scaled up
   by 2^16 (65536). */
        .global mcwo_detune_halfnote # Make visible to linker (if needed)
mcwo_detune_halfnote: m_push_ra_a1___a4
                la a2, freq_change_halfnote_lut_128 # Get LUT base address
                sh2add a2, a0, a2   # a2 = a2 + (a0 << 2) -> Point to 4-byte word
                lw a3, 0(a2)        # Load the Q16 fixed-point multiplier
                mulhu a4, a1, a3    # a3:a2 = f0 * Multiplier (will not overflow)
                mul a2, a1, a3      # a2 = Lower 32 bits of (a1 * a3)
                srli a2, a2, 16     # Divide lower word by 16
                slli a4, a4, 16     # Shift higher word in place
                or a0, a2, a4       # Merge both words to correctly scaled 32-bit freq.
                m_pop_ra_a1___a4
                ret

/* Subroutine mcwo_ring_bell
   Parameter a0 = Data word to send to core 0
   Pass safely a word from core 1 to core 0 using a doorbell interrupt. */
        .global mcwo_ring_bell      # Make visible to linker (if needed)
mcwo_ring_bell: m_push_ra_a0___a3
                la a1, tc_shared_word
mcwo_rb_loop:   lr.w  a2, 0(a1)     # Register shared word address with Global Monitor
                sc.w  a3, a0, 0(a1) # Store Conditional: Attempt to overwrite with data
                bnez  a3, mcwo_rb_loop # If a3!=0, wr failed (monitor tripped)! Retry
                 # Data is officially safe in SRAM. Now notify core 0.
                fence w, w          # Ensure data pipeline finishes before doorbell rings
                li a0, SIO_DOORBELL_OUT_SET # Trigger core0 via doorbell
                li a1, 1            # Doorbell0 mask = bit 0
                sw a1, 0(a0)        # Atomic set mask
                li a0, 10           # Give the ISR a little time to handle this!
                jal delay_us_t0
                m_pop_ra_a0___a3
                ret

/* Subroutine mcwo_copy_rainbow
   Parameter a0 = Color value (0-127)
   Parameter a1 = Potentiometer number
   # Copy RGB LED color from rainbow table to mcwo_ws2812b table. */
        .global mcwo_copy_rainbow     # Make visible to linker (if needed)
mcwo_copy_rainbow: m_push_ra_a0___a2
                li a2, 3             # Recalculate pot nr for table (P0=3, P1=2, P2=1)
                sub a1, a2, a1
                la a2, ws2812b_rainbow_lut_128
                sh2add a2, a0, a2    # a2 = a2 + (a0 << 2) -> Point to 4-byte word
                lw a0, 0(a2)         # Get right colour from LUT
                la a2, mcwo_ws2812b
                sh2add a2, a1, a2    # a2 = a2 + (pot nr << 2) -> Point to 4-byte word
                sw a0, 0(a2)         # Store to right place imn mcwo_ws2812b table
                m_pop_ra_a0___a2
                ret

/* Subroutine mcwo_i2s_buff_2wt
   Parameter a0 = address (pointer) to buffer
   Parameter a1 = address (pointer) to wavetable for the right channel
   Parameter a2 = address (pointer) to wavetable for the left channel
   Fill a buffer with DDS data from 2 wavetables (stereo)
   We use two wavetables, one per channel, to calculate DDS values for the buffer. */
       .global mcwo_i2s_buff_2wt     # Make visible to linker (if needed)
mcwo_i2s_buff_2wt: m_push_ra_a0___t5
                # Uncomment to measure time
                 mv s5, a0
                 jal micros_32
                 mv s6, a0
                 mv a0, s5
                # Load values to register
                li a3, I2S_BUFFER_SIZE    # a3 = Counter (buffer size)
                la t0, i2s_phase_accu_r   # t0 = Address phase accu right
                la t1, i2c_phase_offset_r # t1 = Address offset accu right
                la t2, i2s_phase_accu_l   # t2 = Address phase accu left
                la t3, i2c_phase_offset_l # t3 = Address offset accu left
                la t4, c0_64w_buff
                addi t4, t4, VEL_R_OFFSET
                lw t4, 0(t4)              # t4 = current value of velocity right
                la t5, c0_64w_buff
                addi t5, t5, VEL_L_OFFSET
                lw t5, 0(t5)              # t5 = current value of velocity left
mcwo_i2s_b2w_loop: # Process wavetable 0
                lw a4, 0(t0)        # Get value of i2s_phase_accu_r
                lw a5, 0(t1)        # Get value of i2c_phase_offset_r
                add a4, a4, a5      # Phase_accu = phase_accu + phase_offset
                sw a4, 0(t0)        # Store new phase_accu value back
                srli a4, a4, 21     # Address pointer a4 = phase_accumulator >> 21
                slli a4, a4, 1      # *2 for adjustment for half-words (integer)
                add a4, a1, a4      # Next table address = wt address Base + pointer
                lh a6, 0(a4)        # Get half-word wave table 0 from table (in a6)
                # Add velocity (math trick with srai for division by 127 (no div,faster))
                mul a6, a6, t4      # Multiply with velocity (0-127)
                srai a4, a6, 7      # x/128 (arithmetic right shift preserves neg. sign)
                add  a6, a6, a4     # x+(x/128)
                srai a6, a6, 7      # Approximation for x/127: (x+x/128)/128
                # Process wavetable 1
                lw a4, 0(t2)        # Get value of i2s_phase_accu_l
                lw a5, 0(t3)        # Get value of i2c_phase_offset_l
                add a4, a4, a5      # Phase_accu = phase_accu + phase_offset
                sw a4, 0(t2)        # Store new phase_accu value back
                srli a4, a4, 21     # Address pointer a4 = phase_accumulator >> 21
                slli a4, a4, 1      # *2 for adjustment for half-words (integer)
                add a4, a2, a4      # Next table address = wt address Base + pointer
                lh a7, 0(a4)        # Get half-word wave table 1 from table (in a7)
                # Add velocity (math trick with srai for division by 127 (no div,faster))
                mul a7, a7, t5      # Multiply with velocity (0-127)
                srai a4, a7, 7      # x/128 (arithmetic right shift preserves neg. sign)
                add  a7, a7, a4     # x+(x/128)
                srai a7, a7, 7      # Approximation for x/127: (x+x/128)/128
                # Save both wt values to buffer and handle address and counter
                slli a7, a7, 16     # To upper 16 bit copy half-word << 16
                li a4, 0x0000ffff
                and a6, a6, a4      # Mask a6 to get rid of filling 1 if negative
                add a6, a6, a7      # Add both half-words to form a word
                sw a6, 0(a0)        # Save to buffer
                addi a0, a0, 4      # Increment buffer address
                addi a3, a3, -1     # Decrement buffer counter
                bnez a3, mcwo_i2s_b2w_loop # If not zero, stay in loop
                # Uncomment to measure time
                jal micros_32
                sub a0,a0,s6
                #jal uart1_println_4byte
                m_pop_ra_a0___t5
                ret


        .section .data.mcwo, "aw"   # "aw" means Allocatable and Writable
        .balign 4
        # State   0: no pots, 1: pots for OSC0, 2: pots OSC1: 3 pots for both oscillator
        .global mcwo_state
mcwo_state:     .word   0x00000000
        # Memory for previous push-button data, to check if no bounce (neg. logic)
        .global pb_prev_values
pb_prev_values: .word   0x00000001, 0x00000001
        # Memory for previous millis value (low word first)
        .global pb_prev_millis
pb_prev_millis: .word   0x00000000, 0x00000000
        # GRB0 PB1 (red), POT2 (green), POT1 (red), POT0 (yellow), PB0 (yellow)
        .global mcwo_ws2812b
mcwo_ws2812b:   .word   0x00000000, 0x33000000, 0x00330000, 0x33330000, 0x00000000


        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4
