### MIDI Controlled Wavetable Oscillator MCWO. Overclocked with 172MHz
### 13_pico2mcwo_oc.S
### weigu.lu
###
### We use two 64 word buffer for all the values called c0_64w_buff and c1_64w_buff.
### You can choose between 8 wavetables: Sine, Triangle, Saw, Square (PWM 50%), PWM 25%,
### PWM 10%, Sharkfin and Sharktooth.

/* Define the baudrate here if needed (115200, 1M, 3M) */
#define UART0_BAUDRATE 31250
#define UART1_BAUDRATE 1000000

# Required for the RP2350 to recognize the binary as a valid RISC-V executable.
#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../data/wavetables_data_16_2048_s.S"
#include "../data/midi_notes_luts.S"
#include "../data/freq_change_pitch_luts.S"
#include "../data/pio_sms_programs.S"
#include "../data/ws2812b_luts.S"
#include "../lib/srs_math.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_clocks.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_uarts.S"
#include "../lib/srs_adc.S"
#include "../lib/srs_timers_pwm.S"
#include "../lib/srs_interrupts.S"
#include "../lib/srs_midi.S"
#include "../lib/srs_dma.S"
#include "../lib/srs_pio.S"
#include "../lib/srs_i2s.S"
#include "../lib/srs_ws2812b.S"
#include "../lib/srs_two_cores.S"

#define SAMPLE_RATE 96  /*48, 96, 192, 384*/

         ### Global constants
        .equ SYSTEM_CLOCK,         172000000
        .equ M_PLL_SYS_FBDIV_INT,  M_PLL_SYS_FBDIV_INT_172
        .equ M_PLL_SYS_PDIV1,      M_PLL_SYS_PDIV1_172
        .equ M_PLL_SYS_PDIV2,      M_PLL_SYS_PDIV2_172
#if SAMPLE_RATE == 48
        .equ PIO_SM_FREQ,          3072000  # 48000*16*2*2
#elif SAMPLE_RATE == 96
        .equ PIO_SM_FREQ,          6144000  # 96000*16*2*2
#elif SAMPLE_RATE == 192
        .equ PIO_SM_FREQ,          12288000 # 96000*16*2*2
#elif SAMPLE_RATE == 384
        .equ PIO_SM_FREQ,          24576000 # 96000*16*2*2
#endif

        .equ PIN_LED,        25    # Onboard LED
        .equ PIN_WS2812b,     2    # DATA IN RGB LEDs
        .equ NR_WS2812b,      5    # Number of RGB LEDs
        .equ PIN_I2S_SD,     20    # I2S data pin
        .equ PIN_I2S_SCK,    21    # I2S bit clock pin (GPIO20 will automatically be WS)
        .equ PIN_PB0,        19    # Push-Button 0 (neg logic, left, OSC0)
        .equ PIN_PB1,         3    # Push-Button 1 (neg logic, right, OSC1)
        .equ PIN_ADC0,       26    # Potentiometer 0 (left, wavetables 0-7)
        .equ PIN_ADC1,       27    # Potentiometer 1 (middle, velocity 0-127)
        .equ PIN_ADC2,       28    # Potentiometer 2 (right, pitch halfnote 0-127)
        .equ DELAY_MS,      100    # 100 = 5 Hz blink
        .equ DEBOUNCE_MS,   100    # Wait this time to avoid bouncing
        .equ PIO_SMX_NR,      0
        .equ PIO_PROG, pio_prog_dma_i2s
        .equ PIO_SMX_NR_2,    5
        .equ PIO_PROG_2, pio_prog_ws2812b

        # I2S_BUFFER_SIZE in srs_i2s.S (default = 256 words)
        # WE use a 64 word buffer for core0. Here are the address offsets:
        .equ WT_R_OFFSET,     0      # Actual wavetable right (0-7)    Index 0
        .equ WT_L_OFFSET,     4      # Actual wavetable left (0-7)     Index 1
        .equ FREQ_R_OFFSET,   8      # Actual frequency right          Index 2
        .equ FREQ_L_OFFSET,  12      # Actual frequency left           Index 3
        .equ VEL_R_OFFSET,   16      # Actual velocity left            Index 4
        .equ VEL_L_OFFSET,   20      # Actual frequency left           Index 5

        # WE use a 64 word buffer for core1. Here are the address offsets:
        .equ MIDI_FR_OFFSET,  0      # MIDI frequency right            Index 0
        .equ MIDI_FL_OFFSET,  4      # MIDI frequency left             Index 1
        .equ MIDI_VR_OFFSET,  8      # MIDI velocity right             Index 2
        .equ MIDI_VL_OFFSET, 12      # MIDI velocity left              Index 3
        .equ PB0_OFFSET,     16      # Push-button0 value              Index 4
        .equ PB1_OFFSET,     20      # Push-button1 value              Index 5
        .equ POT0_WR_OFFSET, 24      # Pot0 (Wavetable) right value    Index 6
        .equ POT0_WL_OFFSET, 28      # Pot0 (Wavetable) left value     Index 7
        .equ POT1_VR_OFFSET, 32      # Pot1 (Velocity) right value     Index 8
        .equ POT1_VL_OFFSET, 36      # Pot1 (Velocity) left value      Index 9
        .equ POT2_FR_OFFSET, 40      # Pot2 (Frequency) right value    Index 10
        .equ POT2_FL_OFFSET, 44      # Pot2 (Frequency) left value     Index 11

         # Wavetable offsets (WT offset from base = WT_number*2048*2 (half-word))
        .equ WT_SINE_OFFSET,       0x0000 # sine              Wavetable number 0
        .equ WT_TRIANGLE_OFFSET,   0x1000 # triangle          Wavetable number 1
        .equ WT_SAW_OFFSET,        0x2000 # saw               Wavetable number 2
        .equ WT_SQUARE_OFFSET,     0x3000 # Square (PWM 50%)  Wavetable number 3
        .equ WT_PWM25_OFFSET,      0x4000 # PWM 25%           Wavetable number 4
        .equ WT_PWM10_OFFSET,      0x5000 # PWM 10%           Wavetable number 5
        .equ WT_SHARKFIN_OFFSET,   0x6000 # sharkfin          Wavetable number 6
        .equ WT_SHARKTOOTH_OFFSET, 0x7000 # sharktooth        Wavetable number 7


