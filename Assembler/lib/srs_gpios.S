### srs_gpio.S
### weigu.lu
### Here we collect all subroutines to manipulate GPIOs
###
### - init_gpio_out          - Initialize a GPIOx as GPIO output
### - gpio_set_ctrl_funcsel  - Multiplex the GPIOx to a function (e.g. UART)
### - gpio_set_output        - Set (enable) GPIOx as output
### - gpio_set_oeover        - Calculate addr. GPIOx_CTRL reg. and set OEOVER value
### - gpio_clr_pad_iso       - Clear pad isolation bit of GPIOx
### - gpio_set_high          - Set GPIO high (1, 3.3V)
### - gpio_set_low           - Set GPIO low (0, 0V)
### - gpio_toggle            - Toggle GPIO
### - gpio_toggle_loop       - GPIO toggle loop with delay
### - gpio_set_function      - Set IE, clr OD, set funct, clr pad iso.(from SDK)
### - gpio_set_pad_input     - Set IE and clear in PAD register (ADC)
### - init_gpio_in           - Initialize a pin to GPIO input and enable PU/PD
### - gpio_set_input         - Set (enable) GPIOx as input (direction reg. GPIO_OE)
### - gpio_set_pu_pd         - Clear PU and PD, then set PU/PD given by a1
### - gpio_in_read           - Read digital GPIOx
### - init_gpio_adc          - Initialize GPIOx to acquire an analog signal
### - gpio_clr_din_dout      - Clear IE and set OD in PAD register (ADC)
### - gpio_set_drive         - Change drive strength of GPIO pad
### - gpio_set_slewrate      - Change slewrate of GPIO pad
### - gpio_set_schmitt       - Enable/disable schmitt trigger for GPIO pad
### - gpio_set_int           - Enable edge triggered input interrupt of GPIOx
### - gpio_clr_int           - Disable edge triggered input interrupt of GPIOx
### - gpio_int_ack           - Acknowledge edge triggered input interrupt of GPIOx
###
### HELPER
### - gpio_int_calc          - Calculate offset and bitmask of GPIO edge int. reg.


#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine init_gpio_out
   Parameter a0 = GPIOx number
   Initialize a pin as GPIO output
   Calculate address of GPIOx_CTRL reg. from GPIOx number and select Function 5 SIO_0
   for GPIOx (Multiplexer). Set to GPIOx to output. Clear pad isolation. */
        .global init_gpio_out       # Make visible to linker (if needed)
init_gpio_out:  m_push_ra_a1
                jal handle_resets_gpio # Reset essential subsystem components
                li a1, M_GPIO_CTRL_FUNCSEL_SIO # Select funct. 5 SIO for GPIOx
                jal gpio_set_ctrl_funcsel # Init the multiplexer  (in GPIOx_CTRL)
                # Call function to set output and clear pad isolation
                jal gpio_set_output # Set GPIOx to output (GPIOx nr in a0)
                jal gpio_clr_pad_iso # Clear pad isolation bit (GPIOx nr in a0)
                m_pop_ra_a1
                ret

/* Subroutine gpio_set_ctrl_funcsel
   Parameter a0 = GPIOx number
   Parameter a1 = Function value (e.g. 5 = SIO, 2 = UART)
   Multiplex the GPIOx to a function (e.g. UART)
   Calculate address of GPIOx_CTRL reg. from GPIOx number (a0) and set function
   value (a1). */
        .global gpio_set_ctrl_funcsel # Make visible to linker (if needed)
gpio_set_ctrl_funcsel: m_push_ra_a2_a3
                li a2, IO_BANK0_BASE # Load the address of the GPIOx_CTRL reg.
                sh3add a2, a0, a2   # Multiply a0 by 8 and add to base address
                lw a3, 4(a2)        # Offset 4 byte, load current value of GPIOx_CTRL
                andi a3, a3, ~0x1f  # Clear the lower 5 bits (function select)
                or a3, a3, a1       # Set the funct. select to funct. value (a1)
                sw a3, 4(a2)        # Store updated value back to the GPIOx_CTRL reg.
                m_pop_ra_a2_a3
                ret

/* Subroutine gpio_set_output
   Parameter a0 = GPIOx number
   Set (enable) GPIOx as output */
        .global gpio_set_output     # Make visible to linker (if needed)
