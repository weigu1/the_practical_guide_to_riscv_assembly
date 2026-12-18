### DDS/PWM playing a MIDI song (RISC-V platform timer interrupt (1MHz))
### 08_interrupts_dds_song.S
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 115200
#define UART1_BAUDRATE 1000000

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

#include "../lib/srs_midi.S"

        .equ PIN_LED,      25       # Onboard LED
        .equ PIN_AUDIO,    10       # Output pin for Audio
        .equ DELAY_MS,    100       # Duration to play a note in ms
        .equ ALARM_US,      1       # 1us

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
                jal init_uart1
                jal init_timer0     # Init TIMER0 1us
                jal init_timerr     # Init RISC-V platform timer 1us
                # GPIOs
                li a0, PIN_LED      # Setup GPIO LED and prepare toggle mask
                jal init_gpio_out
                li a0, PIN_AUDIO    # Set GPIO for sound
                li a1, 255          # Top value
                li a2, 127          # Compare value
                jal init_pwm        # Init PWM
                # DDS and wavetable
                la WT_ADDRESS_BASE, wt_square # Load the wavetable base address
                mv PHASE_OFFSET, zero
                mv PHASE_ACCU, zero
                mv ADDR_POINTER, zero
                mv NOTE_VELOCITY, zero
                # Interrupts
                li a0, ALARM_US
                mv a1, zero
                jal timerr_write_cmp
                la t0, isr          # Load address of the Interrupt service routine
                csrw MTVEC, t0      # Set MTVEC to point to the ISR
                jal mseti           # Enable interrupts globally (MSTATUS)
                jal timerr_clr      # Clear MTIME (RISC-V platform timer)
                jal mset_timerri    # Enable RISC-V timer interrupt (MIE)
                li FLAG_PLAY_SONG, 1

        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle
                li a0, DELAY_MS     # Kill some time
                jal delay_ms_t0
                beqz FLAG_PLAY_SONG, ml_next
                la a0, axel_f       # Song table
                li a1, 120          # BPM
                jal midi_play_song_dds

ml_next:        li a0, DELAY_MS     # Kill some time
                jal delay_ms_t0
                j mainloop          # Jump mainloop forever

        .balign 4
/* Core0 interrupt service routine */
isr:            m_push_ra_a0___a3
                csrr a0, MCAUSE     # MSB in MCAUSE is 1 if interrupt (neg. number)
                bgez a0, isr_ret    # If mcause >= 0: exception, not an interrupt, out
                #jal uart1_print_4byte_hex
                #jal uart1_printsp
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