#include "../lib/srs_pico2mcwo.S"

        .section .text              # Marks the start of the code section in memory
        .global _start              # Makes the symbol '_start' visible to the linker
        .balign 4
### Entry Point: _start
_start:         la sp, __stack_top   # Load the stack pointer with the top of the stack
                # Copy .data from Flash to RAM
                la a0, __data_load_addr # Source: .data in Flash (LMA)
                la a1, __data_start # Destination: .data in RAM (VMA)
                la a2, __data_end   # End of .data in RAM
_copy_data_loop: beq a1, a2, _copy_data_done # If dest == end, we're done
                lw a3, 0(a0)        # Load word from Flash
                sw a3, 0(a1)        # Store word to RAM
                addi a0, a0, 4      # Increment source address pointer (word)
                addi a1, a1, 4      # Increment destination address pointer (word)
                j _copy_data_loop   # Stay in loop
                # Zero-initialize .bss
_copy_data_done: la a0, __bss_start # Start of .bss
                la a1, __bss_end    # End of .bss
_zero_bss_loop: beq a0, a1, _zero_bss_done # If start == end, we're done
                sw zero, 0(a0)      # Store zero to RAM
                addi a0, a0, 4      # Increment address pointer
                j _zero_bss_loop    # Stay in loop
_zero_bss_done: call main          # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           li a0, M_PLL_SYS_FBDIV_INT_172  # PIO CLKDIV = 7 for 172MHz
                li a1, M_PLL_SYS_PDIV1_172
                li a2, M_PLL_SYS_PDIV2_172
                jal init_clocks_oc
                jal init_timer0     # Init TIMER0 1us
                jal init_timerr     # Init RISC-V platform timer 1us
                jal init_uart1      # Debug
                jal init_adc        # Potentiometer
                jal init_dma        # Deassert DMA reset
                # GPIOS
                li a0, PIN_LED
                jal init_gpio_out
                li a0, PIN_I2S_SD   # Set three I2S pins to output
                li a1, PIO_SMX_NR   # SMx number (0-11)
                li a2, 3            # 3 pin
                jal pio_smx_init_n_gpios
                # Interrupts
                la t0, isr          # Load address of the Interrupt service routine
                csrw MTVEC, t0      # Set MTVEC to point to the ISR
                # 2 DMA interrupts for DDS
                li a0, 0            # Set DMA_IRQ_0 interrupt dor DMA channel 0
                jal dma_chx_set_int0
                li a0, 1            # Set DMA_IRQ_0 interrupt dor DMA channel 1
                jal dma_chx_set_int0
                li a0, DMA_IRQ_0    # Set DMA_IRQ_0 interrupt in MEIEA
                jal mset_meiea
                li a0, DMA_IRQ_0    # Set the priority for the DMA_IRQ_0 to 7
                li a1, 7
                jal mset_meipra
                # Doorbell interrupt
                li a0, SIO_IRQ_BELL # Set SIO_IRQ_BELL interrupt in MEIEA
                jal mset_meiea
                li a0, SIO_IRQ_BELL # Set the priority for the DMA_IRQ_0 to 7
                li a1, 3
                jal mset_meipra
                jal mset_exti       # Enable External interrupts (MIE)
                jal mseti           # Enable interrupts globally (MSTATUS)
                # DDS and wavetable vars and 2 reserved buffers in srs_i2s.S
                # Initialize two DMA channels for ping pong
                li a0, 0            # First DMA channel (Second = +1)
                jal i2s_init_dmapp
                # Enable both DMA channels
                li a0, 0            # DMA channel 0
                jal dma_chx_enable  # Enable channel
                li a0, 1            # DMA Channel 1
                jal dma_chx_enable  # Enable channel
                # Config DMA 0 data and trigger DMA0
                li a0, 0            # DMA channel 0
                li a1, 0            # Number of the state machine (0-11)
                la a2, i2s_buffer_0 # Start address first memory block (buffer 0)
                li a3, I2S_BUFFER_SIZE # Number of values to send (words)
                jal dmax2_chx_send_m2pio_t # Trigger DMA channel 0
                # Config DMA 1 data (no trigger)
                li a0, 1            # DMA Channel 1
                li a1, 0            # Number of the state machine (0-11)
                la a2, i2s_buffer_1 # Start address first memory block (buffer 1)
                li a3, I2S_BUFFER_SIZE # Number of values to send (words)
                jal dmax2_chx_send_m2pio
                # Init PIO for I2S
                li a0, PIO_SMX_NR   # SMx number (0-11)
                la a1, PIO_PROG     # Address of the PIO program
                jal init_pio_smx    # Initialize the state machine in the PIO block
                li a0, PIO_SMX_NR   # SMx number (0-11)
                jal pio_smx_enable  # Enable the state machine x
                li a1, PIO_SM_FREQ  # PIO sm frequency
                li a2, 0            # Don't allow fractional part = 0
                li a3, SYSTEM_CLOCK # System clock
                jal pio_smx_set_freq
                # Define wavetables to start with
                la t0, c0_64w_buff  # Load core1 buffer base address
                li a0, WT_SAW_OFFSET # OSC0
                sw a0, WT_R_OFFSET(t0)
                li a0, WT_SQUARE_OFFSET # OSC1
                sw a0, WT_L_OFFSET(t0)
                # Wake core1
                la a0, core1_entry  # Address of entry point
                la a1, isr_core1    # Address of ISR
                jal wake_core1

        .balign 4