gpio_set_output: m_push_ra_a1_a2
                li a1, GPIO_OE_SET  # Load the address of GPIO_OE_set reg. (atomic)
                li a2, 1            # 1
                sll a2, a2, a0      # 1 << a0 (GPIO-number)
                sw a2, 0(a1)        # Enable the output of our GPIO.
                m_pop_ra_a1_a2
                ret

/* Subroutine gpio_set_oeover
   Parameter a0 = GPIOx number
   Parameter a1 = OEOVER value (normal: 0, invert: 1, disable: 2, enable: 3)
   Calculate address of GPIOx_CTRL reg. from GPIOx number (a0) and set OEOVER
   value (a1). */
        .global gpio_set_oeover     # Make visible to linker (if needed)
gpio_set_oeover: m_push_ra_a0___a3
                li a2, IO_BANK0_BASE # Load the address of the GPIOx_CTRL reg.
                sh3add a2, a0, a2   # Multiply a0 by 8 and add to base address
                lw a3, 4(a2)        # Offset 4 byte, load current value of GPIOx_CTRL
                li a0, 0xFFFF3FFF   # Clear the bits 15:14 (OEOVER)
                and a3, a3, a0
                slli a1, a1, 14
                or a3, a3, a1       # Set the funct. select to funct. value (a1)
                sw a3, 4(a2)        # Store updated value back to the GPIOx_CTRL reg.
                m_pop_ra_a0___a3
                ret

/* Subroutine gpio_clr_pad_iso
   Parameter a0 = GPIOx number
   Calculate PAD reg. from GPIOx number and clear pad isolation bit */
        .global gpio_clr_pad_iso  # Make visible to linker (if needed)
gpio_clr_pad_iso: m_push_ra_a1_a2
                li a1, PADS_BANK0_BASE_C # Load the addr. of the pad reg. CLR atomic
                sh2add a1, a0, a1   # Multiply a0 by 8 and add to base address
                lw a2, 4(a1)        # Load current value of the GPIOx_CTRL reg. to a2
                li a2, 1 << B_PAD_ISO # Clear pad for the used GPIOx
                sw a2, 4(a1)        # Store updated value back to the register
                m_pop_ra_a1_a2
                ret

/* Subroutine gpio_set_high
   Parameter a0 = GPIOx number
   Set GPIO high (1, 3.3V) */
        .global gpio_set_high
gpio_set_high:  m_push_ra_a1_a2
                li a1, GPIO_OUT_SET # Load the address of GPIO_OUT_SET
                li a2, 1
                sll a2, a2, a0      # Create mask by shifting: 1 << a0 (GPIO-number)
                sw a2, 0(a1)        # Set bit high
                m_pop_ra_a1_a2
                ret

/* Subroutine gpio_set_low
   Parameter a0 = GPIOx number
   Set GPIO low (0, 0V) */
        .global gpio_set_low
gpio_set_low:   m_push_ra_a1_a2
                li a1, GPIO_OUT_CLR # Load the address of GPIO_OUT_CLR
                li a2, 1
                sll a2, a2, a0      # Create mask by shifting: 1 << a0 (GPIO-number)
                sw a2, 0(a1)        # Set bit low
                m_pop_ra_a1_a2
                ret

/* Subroutine gpio_toggle
   Parameter a0 = GPIOx number
   Toggle GPIO */
        .global gpio_toggle
gpio_toggle:    m_push_ra_a1_a2
                li a1, GPIO_OUT_XOR # Load the address of GPIO_OUT_SET
                li a2, 1
                sll a2, a2, a0      # Create mask by shifting: 1 << a0 (GPIO-number)
                sw a2, 0(a1)        # Toggle bit high
                m_pop_ra_a1_a2
                ret

/* Subroutine gpio_toggle_loop
   Parameter a0 = GPIOx number (lowest)
   Parameter a1 = Delay time in ms between toggles
   Parameter a2 = Toggle loop counter.
   GPIO toggle loop with delay */
        .global gpio_toggle_loop # Make visible to linker (if needed)
gpio_toggle_loop: m_push_ra_a0___a3
gpio_toggle_l1: jal gpio_toggle
                mv a3, a0
                mv a0, a1
                jal delay_ms_t0
                mv a0, a3
                addi a2, a2, -1
                bnez a2, gpio_toggle_l1
                m_pop_ra_a0___a3
                ret

