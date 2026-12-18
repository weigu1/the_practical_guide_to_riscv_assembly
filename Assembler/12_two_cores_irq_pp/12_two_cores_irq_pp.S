### Communication between two cores using a producer/consumer scheme
### and double buffering (ping-pong) with one doorbell interrupt
### 12_two_cores_irq_pp.S
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 115200
#define UART1_BAUDRATE 1000000

# Required for the RP2350 to recognize the binary as a valid RISC-V executable.
#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../data/wavetables_8_256_u.S"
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
#include "../lib/srs_two_cores.S"

        ### Global constants
        .equ PIN_LED,           25   # Onboard LED
        .equ PIN_ADC0,          26   # Potentiometer 0 (analog in)
        .equ DELAY_MS,         100   # 100 = 5 Hz blink
        .equ ADC_SENS,          32   # Sensitivity (+/-) value for ADC
        .equ DOUBLE_BUFFER_SIZE, 8   # Data buffer size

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
                sw zero, 0(a0)      # Store zero to RAMs
                addi a0, a0, 4      # Increment address pointer
                j _zero_bss_loop    # Stay in loop
_zero_bss_done: call main          # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_timer0     # Init TIMER0 1us
                jal init_uart1      # Debug
                jal init_adc        # Potentiometer
                # Initialize the PWM
                li a0, PIN_LED      # GPIO number
                li a1, 4095         # Top value (same as Pot values 0-4095)
                li a2, 2048         # Compare value
                jal init_pwm        # Init PWM
                # Initialize the doorbell interrupt
                la t0, isr          # Load address of the Interrupt service routine
                csrw MTVEC, t0      # Set MTVEC to point to the ISR
                li a0, SIO_IRQ_BELL # Set SIO_IRQ_BELL interrupt in MEIEA
                jal mset_meiea
                li a0, SIO_IRQ_BELL # Set the priority for the DMA_IRQ_0 to 7
                li a1, 7
                jal mset_meipra
                jal mset_exti       # Enable External interrupts (MIE)
                jal mseti           # Enable interrupts globally (MSTATUS)
                # Wake core1
                la a0, core1_entry  # Address of entry point
                la a1, 0x200a000    # Address of ISR (here dummy value)
                jal wake_core1

                .balign 4
mainloop:       la a1, c0_data_buff # Data buffer used only by core0
                lw a0, 0(a1)
                mv a1, a0           # ADC value to a1
                li a0, PIN_LED      # GPIO
                jal pwm_change_comp # PWM set compare level
                li a0, DELAY_MS     # Kill some time
                jal delay_ms_t0
                j mainloop          # Jump mainloop forever

core1_entry:    jal init_adc
                li a0, PIN_ADC0    # Setup PIN_ADC0 as analog input
                jal init_gpio_adc
                li a0, PIN_ADC0
                jal adc_select_input

core1_loop:     jal adc_read_once   # Read Potentiometer to set brightness LED
                li a1, 0            # Pass ADCx number
                li a2, ADC_SENS
                jal adc_val_change
                beqz a1, core1_loop # No change, stay in loop
c1l_wr_dbuff:   la a2, tc_dbuff_index # Read current active index (0 or 1)
                lw a1, 0(a2)        # (first time zero (reserved in .bss))
                bnez a1, c1l_wr_dbuff0 # If index==1, write to dbuff0 else dbuff1
c1l_wr_dbuff1:  la a3, tc_dbuff1
                sw a0, 0(a3)        # Write data to dbuff_1 while core0 reads dbuff_0
                li a1, 1            # Prepare to flip index to 1
                j c1l_ring_core0    #
c1l_wr_dbuff0:  la a3, tc_dbuff0
                sw a0, 0(a3)        # Write data to dbuff_0 while core0 reads dbuff_1
                mv a1,zero          # Prepare to flip index to 0
c1l_ring_core0: fence w, w          # Complete the data write
                sw a1, 0(a2)        # Safely flip the index flag in memory
                li a0, SIO_DOORBELL_OUT_SET # Trigger core0 via doorbell
                li a1, 1            # Doorbell0 mask = bit 0
                sw a1, 0(a0)        # Atomic set mask
                j core1_loop

        .balign 4
/* Core0 interrupt service routine */
isr:            m_push_ra_a0___a4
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
isr_handle_rpt:  # Code for rpt interrupt
                j isr_ret           # Get out
isr_handle_ext: # Code for external interrupt
                csrr a0, MEINEXT    # Returns ext. interrupt number shifted by 2
                andi a0, a0, 0x0FF
                li a1, SIO_IRQ_BELL # Doorbell interrupt (from core1) 26 = 0x1a
                slli a1, a1, 2      # Shift by 2 (0x68)
                beq a0, a1, isr_handle_bell
                j isr_ret           # Get out
isr_handle_bell: li a1, SIO_DOORBELL_IN_CLR  # Clear incoming core1 interrupt
                lw a0, 0(a1)        # Read mask
                sw a0, 0(a1)        # Write atomic to clear interrupt
                la a3, c0_data_buff # Data buffer used only by core0
                la a2, tc_dbuff_index
                lw a1, 0(a2)        # Read the index flag
                fence r, r          # Guard memory read ordering
                bnez a1, isr_hb_rd_buf1 # If index==1, fresh data is in 1
isr_hb_rd_buf0: la a2, tc_dbuff0
                lw a0, 0(a2)        # Safe read! core1 won't touch dbuff0 right now.
                sw a0, 0(a3)        # Save the value to core0 exclusive buffer
                j isr_ret
isr_hb_rd_buf1: la a2, tc_dbuff1
                lw a0, 0(a2)        # Safe read! core1 won't touch dbuff1 right now.
                sw a0, 0(a3)        # Save the value to core0 exclusive buffer
isr_ret:        m_pop_ra_a0___a4
                mret                # Return from interrupt

        .section .bss.core0_pingpong, "aw", @nobits # "@nobits" this takes 0 disk space
        .balign 4
         # Exclusive buffer for core0 Same size as double buffer!
c0_data_buff:
        .space DOUBLE_BUFFER_SIZE*4