mainloop:       la t0, c0_64w_buff  # Core0 buffer base address to t0
                jal mclri           # Clear interrupts globally (MSTATUS)
                lw a0, FREQ_R_OFFSET(t0) # Load frequency from core0 buffer
#if SAMPLE_RATE == 48
                jal i2s_calc_mhz_offset_48k # Calculate the phase offset channel right
#elif SAMPLE_RATE == 96
                jal i2s_calc_mhz_offset_96k
#elif SAMPLE_RATE == 192
                jal i2s_calc_mhz_offset_192k
#elif SAMPLE_RATE == 384
                jal i2s_calc_mhz_offset_384k
#endif
                la t1, i2c_phase_offset_r # Save the value to memory variable
                sw a0, 0(t1)
                lw a0, FREQ_L_OFFSET(t0) # Load frequency from core0 buffer
#if SAMPLE_RATE == 48
                jal i2s_calc_mhz_offset_48k # Calculate the phase offset channel right
#elif SAMPLE_RATE == 96
                jal i2s_calc_mhz_offset_96k
#elif SAMPLE_RATE == 192
                jal i2s_calc_mhz_offset_192k
#elif SAMPLE_RATE == 384
                jal i2s_calc_mhz_offset_384k
#endif
                la t1, i2c_phase_offset_l # Save the value to memory variable
                sw a0, 0(t1)
                jal mseti           # Enable interrupts globally (MSTATUS)
                li a0, 500          # Give the interrupts some time
                jal delay_us_t0
                j mainloop          # Jump mainloop forever

        .balign 4