/* Subroutine gpio_set_function (SDK function; more info in appendix "hacking")
   Parameter a0 = GPIOx number
   Parameter a1 = Function value (e.g. 5 = SIO, 2 = UART, 4 = PWM)
   Set IE, clear OD, set function and clr pad isolation
   Calculate address of GPIOx_PAD, set IE bit and clear OD bit. Set function
   (GPIOx_CTRL) and clear pad isolation (GPIOx_PAD). */
        .global gpio_set_function       # Make visible to linker (if needed)
gpio_set_function: m_push_ra_a0_a1
                jal gpio_set_pad_input # GPIOx_PAD: set IE bit and clear OD bit
                jal gpio_set_ctrl_funcsel # Init the multiplexer  (in GPIOx_CTRL)
                jal gpio_clr_pad_iso # Clear pad isolation bit (GPIOx nr in a0)
                m_pop_ra_a0_a1
                ret

/* Subroutine gpio_set_pad_input
   Parameter a0 = GPIOx number
   Enable IE in PADS_BANK0 register of GPIOx (bit 6 = 1) and clear OD (bit 7 = 0) */
        .global gpio_set_pad_input # Make visible to linker (if needed)
gpio_set_pad_input: m_push_ra_a1_a2
                li a1, PADS_BANK0_BASE_X # Load the addr. of the pad reg. XOR atomic
                sh2add a1, a0, a1   # Multiply a0 by 8 and add to base address
                lw a2, 4(a1)        # Load current value of the PADS_BANK0 GPIOx reg.
                xori a2,a2,1 << B_PAD_IE # toggle input enable to prepare mask
                andi a2,a2,(1 << B_PAD_OD) | (1 << B_PAD_IE) # All 0 except OD, IE
                sw a2, 4(a1)        # Store updated value back to the register
                m_pop_ra_a1_a2
                ret

/* Subroutine init_gpio_in
   Parameter a0 = GPIOx number
   Parameter a1 = PU/PD 0 for no PU/PD, 1 for PU and 2 (or higher) for PD
   Initialize a pin to GPIO input and enable PU/PD
   Calculate address of GPIOx_CTRL reg. from GPIOx number and select Function 5 SIO_0
   for GPIOx (Multiplexer). Set to GPIOx to input, clear pad isolation and enable
   input. Enable PU/PD according to parameter a1. */
        .global init_gpio_in        # Make visible to linker (if needed)
init_gpio_in:   m_push_ra_a0___a2
                mv a2, a1           # Save a1 temporarily
                jal handle_resets_gpio # Reset essential subsystem components
                li a1, M_GPIO_CTRL_FUNCSEL_SIO # Select funct. 5 SIO for GPIOx
                jal gpio_set_ctrl_funcsel # Init the multiplexer  (in GPIOx_CTRL)
                jal gpio_set_input  # Set GPIOx to input (GPIOx nr in a0)
                jal gpio_clr_pad_iso # Clear pad isolation bit (GPIOx nr in a0)
                jal gpio_set_pad_input # Set GPIOx to input
                mv a1, a2           # Restore a1
                jal gpio_set_pu_pd  # PU/PD according to parameter a1
                m_pop_ra_a0___a2
                ret

/* Subroutine gpio_set_input
   Parameter a0 = GPIOx number
   Set (enable) GPIOx as input. */
        .global gpio_set_input      # Make visible to linker (if needed)
gpio_set_input: m_push_ra_a1_a2
                li a1, GPIO_OE_CLR  # Load the address of GPIO_OE_set reg. (atomic)
                li a2, 1
                sll a2, a2, a0      # 1 << a0 (GPIO-number)
                sw a2, 0(a1)        # Enable the input of our GPIO by clearing the bit
                m_pop_ra_a1_a2
                ret

/* Subroutine gpio_set_pu_pd
   Parameter a0 = GPIOx number
   Parameter a1 = PU/PD 0 for no PU/PD, 1 for PU and 2 (or higher) for PD
   Set PU, PD or none
   First clear PU and PD, then set the bit given by second parameter. */
        .global gpio_set_pu_pd # Make visible to linker (if needed)
