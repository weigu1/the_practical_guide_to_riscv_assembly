### Digital and analog input
### 06_din_adc.S
### weigu.lu

/* Define the baudrate here if needed (115200, 1M, 4M) */
#define UART0_BAUDRATE 115200
#define UART1_BAUDRATE 1000000

#include "../lib/rp2350_riscv_image_def_block.S"
#include "../lib/rp2350_definitions.S"
#include "../lib/srs_delays.S"
#include "../lib/srs_gpios.S"
#include "../lib/srs_clocks.S"
#include "../lib/srs_resets.S"
#include "../lib/srs_uarts.S"
#include "../lib/srs_adc.S"

        ### Global constants
        .equ PIN_LED,      25       # Onboard LED (output)
        .equ PIN_PB0,      14       # Push-Button 1 (digital 0 in)
        .equ PIN_PB1,      17       # Push-Button 2 (digital 1 in)
        .equ PIN_ADC0,     26       # Potentiometer 1 (analog 0 in)
        .equ PIN_ADC1,     27       # Potentiometer 2 (analog 1 in)
        .equ PIN_ADC_VSYS, 29       # ADC input VSYS/3 on Pico2 board
        .equ PIN_ADC_TEMP, 30       # ADC input temperature sensor RP2350A
        .equ DELAY_MS,    500       # 500 = 1 Hz blink

        .section .text              # Marks the start of the code section in memory
        .global _start              # Makes the symbol '_start' visible to the linker
        .balign 4
### Entry Point: _start
_start:         la sp, __stack_top  # Load the stack pointer with the top of the stack
                call main           # Call the main function
                wfi                 # Wait for interrupt (save power if CPU idle)
                j _start            # Safeguard if main returns (should never happen)

### Main Function
        .section .text              # Code section
        .global main                # Make 'main' visible to the linker
        .balign 4
main:           #li a0, M_CLK_GPOUT1_CTRL_CLK_SYS
                #li a0, M_CLK_GPOUT1_CTRL_CLK_PERI
                #li a0, M_CLK_GPOUT1_CTRL_CLKSRC_PLL_USB
                li a0, M_CLK_GPOUT1_CTRL_CLK_ADC
                jal clk_to_gpio15
                jal init_clocks     # Enable XOSC, SYS PLL, USB PLL, PERI and ADC clock
                jal init_uart1
                jal init_adc
                jal adc_temp_on
                # GPIOS and ADC
                li a0, PIN_PB0     # Setup PIN_PB0 as input with PU
                li a1, PULLUP
                jal init_gpio_in
                li a0, PIN_PB1     # Setup PIN_PB1 as input with PU
                li a1, PULLUP
                jal init_gpio_in

                li a0, PIN_ADC0    # Setup PIN_ADC0 as analog input
                jal init_gpio_adc
                li a0, PIN_ADC1    # Setup PIN_ADC1 as analog input
                jal init_gpio_adc
                li a0, PIN_ADC_VSYS # Setup PIN_ADC_VSYS as analog input
                jal init_gpio_adc
                #jal adc_start_free

                li a0, PIN_LED      # Setup PIN_LED as output
                jal init_gpio_out

        .balign 4
mainloop:       li a0, PIN_LED      # Toggle LED (atomic XOR)
                jal gpio_toggle
                li a0, DELAY_MS     # Kill some time
                jal delay_ms

                la a0, txt_din0     # Print text
                jal uart1_print_string
                li a0, PIN_PB0     # Read push_button 0 and print result
                jal gpio_in_read
                addi a0, a0, 0x30   # Convert digit to ASCII
                jal uart1_write_byte
                la a0, txt_din1     # Print text
                jal uart1_print_string
                li a0, PIN_PB1     # Read push_button 1 and print result
                jal gpio_in_read
                addi a0, a0, 0x30   # Convert digit to ASCII
                jal uart1_write_byte

                la a0, txt_Ain0     # Print text
                jal uart1_print_string
                li a0, PIN_ADC0    # Read analog input 0 once and print result
                jal adc_select_input
                jal adc_read_once
                #jal adc_read_free
                jal adc_voltage_mV
                jal uart1_print_2byte
                la a0, txt_mV       # Print text
                jal uart1_print_string

                la a0, txt_Ain1     # Print text
                jal uart1_print_string
                li a0, PIN_ADC1    # Read analog input 1 once and print result
                jal adc_select_input
                jal adc_read_once
                jal adc_voltage_mV
                jal uart1_print_2byte
                la a0, txt_mV       # Print text
                jal uart1_print_string

                la a0, txt_Vsys     # Print text
                jal uart1_print_string
                li a0, PIN_ADC_VSYS # Read analog input VSYS/3
                jal adc_select_input
                jal adc_read_once
                jal adc_voltage_mV
                li t0, 3
                mul a0, a0, t0      # Calculate vsys
                jal uart1_print_2byte
                la a0, txt_mV       # Print text
                jal uart1_print_string

                la a0, txt_Tmp     # Print text
                jal uart1_print_string
                li a0, PIN_ADC_TEMP # Read analog input of temperature sensor
                jal adc_select_input
                jal adc_read_once
                jal adc_calc_temp
                jal uart1_print_byte # Print integer part
                mv a0, a1
                li a0,'.'           # '.'
                jal uart1_write_byte
                mv a1, a0
                jal uart1_print_byte # Print fractional part
                la a0, txt_Cel      # Print text
                jal uart1_println_string
                j mainloop          # Jump mainloop forever


        .section .rodata.strings, "a" # "a" means Allocatable (Read-Only)
        .balign 4
txt_din0:
        .asciz   "Din0 = "
txt_din1:
        .asciz   " Din1 = "
txt_Ain0:
        .asciz   "   Ain0 = "
txt_Ain1:
        .asciz   " Ain1 = "
txt_mV:
        .asciz   "mV "
txt_Vsys:
        .asciz   "  Vsys = "
txt_Tmp:
        .asciz   "  Temp = "
txt_Cel:
        .asciz   "C "

