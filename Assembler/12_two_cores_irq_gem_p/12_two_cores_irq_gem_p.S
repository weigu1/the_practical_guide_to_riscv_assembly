### Communication between two cores using a producer/consumer scheme
### We use the Global Exclusive Monitor to use one word with index
### 12_two_cores_irq_gem_i.S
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
        .equ PIN_LED,          25   # Onboard LED
        .equ PIN_ADC0,         26   # Potentiometer 1 (analog in)
        .equ DELAY_MS,        100   # 100 = 5 Hz blink
        .equ ADC_SENS,         32   # Sensitivity (+/-) value for ADC
        # WE use a 64 word buffer. Here are the offsets:
        .equ POT0_OFFSET,      12   # Index 3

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
                jal init_timerr     # Init RISC-V platform timer 1us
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
mainloop:       la a1, c0_64w_buff
                add a1, a1, POT0_OFFSET
                lw a0, 0(a1)        # Index points to index+1th word in buffer
                jal uart1_println_4byte_hex
                mv a1, a0           # ADC value to a1
                li a0, PIN_LED      # GPIO
                jal pwm_change_comp # PWM set compare level
                li a0, DELAY_MS     # Kill some time
                jal delay_ms_t0
                j mainloop          # Jump mainloop forever

core1_entry:    jal init_adc
                li a0, PIN_ADC0    # Setup PIN_ADC0 as analog input
                jal init_gpio_adc
                li a0, PIN_ADC0    # Read Potentiometer to set brightness LED
                jal adc_select_input

core1_loop:     jal adc_read_once
                li a1, 0            # Pass ADCx number
                li a2, ADC_SENS
                jal adc_val_change
                beqz a1, core1_loop # No change, stay in loop
                li a2, POT0_OFFSET  # Defines where to store data in buffer
                slli a2, a2, 24     # Shift to upper 8 bit (31:24)
                add a0, a0, a2      # Add the placeholder information to the data word
                la a1, tc_shared_word
c1l_try_wr_loop: lr.w  a2, 0(a1)    # Register shared word address with Global Monitor
                sc.w  a3, a0, 0(a1) # Store Conditional: Attempt to overwrite with data
                bnez  a3, c1l_try_wr_loop # If t3!=0, wr failed (monitor tripped)! Retry
                 # Data is officially safe in SRAM. Now notify core 0.
c1l_ring_core0: fence w, w          # Ensure data pipeline finishes before doorbell rings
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
isr_handle_bell:  li a2, SIO_DOORBELL_IN_CLR # Clear incoming core1 interrupt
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
                jal uart1_println_4byte_hex
                la a2, c0_64w_buff  # 64 byte buffer used only by core0
                add a2, a2, a1      # Add the pointer to buffer addr. (placeholder info.)
                sw a0, 0(a2)        # Save the 3 data byte to table
isr_ret:        m_pop_ra_a0___a4
                mret                # Return from interrupt

        .section .bss.gem_p, "aw", @nobits # "@nobits" this takes 0 disk space
        .balign 4
         # 64 word exclusive buffer for core0
c0_64w_buff:
        .space 64*4