gpio_set_pu_pd: m_push_ra_a2_a3
                li a2, PADS_BANK0_BASE_C # Load the addr. of the pad reg. CLR atomic
                sh2add a2, a0, a2   # Multiply a0 by 8 and add to base address
                li a3, (1 << B_PAD_PDE) | (1 << B_PAD_PUE) # Prepare mask
                sw a3, 4(a2)        # Clear PUE and PUD
                beqz a1, gpio_set_pud_ret #  Get out if 2 parameter a1 = 0
                li a2, PADS_BANK0_BASE_S # Load the addr. of the pad reg. SET atomic
                sh2add a2, a0, a2   # Multiply a0 by 8 and add to base address
                li a3, 1
                beq a1, a3, gpio_set_pu # Branch if 2 parameter a1 = 1
                li a3, 1 << B_PAD_PDE # 2 parameter a1 >= 2: mask to set PD resistor
                sw a3, 4(a2)        # Set PD and get out
                j gpio_set_pud_ret
gpio_set_pu:    li a3, 1 << B_PAD_PUE # 2 parameter a1 = 1: mask to set PU resistor
                sw a3, 4(a2)        # Set PU and get out
gpio_set_pud_ret: m_pop_ra_a2_a3
                ret

/* Subroutine gpio_in_read
   Parameter a0 = GPIOx number
   Return value a0 = 0/1
   Read digital GPIOx
   Get the GPIO_IN register and mask the GPIOx pin. */
        .global gpio_in_read
gpio_in_read:   m_push_ra_a1_a2
                li a2, GPIO_IN      # Load the address of GPIO_OUT_SET
                lw a1, 0(a2)        # Read GPIO_IN
                srl a0, a1, a0
                andi a0, a0, 0x001
                m_pop_ra_a1_a2
                ret

/* Subroutine init_gpio_adc
   Parameter a0 = GPIOx number
   Initialize GPIOx to aquire an analog signal
   Disable pad input and PU/PD. Multiplexer (FUNCSEL) to ADC. Clear pad isolation */
        .global init_gpio_adc       # Make visible to linker (if needed).
init_gpio_adc:  m_push_ra_a0_a1
                jal gpio_clr_din_dout
                mv a1, zero         # Disable Pull-Up and Pull-Down
                jal gpio_set_pu_pd
                li a1, M_GPIO_CTRL_FUNCSEL_NULL
                jal gpio_set_ctrl_funcsel # Init the multiplexer  (in GPIOx_CTRL)
                jal gpio_clr_pad_iso
                m_pop_ra_a0_a1
                ret

/* Subroutine gpio_clr_din_dout
   Parameter a0 = GPIOx number
   Disable IE in PAD register (bit 6) and enable OD (bit 7). */
        .global gpio_clr_din_dout   # Make visible to linker (if needed)
gpio_clr_din_dout: m_push_ra_a1_a2
                li a1, PADS_BANK0_BASE # Load the addr. of the pad reg.
                sh2add a1, a0, a1   # Multiply a0 by 8 and add to base address
                lw a2, 4(a1)        # Load current value of PADS_BANK0_BASE
                andi a2,a2,~(1 << B_PAD_IE) # Clear Input enable
                xori a2,a2,1 << B_PAD_OD # Set Output disable
                sw a2, 4(a1)        # Store updated value back to the register
                m_pop_ra_a1_a2
                ret

/* Subroutine gpio_set_drive
   Parameter a0 = GPIOx number
   Parameter a1 = DRIVE (0 = 2mA, 1 = 4mA, 2 = 8mA, 3 = 12mA)
   Change drive strength of GPIO pad. */
        .global gpio_set_drive      # Make visible to linker (if needed)
gpio_set_drive: m_push_ra_a0___a3
                li a2, PADS_BANK0_BASE_C # Load the addr. of the pad reg. CLR atomic
                sh2add a2, a0, a2   # Multiply a0 by 8 and add to base address
                li a3, 0x030        # Clear Drive bits 5:4
                sw a3, 4(a2)
                li a2, PADS_BANK0_BASE_S # Load the addr. of the pad reg. SET atomic
                sh2add a2, a0, a2   # Multiply a0 by 8 and add to base address
                slli a1, a1, 4      # Prepare mask
                sw a1, 4(a2)        # Set to DRIVE
                m_pop_ra_a0___a3
                ret

/* Subroutine gpio_set_slewrate
   Parameter a0 = GPIOx number
   Parameter a1 = SLEWFAST (1 = fast)
   Change slewrate of GPIO pad */
        .global gpio_set_slewrate   # Make visible to linker (if needed)
