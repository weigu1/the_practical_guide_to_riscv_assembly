### srs_midi.S
### weigu.lu
### Here we collect subroutines to use midi data
###

### - midi_play_note_dds           - Play a midi note non blocking using DDS and PWM
### - midi_play_song_dds           - Play a midi song (blocking) using DDS and PWM
### - midi_play_song_dma_pio_outx8 - Play a midi song (blocking): PIO sm, DMA, 8-bit DAC
### - midi_parse_msg               - Parse MIDI messages and handle data
###
### MEMORY (words/bytes)
### - midi_in_flag
### - midi_in_msg (1/4)
### - midi_in_msg_old (3/12):
### - midi_note_old (1/4)

#include "rp2350_definitions.S"
/* Uncomment if PIO lib included in main and you need sr midi_play_song_dma_pio_outx8 */
#define PIO

#ifndef WT_ADDRESS_BASE
  #define WT_ADDRESS_BASE s0
#endif
#ifndef PHASE_OFFSET
  #define PHASE_OFFSET    s1
#endif
#ifndef PHASE_ACCU
  #define PHASE_ACCU      s2
#endif
#ifndef ADDR_POINTER
  #define ADDR_POINTER    s3
#endif
#ifndef NOTE_VELOCITY
  #define NOTE_VELOCITY   s4
#endif
#ifndef FLAG_PLAY_SONG
  #define FLAG_PLAY_SONG  s5
#endif
#ifndef MICROS_1
  #define MICROS_1        s6
#endif
#ifndef PIO_SMX_NR
        .equ PIO_SMX_NR, 0
#endif

        .section .text              # Code section
        .balign 4

/* Subroutine midi_play_note_dds
   Parameter a0 = MIDI note
   Parameter a1 = Note time in us
   Play a midi note non blocking using DDS and PWM.
   The playing starts by setting the gloabal variable MICROS_1 to zero. */
        .global midi_play_note_dds  # Make visible to linker (if needed)
midi_play_note_dds: m_push_ra_a0___a3
                mv a2, a0           # Save MIDI note
                bnez MICROS_1, midi_pnd_test # If MICROS_1 no 0 goto test
                jal micros_32       # Else set MICROS_1 = micros + note time
                add MICROS_1, a0, a1
                la a0, lut_dds_phase_offset # Start playing note
                slli a3, a2, 2      # Multiply MIDI note by 4
                add a0, a0, a3      # Get phase offset for MIDI note
                lw PHASE_OFFSET, 0(a0) # Set phase offset
                j midi_pnd_ret      # Get out
midi_pnd_test:  jal micros_32       # Get micros
                ble a0, MICROS_1, midi_pnd_ret # If note time not reached, get out
                mv PHASE_OFFSET, zero # If note time reached, stop playing note
                mv NOTE_VELOCITY, zero
midi_pnd_ret:    m_pop_ra_a0___a3
                ret

/* Subroutine midi_play_song_dds
   Parameter a0 = song base address (song label)
   Parameter a1 = bpm (speed)
   Play a midi song (blocking) using DDS and PWM.
   Get the note word (note on/off or end of song) from song file and react to it.
   The routine is blocking and plays the whole song. At the end it clears the
   flag "FLAG_PLAY_SONG" so you can stop the playback in main loop. */
        .global midi_play_song_dds  # Make visible to linker (if needed)
midi_play_song_dds: m_push_ra_a0___t1
                mv t0, a1           # Save speed bpm to t0
                li t1, 10           # Time in ms to get accented notes in t1
                mv a7, a0           # Save song base address to a7
midi_psd_start: mv a6, a7           # Save song address to a6
midi_psd_loop:  lbu a1, 0(a6)       # Get command (a1)
                lbu a2, 1(a6)       # Get second byte (a2 (e,g. MIDI note)
                lbu a3, 2(a6)       # Get third byte (a3) (e.g. velocity)
                lbu a4, 3(a6)       # Get ticks (a4)
                beqz a4, midi_psd_ntick # Ticks = 0 means no delay
                li a5, 1875         # Calculate note time in ms from bpm
                mul a4, a4, a5      # Mul. with double of factor to convert bpm to ms
                div a4, a4, t0      # Divide through bpm
                srli a0, a4, 1      # Divide by 2
                sub a0, a0, t1      # Subtract the time needed to accent the note
                jal delay_ms_t0     # Blocking delay