core1_entry:    # Initialize the two push-buttons with pull-up (neg. logic)
                li a0, PIN_PB0     # Setup PIN_PB0 as input with PU
                li a1, PULLUP
                jal init_gpio_in
                li a0, PIN_PB1     # Setup PIN_PB1 as input with PU
                li a1, PULLUP
                jal init_gpio_in
                # Initialize 3 potentiometer (ADC0-2)
                jal init_adc
                li a0, PIN_ADC0     # Setup PIN_ADC0 as analog input
                jal init_gpio_adc
                li a0, PIN_ADC1     # Setup PIN_ADC1 as analog input
                jal init_gpio_adc
                li a0, PIN_ADC2     # Setup PIN_ADC2 as analog input
                jal init_gpio_adc
                # Initialize the Data In pin for the WS2812b RGB LEDs
                li a0, PIN_WS2812b  # Setup 1 pin for data_in WS2812b
                li a1, PIO_SMX_NR_2 # SMx number (0-11)
                li a2, 1            # 1 pin
                jal pio_smx_init_n_gpios
                # Initialize UART0 and its interrupt for MIDI
                jal init_uart0      # Debug
                jal uart0_disable_fifo # Disable UART1 FIFO for interrupts
                jal uart0_set_rx_int # Enable UART1 receive interrupt
                la t0, isr_core1    # Load address of the Interrupt service routine
                csrw MTVEC, t0      # Set MTVEC to point to the ISR
                li a0, UART0_IRQ    # Set UART1 interrupt in MEIEA
                jal mset_meiea
                li a0, UART0_IRQ    # Set the priority for the UART1 Int. to 10
                li a1, 10
                jal mset_meipra
                jal mset_exti       # Enable External interrupts (MIE)
                jal mseti           # Enable interrupts globally (MSTATUS)
                # Init PIO for I2S and WS2812b
                li a0, PIO_SMX_NR_2 # SMx number (0-11)
                la a1, PIO_PROG_2   # Address of the PIO program
                jal init_pio_smx    # Initialize the state machine in the PIO block
                li a0, PIO_SMX_NR_2 # SMx number (0-11)
                jal pio_smx_enable  # Enable the state machine x
                li a1, 8000000      # PIO sm frequency for WS2812b
                li a2, 1            # Allow fractional part = 1
                li a3, SYSTEM_CLOCK # System clock
                jal pio_smx_set_freq
                # Switch 5 RGB LEDs off and on again (table mcwo_ws2812b)
                li a0, PIO_SMX_NR_2 # State machine number (0-11)
                li a1, NR_WS2812b   # Number of LEDs
                la a2, ws2812b_x5_off # Load table start to switch LEDs off
                jal ws2812b_send    # Send the data to the LEDs
                li a0, 500
                jal delay_ms_t0
                li a0, PIO_SMX_NR_2 # State machine number (0-11)
                li a1, NR_WS2812b   # Number of LEDs
                la a2, mcwo_ws2812b # Load table start to switch LEDs off
                jal ws2812b_send    # Send the data to the LEDs
                # Set default velocity and pitch detune
                la t3, c1_64w_buff  # Load core1 buffer address
                li a0, 100          # Velocity
                sw a0, POT1_VR_OFFSET(t3)
                sw a0, POT1_VL_OFFSET(t3)
                li a0, 63           # 63 = no detune
                sw a0, POT2_FR_OFFSET(t3)
                sw a0, POT2_FL_OFFSET(t3)

        .balign 4
core1_loop:     la t3, c1_64w_buff  # Load core1 buffer address to t3! (needed in loop)
core1_l_midi:   # Check MIDI flag, handle message and pass 4 data words to core0
                la t0, midi_in_flag # Get MIDI flag
                lw a0, 0(t0)
                beqz a0, core1_l_rd_pb # If zero continue in loop
                jal uart0_clr_rx_int # Block MIDI interrupts until handling finished
                jal midi_parse_msg  # a0 returns frequency, a1 = vel
                beqz a0, core1_l_rd_pb # If freq = 0 ignore note)
                sw a0, MIDI_FR_OFFSET(t3) # Save MIDI frequency right to core1 buffer
                sw a0, MIDI_FL_OFFSET(t3) # Save MIDI frequency left to core1 buffer
                sw a1, MIDI_VR_OFFSET(t3) # Save MIDI velocity right to core1 buffer
                sw a1, MIDI_VL_OFFSET(t3) # Save MIDI velocity left to core1 buffer
                # Adjust frequency right channel
                lw a0, POT2_FR_OFFSET(t3) # Get Pot. frequency right from core1 buffer
                lw a1, MIDI_FR_OFFSET(t3) # Get MIDI frequency right from core1 buffer
                jal mcwo_detune_halfnote # Detune  ± half-note (128 steps)
                li a2, FREQ_R_OFFSET # Defines where to store data in buffer core0
                slli a2, a2, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a2      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                # Adjust frequency left channel
                lw a0, POT2_FL_OFFSET(t3) # Get Pot. frequency left from core1 buffer
                lw a1, MIDI_FL_OFFSET(t3) # Get MIDI frequency left from core1 buffer
                jal mcwo_detune_halfnote # Detune  ± half-note (128 steps)
                li a2, FREQ_L_OFFSET # Defines where to store data in buffer core0
                slli a2, a2, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a2      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                # Adjust velocity right channel
                lw a0, MIDI_VR_OFFSET(t3) # Get MIDI velocity right from core1 buffer
                lw a1, POT1_VR_OFFSET(t3) # Get Pot. velocity right from core1 buffer
                mul a0, a1, a0      # Multiply velocities MIDI (0-127) * POT1 (0-127)
                li a1, 127
                div a0, a0, a1      # Divide through 127
                li a2, VEL_R_OFFSET # Defines where to store data in buffer core0
                slli a2, a2, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a2      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                # Adjust velocity left
                lw a0, MIDI_VL_OFFSET(t3) # Get MIDI velocity left from core1 buffer
                lw a1, POT1_VL_OFFSET(t3) # Get Pot. velocity left from core1 buffer
                mul a0, a1, a0      # Multiply velocities MIDI (0-127) * POT1 (0-127)
                li a1, 127
                div a0, a0, a1      # Divide through 127
                li a2, VEL_L_OFFSET # Defines where to store data in buffer core0
                slli a2, a2, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a2      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell

