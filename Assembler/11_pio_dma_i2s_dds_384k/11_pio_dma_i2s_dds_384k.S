### Play a tone with DMA and PIO I2S using DDS
### 11_pio_dma_i2s_dds_384k.S
### 384kHz sample rate. We use a system clock that allows an int devider for PIO CLKDIV
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 115200
#define UART1_BAUDRATE 1000000

# Required for the RP2350 to recognize the binary as a valid RISC-V executable.
#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../data/wavetables_16_2048_s.S"
#include "../data/midi_notes_luts.S"
#include "../data/midi_songs.S"
#include "../data/pio_sms_programs.S"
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

        ### Global constants
        .equ PIN_LED,                  25 # Onboard LED
        .equ PIN_I2S_SD,               20 # I2S data pin
        .equ PIN_I2S_SCK,              21 # I2S bit clock pin (WS = PIN_I2S_SCK+1)
        .equ DELAY_MS,                500 # 100 = 5 Hz blink
        .equ FREQ_LEFT,              4186 # Frequency left channel
        .equ FREQ_RIGHT,             4186 # Frequency right channel
        .equ WT_LEFT,           wt_square # Wavetable for left channel
        .equ WT_RIGHT,          wt_saw    # Wavetable for left channel
        .equ PIO_SMX_NR,                0
        .equ PIO_PROG,   pio_prog_dma_i2s
         # I2S_BUFFER_SIZE in srs_i2s.S (default = 256 words)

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
_zero_bss_done: call main           # Call the main function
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
                li a0, M_CLK_GPOUT1_CTRL_CLK_SYS
                jal clk_to_gpio15
                jal init_timer0     # Init TIMER0 1us
                jal init_timerr     # Init RISC-V platform timer 1us
                jal init_uart1      # Debug
                jal init_dma        # Deassert DMA reset
                # GPIOS
                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out
                li a0, PIN_I2S_SD   # Set three I2S pins to output
                li a1, PIO_SMX_NR   # SMx number (0-11)
                li a2, 3
                jal pio_smx_init_n_gpios
                # DDS and wavetable vars and 2 reserved buffers in srs_i2s.S
                # Interrupts
                la t0, isr          # Load address of the Interrupt service routine
                csrw MTVEC, t0      # Set MTVEC to point to the ISR
                li a0, 0            # Set DMA_IRQ_0 interrupt dor DMA channel 0
                jal dma_chx_set_int0
                li a0, 1            # Set DMA_IRQ_0 interrupt dor DMA channel 1
                jal dma_chx_set_int0
                li a0, DMA_IRQ_0    # Set DMA_IRQ_0 interrupt in MEIEA
                jal mset_meiea
                li a0, DMA_IRQ_0    # Set the priority for the DMA_IRQ_0 to 7
                li a1, 7
                jal mset_meipra
                jal mset_exti       # Enable External interrupts (MIE)
                jal mseti           # Enable interrupts globally (MSTATUS)
                # Initiaslize two DMA channels for Ping Pong
                li a0, 0            # First DMA channel (Second = +1)
                jal i2s_init_dmapp
                # Calculate the phase offset(s) and save them to memory variables
                li a0, FREQ_LEFT    # Wanted frequency in Hz for left audio channel
                jal i2s_calc_offset_384k # Calculate the phase offset channel left
                la a1, i2c_phase_offset_l
                sw a0, 0(a1)        # Save the value to memory variable
                li a0, FREQ_RIGHT   # Wanted frequency in Hz for right audio channel
                jal i2s_calc_offset_384k # Calculate the phase offset channel right
                la a1, i2c_phase_offset_r
                sw a0, 0(a1)        # Save the value to memory variable
                # Fill both buffers with data
                #la a0, i2s_buffer_0 # Buffer 0
                #la a1, WT_RIGHT     # Wavetable for right channel
                #la a2, WT_LEFT      # Wavetable for left channel
                #jal i2s_fill_buff_2wt
                #la a0, i2s_buffer_1 # Buffer 1
                #la a1, WT_RIGHT     # Wavetable for right channel
                #la a2, WT_LEFT      # Wavetable for left channel
                #jal i2s_fill_buff_2wt
                # Enable both DMA channels
                li a0, 0            # DMA channel 0
                jal dma_chx_enable  # Enable channel
                li a0, 1            # DMA Channel 1
                jal dma_chx_enable  # Enable channel
                # Config DMA 0 data and trigger DMA0
                li a0, 0            # DMA channel 0
                li a1, PIO_SMX_NR   # Number of the state machine (0-11)
                la a2, i2s_buffer_0 # Start address first memory block (buffer 0)
                li a3, I2S_BUFFER_SIZE # Number of values to send (words)
                jal dmax2_chx_send_m2pio_t # Trigger DMA channel 0
                # Config DMA 1 data (no trigger)
                li a0, 1            # DMA Channel 1
                li a1, PIO_SMX_NR   # Number of the state machine (0-11)
                la a2, i2s_buffer_1 # Start address first memory block (buffer 1)
                li a3, I2S_BUFFER_SIZE # Number of values to send (words)
                jal dmax2_chx_send_m2pio
                # Init PIO for I2S
                li a0, PIO_SMX_NR   # SMx number (0-11)
                la a1, PIO_PROG     # Address of the PIO program
                jal init_pio_smx    # Initialize the state machine in the PIO block
                li a0, PIO_SMX_NR   # SMx number (0-11)
                jal pio_smx_enable  # Enable the state machine x
                li a0, PIO_SMX_NR   # SMx number (0-11)
                li a1, 0x00070000   # CLKDIV register value (0xIIIIFF00)
                jal pio_smx_set_clkdiv # Clock divider 7 gets 384k with 172MHz



        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle
                li a0, DELAY_MS     # Kill some time
                jal delay_ms
                j mainloop          # Jump mainloop forever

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
                j isr_ret           # Get out
isr_handle_dmai0: li a3, DMA_INTS0  # Get DMA channel: 1 for DMA0, 0b10 (2) for DMA1
                lw a4, 0(a3)
                li a1, 0x01         # Check if DMA0 (0x0000000000000001)
                beq a1, a4, isr_han_dmai0_0
isr_han_dmai0_1: li a0, 1
                la a1, i2s_buffer_1 # Refresh DMA 1 read address (start of buffer 1)
                li a2, I2S_BUFFER_SIZE # And number of values to send (words)
                jal dma_chx_refresh_raddr_cnt
                sw a4, 0(a3)        # Acknowledge interrupt (write mask back)
                la a0, i2s_buffer_1 # Fill Buffer 1
                la a1, WT_RIGHT     # Wavetable for right channel
                la a2, WT_LEFT      # Wavetable for left channel
                jal i2s_fill_buff_2wt
                j isr_ret           # Get out
isr_han_dmai0_0: li a0, 0
                la a1, i2s_buffer_0 # Refresh DMA 0 read address (start of buffer 0)
                li a2, I2S_BUFFER_SIZE # And number of values to send (words)
                jal dma_chx_refresh_raddr_cnt
                sw a4, 0(a3)        # Acknowledge interrupt (write mask back)
                la a0, i2s_buffer_0 # Fill Buffer 0
                la a1, WT_RIGHT     # Wavetable for right channel
                la a2, WT_LEFT      # Wavetable for left channel
                jal i2s_fill_buff_2wt
isr_ret:        m_pop_ra_a0___a4
                mret                # Return from interrupt