midi_psd_ntick: li a5, 0x90         # Note on (MIDI channel 1)
                beq a1, a5, midi_psd_n_on
                li a5, 0x80         # Note off (MIDI channel 1)
                beq a1, a5, midi_psd_n_off
                li a5, 0xFF         # Meta event  0xFF 0x2F 0x00
                beq a1, a5, midi_psd_meta
                j midi_psd_ret
midi_psd_n_on:  la a0, lut_dds_phase_offset
                slli a5, a2, 2      # Multiply MIDI note by 4
                add a0, a0, a5      # Get phase offset for MIDI note
                lw PHASE_OFFSET, 0(a0)
                mv a0, PHASE_OFFSET
                mv NOTE_VELOCITY, a3 # Save Velocity of note
                j midi_psd_nxt1
midi_psd_n_off: mv NOTE_VELOCITY, a3 # Save Velocity of note (normally zero)
                mv a0, t1           # Wait some time (t1) to get an accented note
                jal delay_ms_t0
                j midi_psd_nxt1
midi_psd_meta:  li a5, 0x2F         # Check if Meta ev. end of song (0xFF 0x2F 0x00)
                bne a2, a5, midi_psd_ret
                li a5, 0x00
                bne a3, a5, midi_psd_ret
                mv FLAG_PLAY_SONG, zero  # Clear flag (stop playback in main loop)
                mv NOTE_VELOCITY, zero # Mute
                j midi_psd_ret
midi_psd_nxt1:  addi a6, a6, 4      # Play song in loop
                j midi_psd_loop
midi_psd_ret:   m_pop_ra_a0___t1
                ret

#ifdef PIO
/* Subroutine midi_play_song_dma_pio_outx8
   Parameter a0 = Song base address (song label)
   Parameter a1 = BPM (speed)
   Play a midi song (blocking) using a PIO state machine, DMA and an 8-bit DAC.
   Get the note word (note on/off or end of song) from song file and react to it.
   The routine is blocking and plays the whole song. At the end it clears the
   flag "FLAG_PLAY_SONG" so you can stop the playback in main loop. */
        .global midi_play_song_dma_pio_outx8 # Make visible to linker (if needed)
midi_play_song_dma_pio_outx8: m_push_ra_a0___t1
                mv t0, a1           # Save speed bpm to t0
                li t1, 10           # Time in ms to get accented notes in t1
                mv a7, a0           # Save song base address to a7
midi_psp_start: mv a6, a7           # Save song address to a6
midi_psp_loop:  lbu a1, 0(a6)       # Get command (a1)
                lbu a2, 1(a6)       # Get second byte (a2 (e,g. MIDI note)
                lbu a3, 2(a6)       # Get third byte (a3) (e.g. velocity)
                lbu a4, 3(a6)       # Get ticks (a4)
                beqz a4, midi_psp_ntick # Ticks = 0 means no delay
                li a5, 1875         # Calculate note time in ms from bpm
                mul a4, a4, a5      # Mul. with double of factor to convert bpm to ms
                div a4, a4, t0      # Divide through bpm
                srli a0, a4, 1      # Divide by 2
                sub a0, a0, t1      # Subtract the time needed to accent the note
                jal delay_ms_t0     # Blocking delay
midi_psp_ntick: li a5, 0x90        # Note on (MIDI channel 1)
                beq a1, a5, midi_psp_n_on
                li a5, 0x80         # Note off (MIDI channel 1)
                beq a1, a5, midi_psp_n_off
                li a5, 0xFF         # Meta event  0xFF 0x2F 0x00
                beq a1, a5, midi_psp_meta
                j midi_psp_ret
midi_psp_n_on:  la a0, lut_dma_pio_outx8
                slli a5, a2, 1      # Multiply MIDI note by 2 (half-words)
                add a0, a0, a5      # Get CLKDIV (INT) for MIDI note
                lhu a1, 0(a0)
                slli a1, a1, 16
                li a0, PIO_SMX_NR
                jal pio_smx_set_clkdiv
                mv NOTE_VELOCITY, a3 # Save Velocity of note
                j midi_psp_nxt1