core1_l_rd_pb:  # First handle MIDI flag and interrupt
                la t0, midi_in_flag # Get MIDI flag
                sw zero, 0(t0)      # Clear MIDI flag
                jal uart0_set_rx_int # Reallow MIDI interrupts
                # Read push-buttons, get state and handle PB LED according state
                jal mcwo_get_pb_state
                jal mcwo_handle_pb_leds
                beqz a0, core1_l_ws2812  # State 0 skip pots
                mv t2, a0           # State in t2 for further use

core1_l_rd_adc0: # Read and process potentiometer 0: Choose one of 8 wavetables (0-7)
                li a0, PIN_ADC0     # POT0 (ADC0)
                jal adc_select_input
                jal adc_read_once   # Read Potentiometer value 0-4095
                li a1, 0            # Pass ADCx number
                jal adc_val_change_8 # If change new value (0-7) in a2
                beqz a1, core1_l_rd_adc1 # No change, skip passing value to core0
                # Set RGB LED color from rainbow table
                slli a0, a2, 4      # (0-7)*16 to expand to 0-127, pass in a0
                li a1, 0            # Pass ADCx number
                jal mcwo_copy_rainbow
                # Calculate the wavetable offset
                slli a2, a2, 12     # WT offset from base = WT_number*2048*2 (half-word)
                # Switch depending on the state (state in t2)
                li t0, 1
                beq t0, t2, core1_l_rda0_0 # OSC0
                li t0, 2
                beq t0, t2, core1_l_rda0_1 # OSC1
                # Pass data to core0 for both oscillators (both channels)
                sw a2, POT0_WR_OFFSET(t3) # Save WT offset to core1 buffer both channel
                sw a2, POT0_WL_OFFSET(t3)
                li a1, WT_R_OFFSET  # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a2, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                li a1, WT_L_OFFSET  # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a2, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                j core1_l_rd_adc1
core1_l_rda0_0: # Pass data to core0 for OSC0 (right channel)
                sw a2, POT0_WR_OFFSET(t3) # Save WT offset to core1 buffer right channel
                li a1, WT_R_OFFSET  # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a2, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                j core1_l_rd_adc1
core1_l_rda0_1: # Pass data to core0 for OSC1 (left channel)
                sw a2, POT0_WL_OFFSET(t3) # Save WT offset to core1 buffer left channel
                li a1, WT_L_OFFSET  # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a2, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell

