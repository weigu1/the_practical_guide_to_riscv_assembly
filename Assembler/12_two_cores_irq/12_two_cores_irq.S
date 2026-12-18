### Two cores blinking the same onboard LED (non-blocking) using IRQs
### 12_two_cores_irq.S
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

#define FLAG_H0 s0
#define FLAG_H1 s1

        ### Global constants
        .equ PIN_LED,          25   # Onboard LED
        .equ DELAY_MS,        200   # 100 = 5 Hz blink
        .equ TOGGLE_CNT,        8   # Blinks TOGGLE_CNT/2
        .equ PAUSE_MS,        500   # Pause between blinks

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
                # GPIOS
                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out
                jal gpio_set_low
                # Interrupts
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
                la a1, isr_core1    # Address of ISR
                jal wake_core1
                # Set core0 flag
                li FLAG_H0, 1       # Start with core0

                .balign 4
mainloop:       beqz FLAG_H0, ml_bg_tasks # If h0flag = 0, skip blink and do other tasks
                li a0, PIN_LED      # h0flag = 1, start blinking
                li a1, DELAY_MS     # Delay time in ms between toggles
                li a2, TOGGLE_CNT   # Toggle loop counter
                jal gpio_toggle_loop
                li a0, PAUSE_MS     # Pause between toggles
                jal delay_ms_t0
                li FLAG_H0, 0       # Blink finished, reset the h0flag
                li a1, SIO_DOORBELL_OUT_SET # Trigger core1 via doorbell
                li a0, M_SIO_DOORBELL0 # Doorbell mask
                sw a0, 0(a1)        # Atomic set mask
ml_bg_tasks:    # Run background code here (while waiting for core1) or sleep with wfi
                wfi                 # Wait for interrupt
                j mainloop

core1_entry:    # Initialize interrupts for core1
                la t0, isr_core1    # Load address of the Interrupt service routine
                csrw MTVEC, t0      # Set MTVEC to point to the ISR
                li a0, SIO_IRQ_BELL # Set DMA_IRQ_0 interrupt in MEIEA
                jal mset_meiea
                li a0, SIO_IRQ_BELL # Set the priority for the DMA_IRQ_0 to 7
                li a1, 7
                jal mset_meipra
                jal mset_exti       # Enable External interrupts (MIE)
                jal mseti           # Enable interrupts globally (MSTATUS)
                # Clear core1 flag
                li FLAG_H1, 0       # core0 starts

                .balign 4
core1_loop:     beqz FLAG_H1, core1l_bg_tasks # If h1flag = 0, skip blink, do other tasks
                li a0, PIN_LED      # h1flag = 1, start blinking
                li a1, DELAY_MS/2   # Delay time in ms between toggles
                li a2, TOGGLE_CNT   # Toggle loop counter
                jal gpio_toggle_loop
                li a0, PAUSE_MS     # Pause between toggles
                jal delay_ms_t0
                li FLAG_H1, 0       # Blink finished, reset the h1flag
                li a1, SIO_DOORBELL_OUT_SET # Trigger core0 via doorbell
                li a0, M_SIO_DOORBELL1 # Doorbell mask
                sw a0, 0(a1)        # Atomic set mask
core1l_bg_tasks: # Run background code here (while waiting for core0) or sleep with wfi
                wfi                 # Wait for interrupt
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
                #jal uart1_println_4byte_hex
                sw a0, 0(a1)        # Write atomic to clear interrupt
                li FLAG_H0, 1       # Set flag for core0 to take over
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
                li a1, SIO_IRQ_BELL # Doorbell interrupt (from core0) 26 = 0x1a
                slli a1, a1, 2      # Shift by 2 (0x68)
                beq a0, a1, isr_c1_handle_bell
                j isr_ret           # Get out
isr_c1_handle_bell: li a1, SIO_DOORBELL_IN_CLR  # Clear incoming core1 interrupt
                lw a0, 0(a1)        # Read mask
                #jal uart1_println_2byte_hex
                sw a0, 0(a1)        # Write atomic to clear interrupt
                li FLAG_H1, 1       # Set flag for core1 to take over
isr_c1_ret:     m_pop_ra_a0___a4
                mret                # Return from interrupt