midi_psp_n_off: mv NOTE_VELOCITY, a3 # Save Velocity of note (normally zero)
                li a0, PIO_SMX_NR
                jal pio_smx_disable
                mv a0, t1           # Wait some time (t1) to get an accented note
                jal delay_ms_t0
                li a0, PIO_SMX_NR
                jal pio_smx_enable
                j midi_psp_nxt1
midi_psp_meta:  li a5, 0x2F         # Check if Meta ev. end of song (0xFF 0x2F 0x00)
                bne a2, a5, midi_psp_ret
                li a5, 0x00
                bne a3, a5, midi_psp_ret
                mv FLAG_PLAY_SONG, zero  # Clear flag (stop playback in main loop)
                mv NOTE_VELOCITY, zero # Mute
                j midi_psp_ret
midi_psp_nxt1:  addi a6, a6, 4      # Play song in loop
                j midi_psp_loop
midi_psp_ret:   m_pop_ra_a0___t1
                ret
#endif /*PIO*/

/* Subroutine midi_parse_msg
   Return value a0 = Frequency in mHz
   Return value a1 = Velocity (0-127)
   Parse MIDI messages and handle data. */
        .global midi_parse_msg      # Make visible to linker (if needed)
midi_parse_msg: m_push_ra_a2___a4
                la a3, midi_in_msg
                lw a0, 0(a3)
                lbu a2, 3(a3)       # Get command
                srli a2, a2, 4      # Get command nibble
                li a1, 0x8
                beq a2, a1, midi_hm_noteoff
                li a1, 0x9
                beq a2, a1, midi_hm_noteon
                li a1, 0xa
                beq a2, a1, midi_hm_after1
                li a1, 0xb
                beq a2, a1, midi_hm_cc
                li a1, 0xc
                beq a2, a1, midi_hm_pc
                li a1, 0xd
                beq a2, a1, midi_hm_aftern
                li a1, 0xe
                beq a2, a1, midi_hm_pitchb
                j midi_hm_ret0
midi_hm_after1: j midi_hm_ret0
midi_hm_cc:     j midi_hm_ret0
midi_hm_pc:     j midi_hm_ret0
midi_hm_aftern: j midi_hm_ret0
midi_hm_pitchb: j midi_hm_ret0
midi_hm_noteon: lbu a1, 1(a3)       # Get MIDI velocity to second return parameter
                lbu a2, 2(a3)       # Get MIDI note
                la a4, midi_note_old # Save old note to avoid wrong note off
                sw a2, 0(a4)
                j midi_hm_freq
midi_hm_noteoff: lbu a1, 2(a3)      # Get recent Note Off MIDI note
                la a4, midi_note_old #
                lw a2, 0(a4)        # Get MIDI note from previous command
                bne a1, a2, midi_hm_ret0 # If note off not from recent note, get out
                mv a1, zero        # For a Note Off velocity is zero (2 return parameter)
midi_hm_freq:   slli a2, a2, 2     # Calculate pointer to LUT (word has 4 byte)
                la a4, lut_midi_freq_mHz # Get frequency in mHz from LUT
                add a4, a4, a2
                lw a0, 0(a4)        # Frequency in first return parameter
midi_hm_shift:  # Shift MIDI buffer with old MIDI messages
                lw a4, 8(a3)        # Store older message to oldest
                sw a4, 12(a3)
                lw a4, 4(a3)        # Store old message to older
                sw a4, 8(a3)
                lw a4, 0(a3)        # Store last message to old
                sw a4, 4(a3)
                j midi_hm_ret
midi_hm_ret0:   mv a0,zero          # a0 (frequency) == 0; Forget note
midi_hm_ret:    m_pop_ra_a2___a4
                ret

        .section .bss.midi, "aw", @nobits # "@nobits" tells ass. this takes 0 disk space
        .balign 4
        # Flag that signalizes when new data arrives
midi_in_flag:
        .space 4
        # MIDI command, data1, data2, step (state machine)
midi_in_msg:
        .space 4
        # Buffer with old MIDI messages (3 words)
midi_in_msg_old:
        .space 3*4
        # Needed to handle Note off correctly
midi_note_old:
        .space 4

        .section .txt               # Switch back to text
        .balign 4                   # Always do this to avoid errors!