core1_l_rd_adc1: # Read and process potentiometer 1: Volume 0-127
                li a0, PIN_ADC1     # POT1 (ADC1)
                jal adc_select_input
                jal adc_read_once   # Read Potentiometer value 0-4095
                li a1, 1            # Pass ADCx number
                jal adc_val_change_128 # If change new value (0-127) in a2
                beqz a1, core1_l_rd_adc2 # No change, skip passing value to core0
                # Set RGB LED color from rainbow table
                mv a0, a2           # Pass Pot value
                li a1, 1            # Pass ADCx number
                jal mcwo_copy_rainbow
                # Check for silent note
                lw a1, MIDI_VR_OFFSET(t3) # Get MIDI velocity from core1 buffer
                beqz a1, core1_l_rd_adc2 # Don't send velocity if no note is played!
                # Switch depending on the state (state in t2)
                li t0, 1
                beq t0, t2, core1_l_rda1_0 # OSC0
                li t0, 2
                beq t0, t2, core1_l_rda1_1 # OSC1
                # Pass data to core0 for both oscillators (both channels)
                sw a2, POT1_VL_OFFSET(t3) # Save velocity to core1 buffer both channel
                sw a2, POT1_VR_OFFSET(t3)
                lw a0, MIDI_VR_OFFSET(t3) # Get MIDI velocity right from core1 buffer
                mul a2, a2, a0      # Multiply velocities MIDI (0-127) * POT1 (0-127)
                li a0, 127
                div a2, a2, a0      # Divide through 127
                li a1, VEL_R_OFFSET # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a2, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                lw a0, MIDI_VL_OFFSET(t3) # Get MIDI velocity left from core1 buffer
                lw a2, POT1_VL_OFFSET(t3) # Get Pot. velocity left from core1 buffer
                mul a2, a2, a0      # Multiply velocities MIDI (0-127) * POT1 (0-127)
                li a0, 127
                div a2, a2, a0      # Divide through 127
                li a1, VEL_L_OFFSET # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a2, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                j core1_l_rd_adc2
core1_l_rda1_0: # Pass data to core0 for OSC0 (right channel)
                sw a2, POT1_VR_OFFSET(t3) # Save velocity to core1 buffer right channel
                lw a0, MIDI_VR_OFFSET(t3) # Get MIDI velocity right from core1 buffer
                mul a2, a2, a0      # Multiply velocities MIDI (0-127) * POT1 (0-127)
                li a0, 127
                div a2, a2, a0      # Divide through 127
                li a1, VEL_R_OFFSET # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a2, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                j core1_l_rd_adc2
core1_l_rda1_1: # Pass data to core0 for OSC1 (left channel)
                sw a2, POT1_VL_OFFSET(t3) # Save velocity to core1 buffer left channel
                lw a0, MIDI_VL_OFFSET(t3) # Get MIDI velocity left from core1 buffer
                mul a2, a2, a0      # Multiply velocities MIDI (0-127) * POT1 (0-127)
                li a0, 127
                div a2, a2, a0      # Divide through 127
                li a1, VEL_L_OFFSET # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a2, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell

core1_l_rd_adc2: # Read and process potentiometer 2: Change freq. ± half-note (128 steps)
                li a0, PIN_ADC2     # POT2 (ADC2)
                jal adc_select_input
                jal adc_read_once   # Read Potentiometer value 0-4095
                li a1, 2            # Pass ADCx number
                jal adc_val_change_128 # If change new value (0-127) in a2
                beqz a1, core1_l_ws2812 # No change, skip passing value to core0
                # Set RGB LED color from rainbow table
                mv a0, a2           # Pass Pot value
                li a1, 2            # Pass ADCx number
                jal mcwo_copy_rainbow
                # Switch depending on the state (state in t2)
                li t0, 1
                beq t0, t2, core1_l_rda2_0 # OSC0
                li t0, 2
                beq t0, t2, core1_l_rda2_1 # OSC1
                # Pass data to core0 for both oscillators (both channels)
                sw a2, POT2_FL_OFFSET(t3)  # Save pot value to core1 buffer both channel
                sw a2, POT2_FR_OFFSET(t3)
                mv a0, a2           # Prepare parameter for subroutine
                lw a1, MIDI_FR_OFFSET(t3)
                jal mcwo_detune_halfnote # Detune  ± half-note (128 steps)
                li a1, FREQ_R_OFFSET # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                lw a0, POT2_FL_OFFSET(t3) # Prepare parameter for subroutine
                lw a1, MIDI_FL_OFFSET(t3)
                jal mcwo_detune_halfnote # Detune  ± half-note (128 steps)
                li a1, FREQ_L_OFFSET # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                j core1_l_ws2812
core1_l_rda2_0: # Pass data to core0 for OSC0 (right channel)
                sw a2, POT2_FR_OFFSET(t3) # Save pot value to core1 buffer right channel
                mv a0, a2           # Prepare parameter for subroutine
                lw a1, MIDI_FR_OFFSET(t3)
                jal mcwo_detune_halfnote # Detune  ± half-note (128 steps)
                li a1, FREQ_R_OFFSET # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                j core1_l_ws2812
core1_l_rda2_1: # Pass data to core0 for OSC1 (left channel)
                sw a2, POT2_FL_OFFSET(t3) # Save pot value to core1 buffer left
                mv a0, a2           # Prepare parameter for subroutine
                lw a1, MIDI_FL_OFFSET(t3)
                jal mcwo_detune_halfnote # Detune  ± half-note (128 steps)
                li a1, FREQ_L_OFFSET # Defines where to store data in buffer core0
                slli a1, a1, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a1      # Add the placeholder information to the data word
                jal mcwo_ring_bell  # Ring the bell
                # Send the colors to 5 RGB LEDs (WS2812b)
