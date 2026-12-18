### PICO2PONG
### 09_pico2pong.S
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 1000000
#define UART1_BAUDRATE 3000000

#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../data/wavetables_8_256_u.S"
#include "../data/midi_notes_luts.S"
#include "../data/midi_songs.S"
#include "../lib/srs_math.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_clocks.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_uarts.S"
#include "../lib/srs_adc.S"
#include "../lib/srs_timers_pwm.S"
#include "../lib/srs_interrupts.S"

        ### Global constants and variables
#define WT_ADDRESS_BASE s0
#define PHASE_OFFSET    s1
#define PHASE_ACCU      s2
#define ADDR_POINTER    s3
#define NOTE_VELOCITY   s4
#define FLAG_PLAY_SONG  s5
#define MICROS_1        s6

#include "../lib/srs_midi.S"
#include "../lib/srs_pico2pong.S"

        ### Global constants (look also in srs_midi.S and srs_pico2pong.S)
        .equ PIN_LED,           25  # Onboard LED (output)
        .equ ALARM_US,           1  # 1us for RPT interrupt (DDS)

        .section .text              # Marks the start of the code section in memory
        .global _start              # Makes the symbol '_start' visible to the linker
        .balign 4
### Entry Point: _start
_start:         la sp, __stack_top  # Load the stack pointer with the top of the stack
                call main           # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_timer0     # Init TIMER0 1us
                jal init_timerr     # Init RISC-V platform timer 1us
                jal init_uart0      # Debugging
                jal init_uart1      # Communication with HDMI monitor
                jal init_adc
                # GPIOs (look also in srs_pico2pong.S)
                li a0, PIN_LED      # Setup GPIO LED and prepare toggle mask
                jal init_gpio_out
                # DDS and wavetable (look also in srs_midi.S)
                la WT_ADDRESS_BASE, wt_square # Load the wavetable base address
                mv PHASE_OFFSET, zero
                mv PHASE_ACCU, zero
                mv ADDR_POINTER, zero
                mv NOTE_VELOCITY, zero
                # Interrupts
                li a0, ALARM_US
                mv a1, zero
                jal timerr_write_cmp
                la a0, isr          # Load address of the Interrupt service routine
                csrw MTVEC, a0      # Set MTVEC to point to the ISR
                jal mseti           # Enable interrupts globally (MSTATUS)
                jal timerr_clr      # Clear MTIME (RISC-V platform timer)
                jal mset_timerri    # Enable RISC-V timer interrupt (MIE)
                # Init game
                jal init_pico2pong
        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR) (I'm alive)
                jal gpio_toggle
                bnez FLAG_PLAY, ml_game # If flag set play the game
                beqz FLAG_PLAY_SONG, ml_check_butt # If flag set play "game over" song
                la a0, game_over    # Song in midi_songs.S
                la a1, SONG_SPEED_BPM
                jal midi_play_song_dds # Play song  (blocking)
                mv SCORE_P0, zero   # Clear scores
                mv SCORE_P1, zero
                li R_SPEED, INIT_R_SPEED_US # Init game speed
                jal timer0_clr      # If not: Clear Timer0 (stay in first 71 minutes)
                li MICROS_2, SPEED_UP_US # Set first time point to change speed
ml_check_butt:  jal read_buttons    # Get the push-buttons; if pressed (0) start game
                bnez a0, game_idle  # If not init new game (after "game over")
                li FLAG_PLAY, 1     # Start a game (set the play flag)
                li a0, NOTE_START   # Play short starting note
                li a1, NOTE_LEN_START_US
                li NOTE_VELOCITY, 127 # Set sound velocity to max.
                mv MICROS_1, zero
                jal midi_play_note_dds
ml_game:        jal read_paddles
                jal calc_ball_pos   # Calculate ball position
                jal handle_wall_col # Handle top/bottom wall collision (reverse vel)
                beqz a0, ml_game_p  # No wall collision, check paddles (ml_game_p)
                mv MICROS_1, zero   # Initiate sound (check srs_pico2pong.S)
                jal midi_play_note_dds # Non blocking plays only if started with MICROS_1
ml_game_p:      jal handle_paddle_col
                beqz a0, ml_game_s  # No paddle collision, handle score (ml_game_s)
                mv MICROS_1, zero
                jal midi_play_note_dds
ml_game_s:      jal handle_score
                beqz a0, ml_game_d  # Nobody scored,  send data (ml_game_d)
                mv MICROS_1, zero
                jal midi_play_note_dds
ml_game_d:      jal data_2_hdmi     # Send data to HDMI monitor
                jal increase_speed  # Check if speed must be increaded
                jal midi_play_note_dds # Ensure non blocking playing of notes continues
game_idle:      mv a0, R_SPEED      # This delay defines game speed
                jal delay_us_t0
                j mainloop          # jump mainloop forever

        .balign 4
/* Core0 interrupt service routine */
isr:            m_push_ra_a0___a3
                csrr a0, MCAUSE     # MSB in MCAUSE is 1 if interrupt (neg. number)
                bgez a0, isr_ret    # If mcause >= 0: exception, not an interrupt, out
                andi a0, a0, 0x00F  # Mask nibble
                li a1, 3            # Check interrupt source 3 = software interrupt
                beq a0, a1, isr_handle_soft
                li a1, 7            # 7 = timer interrupt
                beq a0, a1, isr_handle_rpt
                li a1, 11           # 11 = external interrupt
                beq a0, a1, isr_handle_ext
                j isr_ret
isr_handle_soft: # Code for software interrupt
                j isr_ret           # Get out
isr_handle_rpt: add PHASE_ACCU, PHASE_ACCU, PHASE_OFFSET
                srli ADDR_POINTER, PHASE_ACCU, 24
                add a2, WT_ADDRESS_BASE, ADDR_POINTER  # Calculate next table address
                lbu a1, 0(a2)       # Get byte from table unsigned
                mul a1, a1, NOTE_VELOCITY # Multiply with velocity (0-127)
                srli a1, a1, 7      # Divide through 128
                li a0, PIN_AUDIO    # Pass GPIOx number to calculate base address
                jal pwm_change_comp # PWM set compare level
                jal timerr_clr      # Clear MTIME (RISC-V platform timer)
                j isr_ret           # Get out
isr_handle_ext: # Code for external interrupt
isr_ret:        m_pop_ra_a0___a3
                mret                # Return from interrupt