gpio_set_slewrate: m_push_ra_a0___a3
                li a2, PADS_BANK0_BASE_C # Load the addr. of the pad reg. CLR atomic
                sh2add a2, a0, a2   # Multiply a0 by 8 and add to base address
                li a3, 0x01         # Clear SLEWFAST bit 0
                sw a3, 4(a2)
                li a2, PADS_BANK0_BASE_S # Load the addr. of the pad reg. SET atomic
                sh2add a2, a0, a2   # Multiply a0 by 8 and add to base address
                sw a1, 4(a2)        # Set SLEWFAST
                m_pop_ra_a0___a3
                ret

/* Subroutine gpio_set_schmitt
   Parameter a0 = GPIOx number
   Parameter a1 = SCHMITT (1 = enable schmitt trigger)
   Enable/disable schmitt trigger for GPIO pad */
        .global gpio_set_schmitt   # Make visible to linker (if needed)
gpio_set_schmitt: m_push_ra_a0___a3
                li a2, PADS_BANK0_BASE_C # Load the addr. of the pad reg. CLR atomic
                sh2add a2, a0, a2   # Multiply a0 by 8 and add to base address
                li a3, 0x02         # Clear SCHMITT bit 1
                sw a3, 4(a2)
                li a2, PADS_BANK0_BASE_S # Load the addr. of the pad reg. SET atomic
                sh2add a2, a0, a2   # Multiply a0 by 8 and add to base address
                slli a1, a1, 1      # Prepare mask
                sw a1, 4(a2)        # Set SCHMITT
                m_pop_ra_a0___a3
                ret

/* Subroutine gpio_set_int
   Parameter a0 = GPIOx number
   Parameter a1 = EDGE ( 0 = to LOW, 1 = to HIGH)
   Enable edge triggered input interrupt of GPIOx. */
        .global gpio_set_int        # Make visible to linker (if needed)
gpio_set_int:   m_push_ra_a0___a2
                jal gpio_int_calc
                li a2, PROC0_INTE0_S
                add a2, a2, a0      # Add offset to address to get right register
                sw a1, 0(a2)        # Set GPIO Interrupt
                m_pop_ra_a0___a2
                ret

/* Subroutine gpio_clr_int
   Parameter a0 = GPIOx number
   Parameter a1 = EDGE ( 0 = to LOW, 1 = to HIGH)
   Disable edge triggered input interrupt of GPIOx. */
        .global gpio_clr_int        # Make visible to linker (if needed)
gpio_clr_int:   m_push_ra_a0___a2
                jal gpio_int_calc
                li a2, PROC0_INTE0_C
                add a2, a2, a0      # Add offset to address to get right register
                sw a1, 0(a2)        # Clear GPIO Interrupt
                m_pop_ra_a0___a2
                ret

/* Subroutine gpio_int_ack
   Parameter a0 = GPIOx number
   Parameter a1 = EDGE ( 0 = to LOW, 1 = to HIGH)
   Acknowledge edge triggered input interrupt of GPIOx.
   The bit is cleared in INTR register by writing to it. */
        .global gpio_int_ack        # Make visible to linker (if needed)
gpio_int_ack:   m_push_ra_a0___a2
                jal gpio_int_calc
                li a2, GPIO_INTR0
                add a2, a2, a0      # Add offset to address to get right register
                sw a1, 0(a2)        # Set GPIO Interrupt
                m_pop_ra_a0___a2
                ret

/*------ Helper functions-----------------------------------------------------------*/

/* Subroutine gpio_int_calc
   Parameter a0 = GPIOx number
   Parameter a1 = EDGE: 0 = to LOW (falling), 1 = to HIGH (rising)
   Return parameter a0 = Register offset
   Return parameter a1 = Bit mask
   Calculate offset and bitmask of GPIO edge interrupt register.
   We get 4 interrupts per GPIO (2 Level 2 Edge), so 8 GPIO per register. */
        .global gpio_int_calc       # Make visible to linker (if needed)
gpio_int_calc:  m_push_ra_a2___a5
                li a2, 8            # Calculate offset to register (8 GPIO per reg.)
                div a3, a0, a2      # GPIO number/8
                slli a3, a3, 2      # Offset for register a3 = a3*4
                rem a4, a0, a2      # Calculate bit (mask) in register
                slli a4, a4, 2      # Bit (a4) = remain*4
                addi a4, a4, 2      # Add offset of 2 (no level interrupts)
                add a4, a4, a1      # Bit in register (a4*4+2+a1)
                li a2, 1
                sll a1, a2, a4      # Mask for bit in register in a1 1<<a4
                mv a0, a3           # Register offset in a0
                m_pop_ra_a2___a5
                ret