core1_l_ws2812: li a0, PIO_SMX_NR_2 # State machine number (0-11)
                li a1, NR_WS2812b   # Number of LEDs
                la a2, mcwo_ws2812b # Load table start to send LEDs colors
                jal ws2812b_send    # Send the data to the LEDs
                j core1_loop

        .balign 4
/* Core0 interrupt service routine */
isr:            m_push_ra_a0___a4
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
isr_handle_rpt:  # Code for rpt interrupt
                j isr_ret           # Get out
isr_handle_ext: # Code for external interrupt
                csrr a0, MEINEXT    # Returns ext. interrupt number shifted by 2
                andi a0, a0, 0x0FF
                li a1, DMA_IRQ_0    # DMA irq0 interrupt 10 = 0x0a
                slli a1, a1, 2      # Shift by 2 (0x28)
                beq a0, a1, isr_handle_dmai0
                li a1, SIO_IRQ_BELL # Doorbell interrupt (from core1) 26 = 0x1a
                slli a1, a1, 2      # Shift by 2 (0x68)
                beq a0, a1, isr_handle_bell
                j isr_ret           # Get out
isr_handle_dmai0: li a3, DMA_INTS0  # Get DMA channel: 1 for DMA0, 0b10 (2) for DMA1
                lw a4, 0(a3)
                li a1, 0x01         # Check if DMA0 (0x0000000000000001)
                beq a1, a4, isr_han_dmai0_0
isr_han_dmai0_1: li a0, 1
                la a1, i2s_buffer_1 # Refresh DMA 1 read address (start of buffer 1)
                li a2, I2S_BUFFER_SIZE # and number of values to send (words)
                jal dma_chx_refresh_raddr_cnt
                sw a4, 0(a3)        # Acknowledge interrupt (write mask back)
                la a0, i2s_buffer_1 # Fill Buffer 1
                la a4, wt_base      # Base wavetable address
                la a3, c0_64w_buff  # Get wavetable offset from MCWO buffer
                lw a1, WT_R_OFFSET(a3) # Get R wavetable offset
                add a1, a1, a4      # Add base address to get wavetable address
                lw a2, WT_L_OFFSET(a3) # Get R wavetable offset
                add a2, a2, a4      # Add base address to get wavetable address
                jal mcwo_i2s_buff_2wt
                j isr_ret           # Get out
isr_han_dmai0_0: li a0, 0
                la a1, i2s_buffer_0 # Refresh DMA 0 read address (start of buffer 0)
                li a2, I2S_BUFFER_SIZE # and number of values to send (words)
                jal dma_chx_refresh_raddr_cnt
                sw a4, 0(a3)        # Acknowledge interrupt (write mask back)
                la a0, i2s_buffer_0 # Fill Buffer 0

                la a4, wt_base      # Base wavetable address
                la a3, c0_64w_buff  # Get wavetable offset from MCWO buffer
                lw a1, WT_R_OFFSET(a3) # Get R wavetable offset
                add a1, a1, a4      # Add base address to get wavetable address
                lw a2, WT_L_OFFSET(a3) # Get R wavetable offset
                add a2, a2, a4      # Add base address to get wavetable address
                jal mcwo_i2s_buff_2wt
                j isr_ret           # Get out
isr_handle_bell: li a2, SIO_DOORBELL_IN_CLR # Clear incoming core1 interrupt
                li a1, 1            # Doorbell0 mask = bit 0
                sw a1, 0(a2)        # Atomic set mask
                la a1, tc_shared_word
                lr.w  a0, 0(a1)     # Word safely loaded. GEM tracks that core0 read this
                fence r, r          # Enforce memory reading walls before processing data
                #jal uart1_println_4byte_hex
                mv a1, a0
                srli a1, a1, 24     # Retrieve information where to store data in buffer
                li a2, 0x00FFFFFF   # Delete placeholder information (pointer) from data
                and a0, a0, a2
                #jal uart1_println_4byte_hex
                la a2, c0_64w_buff  # 64 byte buffer used only by core0
                add a2, a2, a1      # Add the pointer to buffer addr. (placeholder info.)
                sw a0, 0(a2)        # Save the 3 data byte to table
isr_ret:        m_pop_ra_a0___a4
                mret                # Return from interrupt

        .balign 4
/* Core1 interrupt service routine */
isr_core1:      m_push_ra_a0___a4
                csrr a0, MCAUSE     # MSB in MCAUSE is 1 if interrupt (neg. number)
                bgez a0, isr_c1_ret # If mcause >= 0: exception, not an interrupt, out
                andi a0, a0, 0x00F  # Mask nibble
                li a1, 3            # Check interrupt source 3 = software interrupt
                beq a0, a1, isr_c1_handle_soft
                li a1, 7            # 7 = timer interrupt
                beq a0, a1, isr_c1_handle_rpt
                li a1, 11           # 11 = external interrupt
                beq a0, a1, isr_c1_handle_ext
                j isr_c1_ret
isr_c1_handle_soft: # Code for software interrupt
                j isr_c1_ret        # Get out
isr_c1_handle_rpt:  # Code for rpt interrupt
                j isr_c1_ret        # Get out
isr_c1_handle_ext: # Code for external interrupt
                csrr a0, MEINEXT    # Returns ext. interrupt number shifted by 2
                andi a0, a0, 0x0FF
                li a1, UART0_IRQ    # UART0 interrupt
                slli a1, a1, 2      # Shift by 2
                beq a0, a1, isr_handle_uart0
                j isr_ret           # Get out
isr_handle_uart0: # Handle MIDI. We use a memory variable called midi_in_msg (4 Byte)
                # midi_in_msg: Command (Byte 3), Data1 (2), Data2 (1), Step (0)
                la a4, midi_in_msg  # Placeholder for MIDI message and step (srs_midi.S)
                la a3, midi_in_flag # Placeholder for flag ((main loop parses message)
                jal uart0_read_byte # Read the MIDI byte (a0)
                li a1, 0xF0         # If system common/real-time message (above 0xF8)
                bgeu a0, a1, isr_c1_ss0_ret # Get out
                andi a1, a0, 0x80   # Check if command or data (MSB)
                beqz a1, isrhu_handle_md # If data: Handle MIDI data
isrhu_handle_mc: sb a0, 3(a4)       # Handle MIDI command: Save command (Byte 3)
                li a1, 1            # Set step to 1: Waiting for data
                sb a1, 0(a4)        #
                j isr_c1_ret        # Get out
isrhu_handle_md: lb a2, 0(a4)       # Get step (Byte 0)
                li a1, 1
                beq a1, a2, isrhu_handle_md1 # If step == 1: Handle data1
                li a1, 2
                beq a1, a2, isrhu_handle_md2 # If step == 2: Handle data2
                j isr_c1_ret        # If step not 1 or 2 we got orphan byte. Ignore it.
isrhu_handle_md1: sb a0, 2(a4)      # Handle MIDI data byte 1: Save 1 data byte (Byte 2)
                lb a2, 3(a4)        # Get command (Byte 3)
                srli a2, a2, 4      # Extract command nibble and check if 1 or 2 bytes
                li a1, 0xC          # Program Change (0xCn) requires only 1 data byte
                beq a2, a1, isrhu_handle_mdc1  # If 0xCn, message complete!
                li a1, 0xD          # Channel pressure (0xDn) require only 1 data byte
                beq a2, a1, isrhu_handle_mdc1  # If 0xDn, message complete!
                li a1, 2            # Set step to 2: Waiting for second data byte data
                sb a1, 0(a4)        #
                j isr_c1_ret        # Get out
isrhu_handle_mdc1: # Set flag for 2-byte messages ((0xCn, 0xDn)
                sb zero, 1(a4)      # No second data byte (set Byte 1 to 0)
                li a1, 1            # Set MIDI flag (core1 loop handles data)
                sw a1, 0(a3)        #
                li a1, 1            # Stay at step 1 to support MIDI Running Status
                sb a1, 0(a4)        #
                j isr_c1_ret        # Get out
isrhu_handle_md2: # Set flag for 3-byte messages
                sb a0, 1(a4)        # Handle MIDI data byte 2: Save second data byte
                li a1, 1            # Set MIDI flag (core1 loop handles data)
                sw a1, 0(a3)
                li a1, 1            # Stay at step 1 to support MIDI Running Status
                sb a1, 0(a4)        #
                j isr_c1_ret        # Get out
isr_c1_ss0_ret: sb zero, 0(a4)      # Set step to zero
isr_c1_ret:     m_pop_ra_a0___a4
                mret                # Return from interrupt

        .section .bss.mcwo_main, "aw", @nobits # "@nobits" this takes 0 disk space
        .balign 4
         # 64 word exclusive buffer for core0
c0_64w_buff:
        .space 64*4
         # 64 word exclusive buffer for core1
c1_64w_buff:
        .space 64*4
